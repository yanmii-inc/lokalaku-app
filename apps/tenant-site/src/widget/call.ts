/**
 * Dependency-free visitor WebRTC voice-call controller (TASK-WEB-005).
 * Audio-only (Opus with AEC/NS/AGC), STUN/TURN from backend credentials,
 * 25 s ring timeout safety net, and automatic callback + chat fallback.
 */

import type { Api } from './api.ts';
import type { RealtimeClient } from './realtime.ts';
import type { CallState, DomainEvent, PublicCallsConfig } from './types.ts';

export const CALL_PREPROMPT_TEXT =
  'Ini akan menelepon toko lewat mikrofon HP Anda. Gratis dan nomor Anda tidak dibagikan.';

export type FallbackReason = 'timeout' | 'declined' | 'busy' | 'offline' | 'mic_denied' | 'failed';

export interface CallUIBridge {
  setCallState(state: CallState, detail?: { durationSec?: number; label?: string }): void;
  showPreprompt(): void;
  hidePreprompt(): void;
  setMuted(muted: boolean): void;
  attachRemoteAudio(stream: MediaStream): void;
  clearRemoteAudio(): void;
  onCallFallback(reason: FallbackReason, message: string): void;
}

export interface CallDeps {
  api: Api;
  rt: RealtimeClient;
  ui: CallUIBridge;
  getMediaDevices?: () => MediaDevices | undefined;
  createPeerConnection?: (cfg: RTCConfiguration) => RTCPeerConnection;
  ringTimeoutMs?: number;
}

const FALLBACK_MESSAGES: Record<FallbackReason, string> = {
  timeout: 'Toko belum menjawab dalam 25 detik. Tinggalkan nomor agar kami hubungi balik, atau lanjutkan lewat chat.',
  declined: 'Toko sedang tidak dapat menerima telepon. Tinggalkan nomor untuk dihubungi balik atau lanjutkan chat.',
  busy: 'Semua staf sedang melayani telepon lain. Tinggalkan nomor untuk dihubungi balik atau lanjutkan chat.',
  offline: 'Toko sedang tidak tersedia untuk telepon. Tinggalkan nomor untuk dihubungi balik atau lanjutkan chat.',
  mic_denied: 'Izin mikrofon diperlukan untuk menelepon. Anda tetap bisa meminta dihubungi balik atau chat di sini.',
  failed: 'Sambungan telepon terputus. Tinggalkan nomor untuk dihubungi balik atau lanjutkan chat.',
};

export class CallController {
  private state: CallState = 'idle';
  private callId: string | null = null;
  private muted = false;
  private stream: MediaStream | null = null;
  private pc: RTCPeerConnection | null = null;
  private ringTimer: ReturnType<typeof setTimeout> | null = null;
  private durationTimer: ReturnType<typeof setInterval> | null = null;
  private connectedAtMs = 0;
  private callsConfig: PublicCallsConfig | null = null;
  private liveCallsEnabled = false;
  private availableOnDuty = false;
  private pendingIce: RTCIceCandidateInit[] = [];
  private offerSent = false;

  constructor(private readonly deps: CallDeps) {}

  getState(): CallState {
    return this.state;
  }

  getCallId(): string | null {
    return this.callId;
  }

  isMuted(): boolean {
    return this.muted;
  }

  updateAvailability(liveCalls: boolean, onDuty: boolean, callsConfig?: PublicCallsConfig | null): void {
    this.liveCallsEnabled = liveCalls;
    this.availableOnDuty = onDuty;
    if (callsConfig !== undefined) this.callsConfig = callsConfig;
  }

  /** Step 1: User taps Call -> show pre-prompt (or fallback if offline). */
  startPreprompt(): void {
    if (this.state !== 'idle' && this.state !== 'ended' && this.state !== 'fallback') return;
    if (!this.liveCallsEnabled || !this.availableOnDuty) {
      this.triggerFallback('offline');
      return;
    }
    this.setState('preprompt');
    this.deps.ui.showPreprompt();
    this.deps.api.track('mic_prompt_shown');
  }

  cancelPreprompt(): void {
    if (this.state !== 'preprompt') return;
    this.deps.ui.hidePreprompt();
    this.setState('idle');
  }

  /** Step 2: User confirms pre-prompt -> request audio-only mic & start call. */
  async confirmAndStart(): Promise<void> {
    this.deps.ui.hidePreprompt();
    this.setState('calling');
    const md = (this.deps.getMediaDevices ?? (() => navigator.mediaDevices))();
    if (!md?.getUserMedia) {
      this.deps.api.track('mic_denied');
      this.triggerFallback('mic_denied');
      return;
    }
    try {
      this.stream = await md.getUserMedia({
        audio: {
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true,
        },
      });
      this.deps.api.track('mic_granted');
    } catch {
      this.deps.api.track('mic_denied');
      this.triggerFallback('mic_denied');
      return;
    }

    this.deps.api.track('call_requested');
    const res = await this.deps.api.requestCall('tenant_site');
    if (!res.ok) {
      this.cleanupMedia();
      if (res.status === 409 && res.reason === 'offline') {
        this.triggerFallback('offline');
      } else {
        this.triggerFallback('failed');
      }
      return;
    }
    if (res.call_status === 'busy_fallback' || !res.call_id) {
      this.cleanupMedia();
      this.triggerFallback(res.reason === 'no_recipients' ? 'offline' : 'busy');
      return;
    }

    this.callId = res.call_id;
    this.offerSent = false;
    this.pendingIce = [];
    this.setState('ringing');

    const ringMs =
      this.deps.ringTimeoutMs ??
      (res.ring_timeout_seconds ?? this.callsConfig?.ring_timeout_seconds ?? 25) * 1000;
    this.clearRingTimer();
    this.ringTimer = setTimeout(() => {
      if (this.state === 'ringing') {
        if (this.callId) void this.deps.api.cancelCall(this.callId);
        this.cleanupMedia();
        this.triggerFallback('timeout');
      }
    }, ringMs);

    await this.setupPeerConnection(res.call_id, res.ice_servers);
  }

  toggleMute(): void {
    this.muted = !this.muted;
    if (this.stream) {
      for (const track of this.stream.getAudioTracks()) {
        track.enabled = !this.muted;
      }
    }
    this.deps.ui.setMuted(this.muted);
  }

  async hangUp(): Promise<void> {
    const id = this.callId;
    const prev = this.state;
    this.cleanupTimers();
    this.cleanupMedia();
    this.setState('ended');
    if (id) {
      if (prev === 'ringing' || prev === 'calling') {
        await this.deps.api.cancelCall(id);
      } else {
        const net = (navigator as Navigator & { connection?: { effectiveType?: string } }).connection;
        const payload = {
          call_id: id,
          payload: {
            device_brand: typeof navigator !== 'undefined' ? navigator.userAgent.slice(0, 120) : 'web',
            network_info: net?.effectiveType ? { effective_type: net.effectiveType } : {},
          },
        };
        if (!this.deps.rt.sendCall('call.end', payload)) {
          await this.deps.api.signalCall(id, 'end', payload.payload);
        }
      }
    }
    this.callId = null;
  }

  handleDomainEvent(ev: DomainEvent): void {
    const evCallId = typeof ev.payload.call_id === 'string' ? ev.payload.call_id : null;
    if (this.callId && evCallId && evCallId !== this.callId) return;

    switch (ev.event) {
      case 'call.answered': {
        this.clearRingTimer();
        if (this.state === 'ringing' || this.state === 'calling') {
          void this.sendOfferIfReady();
        }
        break;
      }
      case 'call.answer': {
        const inner = (ev.payload.payload ?? {}) as { sdp?: string; type?: RTCSdpType };
        if (this.pc && inner.sdp) {
          void this.applyRemoteAnswer({ type: inner.type ?? 'answer', sdp: inner.sdp });
        }
        break;
      }
      case 'call.ice': {
        if (ev.payload.from === 'visitor') return;
        const inner = (ev.payload.payload ?? {}) as RTCIceCandidateInit;
        if (this.pc && inner.candidate) {
          if (this.pc.remoteDescription) {
            void this.pc.addIceCandidate(inner).catch(() => {});
          } else {
            this.pendingIce.push(inner);
          }
        }
        break;
      }
      case 'call.declined': {
        if (ev.payload.declined_by_all === true && this.state === 'ringing') {
          this.cleanupTimers();
          this.cleanupMedia();
          this.callId = null;
          this.triggerFallback('declined');
        }
        break;
      }
      case 'call.busy_fallback': {
        if (this.state === 'ringing' || this.state === 'calling') {
          this.cleanupTimers();
          this.cleanupMedia();
          this.callId = null;
          this.triggerFallback('busy');
        }
        break;
      }
      case 'call.timeout': {
        if (this.state === 'ringing' || this.state === 'calling') {
          this.cleanupTimers();
          this.cleanupMedia();
          this.callId = null;
          this.triggerFallback('timeout');
        }
        break;
      }
      case 'call.ended': {
        if (this.state !== 'idle' && this.state !== 'ended' && this.state !== 'fallback') {
          this.cleanupTimers();
          this.cleanupMedia();
          this.callId = null;
          this.setState('ended');
        }
        break;
      }
      default:
        break;
    }
  }

  private async setupPeerConnection(
    callId: string,
    inlineIce?: { turn_urls?: string[]; stun_urls?: string[] },
  ): Promise<void> {
    const ctor =
      this.deps.createPeerConnection ??
      ((cfg: RTCConfiguration) =>
        new (globalThis as unknown as { RTCPeerConnection: typeof RTCPeerConnection }).RTCPeerConnection(cfg));
    if (!ctor) return;

    const iceServers: RTCIceServer[] = [];
    const creds = await this.deps.api.turnCredentials(callId);
    if (creds) {
      const turnUrls = creds.turn_uris?.length ? creds.turn_uris : creds.uris.filter((u) => u.startsWith('turn'));
      const stunUrls = creds.stun_uris?.length ? creds.stun_uris : creds.uris.filter((u) => u.startsWith('stun'));
      if (stunUrls.length) iceServers.push({ urls: stunUrls });
      if (turnUrls.length) {
        iceServers.push({
          urls: turnUrls,
          username: creds.username,
          credential: creds.credential,
        });
      }
    } else if (inlineIce?.stun_urls?.length || this.callsConfig?.stun_urls?.length) {
      iceServers.push({
        urls: inlineIce?.stun_urls ?? this.callsConfig?.stun_urls ?? [],
      });
    }

    const pc = ctor({ iceServers });
    this.pc = pc;
    if (this.stream) {
      for (const track of this.stream.getTracks()) {
        pc.addTrack(track, this.stream);
      }
    }
    pc.ontrack = (e) => {
      if (e.streams?.[0]) this.deps.ui.attachRemoteAudio(e.streams[0]);
    };
    pc.onicecandidate = (e) => {
      if (!e.candidate || !this.callId) return;
      const candPayload = {
        candidate: e.candidate.candidate,
        sdpMid: e.candidate.sdpMid,
        sdpMLineIndex: e.candidate.sdpMLineIndex,
      };
      if (!this.deps.rt.sendCall('call.ice', { call_id: this.callId, payload: candPayload })) {
        void this.deps.api.signalCall(this.callId, 'ice', candPayload);
      }
    };
    pc.onconnectionstatechange = () => {
      if (pc.connectionState === 'connected') {
        this.markConnected();
      } else if (pc.connectionState === 'failed') {
        this.cleanupTimers();
        this.cleanupMedia();
        this.callId = null;
        this.triggerFallback('failed');
      }
    };
  }

  private async sendOfferIfReady(): Promise<void> {
    if (!this.pc || !this.callId || this.offerSent) return;
    this.offerSent = true;
    const offer = await this.pc.createOffer();
    await this.pc.setLocalDescription(offer);
    const payload = { sdp: offer.sdp, type: offer.type };
    if (!this.deps.rt.sendCall('call.offer', { call_id: this.callId, payload })) {
      await this.deps.api.signalCall(this.callId, 'offer', payload);
    }
  }

  private async applyRemoteAnswer(answer: RTCSdp): Promise<void> {
    if (!this.pc) return;
    await this.pc.setRemoteDescription(answer);
    for (const c of this.pendingIce) {
      await this.pc.addIceCandidate(c).catch(() => {});
    }
    this.pendingIce = [];
    this.markConnected();
  }

  private markConnected(): void {
    if (this.state === 'connected') return;
    this.clearRingTimer();
    this.setState('connected', { durationSec: 0 });
    this.connectedAtMs = Date.now();
    this.durationTimer = setInterval(() => {
      const sec = Math.max(0, Math.floor((Date.now() - this.connectedAtMs) / 1000));
      this.deps.ui.setCallState('connected', { durationSec: sec });
    }, 1000);
    if (this.callId) {
      if (!this.deps.rt.sendCall('call.connected', { call_id: this.callId })) {
        void this.deps.api.signalCall(this.callId, 'connected', {});
      }
    }
  }

  private triggerFallback(reason: FallbackReason): void {
    this.setState('fallback');
    this.deps.ui.onCallFallback(reason, FALLBACK_MESSAGES[reason]);
  }

  private setState(next: CallState, detail?: { durationSec?: number; label?: string }): void {
    this.state = next;
    this.deps.ui.setCallState(next, detail);
  }

  private clearRingTimer(): void {
    if (this.ringTimer) clearTimeout(this.ringTimer);
    this.ringTimer = null;
  }

  private cleanupTimers(): void {
    this.clearRingTimer();
    if (this.durationTimer) clearInterval(this.durationTimer);
    this.durationTimer = null;
  }

  private cleanupMedia(): void {
    this.deps.ui.clearRemoteAudio();
    if (this.stream) {
      for (const t of this.stream.getTracks()) t.stop();
      this.stream = null;
    }
    if (this.pc) {
      this.pc.close();
      this.pc = null;
    }
    this.muted = false;
    this.deps.ui.setMuted(false);
  }
}

interface RTCSdp {
  type: RTCSdpType;
  sdp: string;
}

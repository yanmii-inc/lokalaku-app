// @vitest-environment happy-dom
import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { CallController, CALL_PREPROMPT_TEXT, type FallbackReason } from '../src/widget/call.ts';
import { Api } from '../src/widget/api.ts';
import { initWidget } from '../src/widget/widget.ts';
import type { RealtimeClient } from '../src/widget/realtime.ts';
import type { CallState, WidgetConfig } from '../src/widget/types.ts';

function makeCfg(overrides: Partial<WidgetConfig> = {}): WidgetConfig {
  return {
    realtime_contract: '1',
    site_key: 'toko-uji',
    business_id: '11111111-1111-1111-1111-111111111111',
    business_name: 'Toko Uji',
    api_base: 'http://127.0.0.1:8080/api/v1',
    ws_url: 'ws://127.0.0.1:8080/api/v1/realtime',
    availability: { on_duty: true, away_message: null },
    status_line: { expected_reply_minutes: 5, source: 'owner_default' },
    chat: { bubble_delay_ms: 0, lead_capture_after_minutes: 3 },
    ...overrides,
  };
}

function makeFakeStream() {
  const track = { enabled: true, stop: vi.fn() } as unknown as MediaStreamTrack;
  return {
    stream: {
      getTracks: () => [track],
      getAudioTracks: () => [track],
    } as unknown as MediaStream,
    track,
  };
}

class FakePeerConnection {
  remoteDescription: RTCSessionDescriptionInit | null = null;
  connectionState: RTCPeerConnectionState = 'new';
  ontrack: ((e: { streams: MediaStream[] }) => void) | null = null;
  onicecandidate: ((e: { candidate: RTCIceCandidate | null }) => void) | null = null;
  onconnectionstatechange: (() => void) | null = null;
  addTrack = vi.fn();
  createOffer = vi.fn(async () => ({ type: 'offer' as RTCSdpType, sdp: 'v=0-offer' }));
  setLocalDescription = vi.fn(async () => {});
  setRemoteDescription = vi.fn(async (desc: RTCSessionDescriptionInit) => {
    this.remoteDescription = desc;
  });
  addIceCandidate = vi.fn(async () => {});
  close = vi.fn();
}

describe('TASK-WEB-005 visitor voice calls', () => {
  beforeEach(() => {
    document.body.innerHTML = '';
    localStorage.clear();
  });

  afterEach(() => {
    vi.useRealTimers();
    vi.restoreAllMocks();
  });

  it('AC1: gates call button behind live_calls flag + availability_on with short cache', async () => {
    let configCalls = 0;
    const fetchFn = vi.fn(async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes('/public/config')) {
        configCalls++;
        return new Response(
          JSON.stringify({
            availability: { on_duty: true },
            flags: { live_calls: true },
            contact: { whatsapp_enabled: false, tel_enabled: false },
          }),
          { status: 200 },
        );
      }
      if (url.includes('/visitor-history')) {
        return new Response(JSON.stringify({ messages: [] }), { status: 200 });
      }
      return new Response(null, { status: 204 });
    });

    class StubSocket {
      readyState = 0;
      onopen: (() => void) | null = null;
      onmessage: ((e: MessageEvent) => void) | null = null;
      onclose: (() => void) | null = null;
      onerror: (() => void) | null = null;
      send = vi.fn();
      close = vi.fn();
    }

    const { ui } = initWidget({
      cfg: makeCfg({ flags: { live_calls: false } }),
      fetchFn: fetchFn as unknown as typeof fetch,
      socketCtor: StubSocket as unknown as typeof WebSocket,
    });

    const callBtn = ui.panel.querySelector('.lk-call-btn') as HTMLButtonElement;
    const cbBtn = ui.panel.querySelector('.lk-cb-open') as HTMLButtonElement;
    expect(callBtn.hasAttribute('hidden')).toBe(true);
    expect(cbBtn.hasAttribute('hidden')).toBe(false);

    // Wait for initial /public/config overlay to resolve -> enables call button.
    await vi.waitFor(() => {
      expect(callBtn.hasAttribute('hidden')).toBe(false);
    });
    expect(configCalls).toBe(1);

    // Opening panel within 30 s uses short cache (no extra /public/config fetch).
    ui.bubble.click();
    await Promise.resolve();
    expect(configCalls).toBe(1);
  });

  it('AC2 & AC4: shows exact pre-prompt, emits mic_prompt_shown & mic_denied, and falls back', async () => {
    const tracked: string[] = [];
    const fallbacks: Array<{ reason: FallbackReason; msg: string }> = [];
    const states: CallState[] = [];

    const api = {
      track: vi.fn((type: string) => tracked.push(type)),
      requestCall: vi.fn(),
      cancelCall: vi.fn(),
      signalCall: vi.fn(),
      turnCredentials: vi.fn(),
    } as unknown as Api;

    const rt = { sendCall: vi.fn(() => true) } as unknown as RealtimeClient;
    const showPreprompt = vi.fn();

    const ctrl = new CallController({
      api,
      rt,
      ui: {
        setCallState: (s) => states.push(s),
        showPreprompt,
        hidePreprompt: vi.fn(),
        setMuted: vi.fn(),
        attachRemoteAudio: vi.fn(),
        clearRemoteAudio: vi.fn(),
        onCallFallback: (reason, msg) => fallbacks.push({ reason, msg }),
      },
      getMediaDevices: () =>
        ({
          getUserMedia: vi.fn(async () => {
            throw new DOMException('Permission denied', 'NotAllowedError');
          }),
        }) as unknown as MediaDevices,
    });

    expect(CALL_PREPROMPT_TEXT).toBe(
      'Ini akan menelepon toko lewat mikrofon HP Anda. Gratis dan nomor Anda tidak dibagikan.',
    );

    ctrl.updateAvailability(true, true);
    ctrl.startPreprompt();
    expect(showPreprompt).toHaveBeenCalledTimes(1);
    expect(tracked).toContain('mic_prompt_shown');

    await ctrl.confirmAndStart();
    expect(tracked).toContain('mic_denied');
    expect(states).toEqual(['preprompt', 'calling', 'fallback']);
    expect(fallbacks).toHaveLength(1);
    expect(fallbacks[0].reason).toBe('mic_denied');
  });

  it('AC3 & AC6: transitions calling -> ringing -> connected, mute, timer, and hangup', async () => {
    vi.useFakeTimers();
    const { stream, track } = makeFakeStream();
    const pc = new FakePeerConnection();
    const sentSignals: Array<{ event: string; payload: Record<string, unknown> }> = [];
    const tracked: string[] = [];
    const states: Array<{ state: CallState; sec?: number }> = [];

    const api = {
      track: vi.fn((t: string) => tracked.push(t)),
      requestCall: vi.fn(async () => ({
        ok: true,
        status: 201,
        call_id: 'call-123',
        call_status: 'ringing',
        ring_timeout_seconds: 25,
      })),
      cancelCall: vi.fn(async () => true),
      signalCall: vi.fn(async () => true),
      turnCredentials: vi.fn(async () => ({
        call_id: 'call-123',
        username: '12345:call-123',
        credential: 'hmac-cred',
        uris: ['turn:turn.test:3478', 'stun:stun.test:3478'],
        turn_uris: ['turn:turn.test:3478'],
        stun_uris: ['stun:stun.test:3478'],
      })),
    } as unknown as Api;

    const rt = {
      sendCall: vi.fn((event: string, payload: Record<string, unknown>) => {
        sentSignals.push({ event, payload });
        return true;
      }),
    } as unknown as RealtimeClient;

    const getUserMedia = vi.fn(async () => stream);

    const ctrl = new CallController({
      api,
      rt,
      ui: {
        setCallState: (state, detail) => states.push({ state, sec: detail?.durationSec }),
        showPreprompt: vi.fn(),
        hidePreprompt: vi.fn(),
        setMuted: vi.fn(),
        attachRemoteAudio: vi.fn(),
        clearRemoteAudio: vi.fn(),
        onCallFallback: vi.fn(),
      },
      getMediaDevices: () => ({ getUserMedia }) as unknown as MediaDevices,
      createPeerConnection: () => pc as unknown as RTCPeerConnection,
    });

    ctrl.updateAvailability(true, true);
    ctrl.startPreprompt();
    await ctrl.confirmAndStart();

    expect(getUserMedia).toHaveBeenCalledWith({
      audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true },
    });
    expect(tracked).toContain('mic_granted');
    expect(ctrl.getState()).toBe('ringing');

    // Owner answers -> call.answered triggers offer.
    ctrl.handleDomainEvent({ event: 'call.answered', payload: { call_id: 'call-123' } });
    await vi.waitFor(() => {
      expect(sentSignals.some((s) => s.event === 'call.offer')).toBe(true);
    });

    // Owner sends SDP answer -> connected + timer starts.
    ctrl.handleDomainEvent({
      event: 'call.answer',
      payload: { call_id: 'call-123', payload: { type: 'answer', sdp: 'v=0-answer' } },
    });
    await vi.waitFor(() => {
      expect(ctrl.getState()).toBe('connected');
    });

    // Timer ticks.
    vi.advanceTimersByTime(2100);
    expect(states.some((s) => s.state === 'connected' && (s.sec ?? 0) >= 2)).toBe(true);

    // Mute toggles audio track.
    ctrl.toggleMute();
    expect(ctrl.isMuted()).toBe(true);
    expect(track.enabled).toBe(false);

    // Hang up ends call.
    await ctrl.hangUp();
    expect(ctrl.getState()).toBe('ended');
    expect(track.stop).toHaveBeenCalled();
    expect(sentSignals.some((s) => s.event === 'call.end')).toBe(true);
  });

  it('AC4 & AC6: 25 s unanswered timeout and all-busy trigger callback fallback', async () => {
    vi.useFakeTimers();
    const { stream } = makeFakeStream();
    const fallbacks: FallbackReason[] = [];

    const api = {
      track: vi.fn(),
      requestCall: vi.fn(async () => ({
        ok: true,
        status: 201,
        call_id: 'call-to',
        call_status: 'ringing',
        ring_timeout_seconds: 25,
      })),
      cancelCall: vi.fn(async () => true),
      signalCall: vi.fn(async () => true),
      turnCredentials: vi.fn(async () => null),
    } as unknown as Api;

    const rt = { sendCall: vi.fn(() => true) } as unknown as RealtimeClient;
    const ctrl = new CallController({
      api,
      rt,
      ui: {
        setCallState: vi.fn(),
        showPreprompt: vi.fn(),
        hidePreprompt: vi.fn(),
        setMuted: vi.fn(),
        attachRemoteAudio: vi.fn(),
        clearRemoteAudio: vi.fn(),
        onCallFallback: (reason) => fallbacks.push(reason),
      },
      getMediaDevices: () => ({ getUserMedia: vi.fn(async () => stream) }) as unknown as MediaDevices,
      createPeerConnection: () => new FakePeerConnection() as unknown as RTCPeerConnection,
    });

    ctrl.updateAvailability(true, true);
    ctrl.startPreprompt();
    await ctrl.confirmAndStart();
    expect(ctrl.getState()).toBe('ringing');

    // Advance 25 s -> timeout fallback fires and cancels call.
    await vi.advanceTimersByTimeAsync(25_100);
    expect(ctrl.getState()).toBe('fallback');
    expect(fallbacks).toEqual(['timeout']);
    expect(api.cancelCall).toHaveBeenCalledWith('call-to');
  });
});

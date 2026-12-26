/**
 * Widget orchestrator (TASK-WEB-002, PRD §8.5): wires identity, HTTP API,
 * realtime client and DOM UI behind the frozen contract
 * (docs/design/01-chat-realtime-contract.md).
 *
 * The DB/server is the source of truth (§7): on load we fetch history, then
 * subscribe; reconnects gap-fill via the history endpoint. Visitors write
 * only through rate-limited edge functions, never tables directly.
 * ADR-006: with DB→realtime broadcast unavailable on the project, the same
 * history endpoint is also the M001 transport for team→visitor messages
 * (3 s poll while the panel is open) — payloads are contract shapes (§3).
 */

import { Api } from './api.ts';
import { CallController } from './call.ts';
import { createDemoTransport } from './demo.ts';
import { getSessionId, getVisitorId } from './identity.ts';
import { solveChallenge } from './pow.ts';
import { RealtimeClient } from './realtime.ts';
import { createUI, type MediaPickSource, type WidgetUI } from './ui.ts';
import {
  REALTIME_CONTRACT_VERSION,
  type ChatAttachment,
  type ChatMessage,
  type DomainEvent,
  type PendingMessage,
  type QuickAnswerItem,
  type StatusLine,
  type WidgetConfig,
} from './types.ts';

const MAX_UPLOAD_BYTES = 10 * 1024 * 1024;
const MAX_VOICE_SECONDS = 120;

export interface WidgetDeps {
  cfg: WidgetConfig;
  fetchFn?: typeof fetch;
  socketCtor?: typeof WebSocket;
  /** UI override for tests; production builds the default DOM UI. */
  ui?: WidgetUI;
}

export function initWidget(deps: WidgetDeps): { api: Api; ui: WidgetUI; rt: RealtimeClient } {
  const cfg = deps.cfg;
  const demoTransport = cfg.demo ? createDemoTransport(cfg) : null;
  const fetchFn = deps.fetchFn ?? demoTransport?.fetchFn ?? fetch.bind(globalThis);
  const socketCtor = deps.socketCtor ?? demoTransport?.socketCtor ?? WebSocket;
  const visitorId = getVisitorId();
  const sessionId = getSessionId(cfg.site_key);
  const api = new Api(cfg, fetchFn, visitorId, sessionId);

  // Contract guard (§10): refuse to run against an unknown protocol version.
  if (cfg.realtime_contract !== REALTIME_CONTRACT_VERSION) {
    document.body.insertAdjacentHTML(
      'beforeend',
      '<div style="position:fixed;bottom:0;left:0;right:0;background:#b3261e;color:#fff;padding:8px;text-align:center;z-index:10000">Halaman sudah lama — muat ulang halaman.</div>',
    );
    throw new Error(`widget: realtime contract ${cfg.realtime_contract} != ${REALTIME_CONTRACT_VERSION}`);
  }

  // ===== Lead-capture state: terminal once shown/declined/captured (§8.5) =====
  const leadStateKey = `lk.lead.${cfg.site_key}`;
  const leadState = (): string | null => {
    try {
      return localStorage.getItem(leadStateKey);
    } catch {
      return null;
    }
  };
  const setLeadState = (v: string): void => {
    try {
      localStorage.setItem(leadStateKey, v);
    } catch {
      /* ignore */
    }
  };

  const ui =
    deps.ui ??
    createUI({
      onBubbleClick: togglePanel,
      onClose: closePanel,
      onSend: send,
      onTypingInput: () => visitorTyping(true),
      onLeadSubmit: submitLead,
      onLeadDecline: declineLead,
      onCallbackOpen: openCallback,
      onCallbackSubmit: submitCallback,
      onCallClick: () => callCtrl.startPreprompt(),
      onCallConfirm: () => void callCtrl.confirmAndStart(),
      onCallCancelPreprompt: () => callCtrl.cancelPreprompt(),
      onCallMute: () => callCtrl.toggleMute(),
      onCallHangup: () => void callCtrl.hangUp(),
      onFilePicked: (file, source) => void handleFilePicked(file, source),
      onLocationSend: (loc) => sendLocation(loc),
      onVoiceStart: () => void startVoiceRecording(),
      onVoiceCancel: () => stopVoiceRecording(false),
      onVoiceSend: () => stopVoiceRecording(true),
      onQuickAnswer: (qa: QuickAnswerItem) => send(qa.q),
    });
  const leadText = ui.panel.querySelector('.lk-lead-text') as HTMLElement | null;
  if (leadText) {
    leadText.textContent = `Masih belum dibalas? Tinggalkan nama dan nomor WhatsApp agar ${cfg.business_name} bisa menghubungi kamu. Opsional — kamu tetap bisa lanjut chat di sini.`;
  }
  const title = ui.panel.querySelector('.lk-title') as HTMLElement | null;
  if (title) title.textContent = cfg.business_name;
  ui.setStatus(cfg.status_line);
  ui.setQuickAnswers?.(cfg.quick_answers ?? []);
  ui.setShopLocation?.(cfg.location ?? null);
  // ===== Message store + dedup (sorted by created_at then id, §7.2) =====
  let lastSeenAt: string | null = null; // gap-fill anchor (§7.1)
  const seen = new Set<string>();

  function addMessage(m: ChatMessage): boolean {
    const key = m.id;
    if (seen.has(key)) return false;
    seen.add(key);
    ui.addMessage(m);
    if (!lastSeenAt || m.created_at > lastSeenAt) lastSeenAt = m.created_at;
    return true;
  }

  const sorted = (messages: ChatMessage[]): ChatMessage[] =>
    [...messages].sort((a, b) => a.created_at.localeCompare(b.created_at) || a.id.localeCompare(b.id));

  async function fetchAndRender(after?: string): Promise<void> {
    const { messages, status_line, lead_capture_pending } = await api.history(after);
    for (const m of sorted(messages)) {
      // Team replies beat the lead-capture timer and any typing hint (§8.5).
      if (m.sender === 'team') {
        cancelLeadTimer();
        ui.setTyping(false);
      }
      addMessage(m);
    }
    if (status_line) ui.setStatus(status_line);
    // lead_capture.request equivalent — server flag rides the poll (ADR-006).
    if (lead_capture_pending) maybeShowLeadForm();
  }

  // ===== Realtime (visitor channel `site:{business_id}`, §1) =====
  const rt = new RealtimeClient({
    wsUrl: cfg.ws_url,
    topic: `site:${cfg.business_id}`,
    joinPayload: { visitor_id: visitorId, session_id: sessionId },
    socketCtor,
    onDomainEvent: handleDomainEvent,
    onTyping: (t) => ui.setTyping(t),
    onJoined: () => {
      if (lastSeenAt) void fetchAndRender(lastSeenAt); // gap-fill after reconnect (§7.4)
    },
  });
  rt.connect();

  const callCtrl = new CallController({
    api,
    rt,
    ui: {
      setCallState: (s, d) => ui.setCallState?.(s, d),
      showPreprompt: () => ui.showPreprompt?.(),
      hidePreprompt: () => ui.hidePreprompt?.(),
      setMuted: (m) => ui.setMuted?.(m),
      attachRemoteAudio: (s) => ui.attachRemoteAudio?.(s),
      clearRemoteAudio: () => ui.clearRemoteAudio?.(),
      onCallFallback: (_reason, message) => {
        ui.notice(message);
        openCallback();
      },
    },
  });

  function syncCallGate(
    liveCalls: boolean,
    onDuty: boolean,
    callsConfig?: WidgetConfig['calls'],
  ): void {
    const enabled = liveCalls && onDuty;
    ui.setCallEnabled?.(enabled);
    callCtrl.updateAvailability(liveCalls, onDuty, callsConfig ?? null);
  }
  syncCallGate(cfg.flags?.live_calls === true, cfg.availability.on_duty, cfg.calls);

  // §8.6 live overlay + §5.8 live_calls/availability gate (short-cached).
  function refreshPublicOverlay(): void {
    void api.publicConfig().then((overlay) => {
      if (!overlay) return;
      if (overlay.contact) ui.setContact(overlay.contact);
      const live = overlay.flags?.live_calls ?? cfg.flags?.live_calls ?? false;
      const onDuty = overlay.availability?.on_duty ?? cfg.availability.on_duty;
      syncCallGate(live, onDuty, overlay.calls ?? cfg.calls);
    });
  }
  refreshPublicOverlay();

  // ===== Boot: restore history, then bubble after the configured delay =====
  // Track bubble display alongside the delayed reveal (wrap before first use).
  const realShowBubbleAfter = ui.showBubbleAfter.bind(ui);
  ui.showBubbleAfter = (ms: number) => {
    realShowBubbleAfter(ms);
    setTimeout(() => api.track('chat_bubble_shown'), ms);
  };
  api.track('page_view');
  void fetchAndRender();
  ui.showBubbleAfter(cfg.chat.bubble_delay_ms);

  // ===== Send path: optimistic render → HTTP → synchronous ack (ADR-006) =====
  let sendSeq = 0;
  let pendingPow: { challenge_id: string; nonce: string } | null = null;
  let lastUnsent: { clientMsgId: string; body: string; attachments?: ChatAttachment[] } | null = null;

  function nextClientMsgId(): string {
    return `c${Date.now().toString(36)}-${++sendSeq}-${crypto.randomUUID().slice(0, 8)}`;
  }

  function send(body: string, attachments?: ChatAttachment[]): void {
    const clientMsgId = nextClientMsgId();
    lastUnsent = { clientMsgId, body, attachments };
    ui.addMessage({
      id: clientMsgId,
      client_msg_id: clientMsgId,
      body,
      sender: 'visitor',
      sender_label: null,
      ...(attachments?.length ? { attachments } : {}),
      created_at: new Date().toISOString(),
      state: 'sending',
    } as PendingMessage);
    void doPost(clientMsgId, body, attachments);
    armLeadTimer();
    visitorTyping(false);
  }

  async function doPost(
    clientMsgId: string,
    body: string,
    attachments?: ChatAttachment[],
  ): Promise<void> {
    const res = await api.send(clientMsgId, body, {
      ...(pendingPow ? { pow: pendingPow } : {}),
      ...(attachments?.length ? { attachments } : {}),
    });
    if (res.queued) {
      // message.ack arrives in the response body now (contract §3, ADR-006).
      if (res.messageId) seen.add(res.messageId); // history poll must not double-render
      // The ack's server timestamp seeds/advances the poll anchor even when
      // history was empty at boot (§7.1: anchor is a server created_at).
      if (res.createdAt && (!lastSeenAt || res.createdAt > lastSeenAt)) lastSeenAt = res.createdAt;
      ui.ackPending(clientMsgId, res.attachments);
      if (res.autoreply) {
        addMessage(res.autoreply);
        api.track('autoreply_shown');
      }
      api.track('message_sent_visitor');
      pendingPow = null;
      lastUnsent = null;
      return;
    }
    // PoW challenge rides the 403/429 body (contract §3 shape) — solve and retry.
    if (res.challenge) {
      void armPow(res.challenge.challenge_id, res.challenge.difficulty_bits);
      return; // lastUnsent retained — armPow retries it (§11)
    }
    ui.markPendingFailed(clientMsgId);
    if (res.status === 429) {
      ui.notice(`Terlalu banyak pesan. Coba lagi dalam ${res.retryAfterSeconds ?? 60} detik.`);
    }
  }

  async function armPow(challengeId: string, difficultyBits: number): Promise<void> {
    try {
      const nonce = await solveChallenge(challengeId, difficultyBits);
      pendingPow = { challenge_id: challengeId, nonce };
      if (lastUnsent) {
        const { clientMsgId, body, attachments } = lastUnsent;
        void doPost(clientMsgId, body, attachments); // retry with the solution attached (§11)
      }
    } catch {
      ui.notice('Verifikasi keamanan gagal. Coba lagi.');
    }
  }

  // ===== Attachments: camera/gallery/file, location pin, voice note =====
  function attachmentKindFor(mime: string, source: MediaPickSource): 'image' | 'video' | 'audio' | 'file' {
    if (mime.startsWith('image/')) return 'image';
    if (mime.startsWith('video/')) return 'video';
    if (mime.startsWith('audio/')) return 'audio';
    return source === 'camera' || source === 'gallery' ? 'image' : 'file';
  }

  async function uploadAndSendBlob(
    blob: Blob,
    kind: 'image' | 'video' | 'audio' | 'file',
    filename: string,
    durationSec?: number,
  ): Promise<void> {
    ui.notice('');
    if (blob.size <= 0) {
      ui.notice('File kosong tidak dapat dikirim.');
      return;
    }
    if (blob.size > MAX_UPLOAD_BYTES) {
      ui.notice('Ukuran file maksimal 10 MB.');
      return;
    }
    const clientMsgId = nextClientMsgId();
    const localUrl = typeof URL.createObjectURL === 'function' ? URL.createObjectURL(blob) : undefined;
    const optimistic: ChatAttachment = {
      kind,
      name: filename,
      mime_type: blob.type || 'application/octet-stream',
      size_bytes: blob.size,
      ...(typeof durationSec === 'number' ? { duration_sec: durationSec } : {}),
      ...(localUrl ? { url: localUrl } : {}),
    };
    ui.addMessage({
      id: clientMsgId,
      client_msg_id: clientMsgId,
      body: '',
      sender: 'visitor',
      sender_label: null,
      attachments: [optimistic],
      created_at: new Date().toISOString(),
      state: 'sending',
    } as PendingMessage);

    const up = await api.uploadAttachment(blob, { kind, filename, durationSec });
    if (!up.ok || !up.attachment) {
      ui.markPendingFailed(clientMsgId);
      ui.notice(
        up.status === 415
          ? 'Format file tidak didukung.'
          : up.status === 413
            ? 'Ukuran file maksimal 10 MB.'
            : up.status === 429
              ? 'Terlalu banyak unggahan. Coba lagi sebentar.'
              : 'Lampiran gagal diunggah. Coba lagi.',
      );
      return;
    }
    const refPayload: ChatAttachment = { id: up.attachment.id, kind: up.attachment.kind };
    lastUnsent = { clientMsgId, body: '', attachments: [refPayload] };
    void doPost(clientMsgId, '', [refPayload]);
    armLeadTimer();
  }

  async function handleFilePicked(file: File, source: MediaPickSource): Promise<void> {
    const kind = attachmentKindFor(file.type, source);
    await uploadAndSendBlob(file, kind, file.name || 'lampiran');
  }

  function sendLocation(loc: { lat: number; lng: number; label?: string; address?: string }): void {
    send('', [{ kind: 'location', ...loc }]);
  }

  let recorder: MediaRecorder | null = null;
  let recStream: MediaStream | null = null;
  let recChunks: BlobPart[] = [];
  let recTimer: ReturnType<typeof setInterval> | null = null;
  let recStartedAt = 0;
  let recSendOnStop = false;

  function pickAudioMime(): string {
    const MR = (globalThis as { MediaRecorder?: typeof MediaRecorder }).MediaRecorder;
    if (!MR?.isTypeSupported) return '';
    for (const mime of ['audio/webm;codecs=opus', 'audio/webm', 'audio/ogg;codecs=opus', 'audio/mp4']) {
      if (MR.isTypeSupported(mime)) return mime;
    }
    return '';
  }

  function cleanupRecorder(): void {
    if (recTimer) clearInterval(recTimer);
    recTimer = null;
    if (recStream) {
      for (const t of recStream.getTracks()) t.stop();
      recStream = null;
    }
    recorder = null;
    recChunks = [];
    ui.setRecording?.(false, 0);
  }

  async function startVoiceRecording(): Promise<void> {
    if (recorder) return;
    const md = navigator.mediaDevices;
    const MR = (globalThis as { MediaRecorder?: typeof MediaRecorder }).MediaRecorder;
    if (!md?.getUserMedia || !MR) {
      ui.notice('Browser ini tidak mendukung perekaman pesan suara.');
      return;
    }
    ui.notice('');
    try {
      recStream = await md.getUserMedia({ audio: true });
    } catch {
      ui.notice('Izin mikrofon ditolak.');
      return;
    }
    const mime = pickAudioMime();
    try {
      recorder = mime ? new MR(recStream, { mimeType: mime }) : new MR(recStream);
    } catch {
      cleanupRecorder();
      ui.notice('Gagal memulai perekaman suara.');
      return;
    }
    recChunks = [];
    recSendOnStop = false;
    recStartedAt = Date.now();
    recorder.ondataavailable = (ev) => {
      if (ev.data && ev.data.size > 0) recChunks.push(ev.data);
    };
    recorder.onstop = () => {
      const shouldSend = recSendOnStop;
      const elapsed = Math.max(0.5, (Date.now() - recStartedAt) / 1000);
      const chunks = recChunks;
      const recMime = (recorder?.mimeType || mime || 'audio/webm').split(';')[0];
      cleanupRecorder();
      if (shouldSend && chunks.length) {
        const ext = recMime.includes('ogg') ? 'ogg' : recMime.includes('mp4') ? 'm4a' : 'webm';
        const blob = new Blob(chunks, { type: recMime });
        void uploadAndSendBlob(blob, 'audio', `pesan-suara.${ext}`, Number(elapsed.toFixed(1)));
      }
    };
    recorder.start();
    ui.closeTray?.();
    ui.closeLocationPicker?.();
    ui.setRecording?.(true, 0);
    recTimer = setInterval(() => {
      const sec = Math.floor((Date.now() - recStartedAt) / 1000);
      ui.setRecording?.(true, sec);
      if (sec >= MAX_VOICE_SECONDS) stopVoiceRecording(true);
    }, 500);
  }

  function stopVoiceRecording(sendAfter: boolean): void {
    if (!recorder) return;
    recSendOnStop = sendAfter;
    if (recorder.state !== 'inactive') recorder.stop();
    else cleanupRecorder();
  }

  // ===== Domain events (contract §3) =====
  function handleDomainEvent(ev: DomainEvent): void {
    switch (ev.event) {
      case 'message.ack': {
        const { client_msg_id, message_id } = ev.payload as {
          client_msg_id: string;
          message_id: string;
        };
        if (message_id) seen.add(message_id);
        ui.ackPending(client_msg_id);
        break;
      }
      case 'message.new': {
        const m = ev.payload.message as ChatMessage;
        if (ev.payload.status_line) ui.setStatus(ev.payload.status_line as StatusLine);
        if (m.sender === 'team') {
          cancelLeadTimer(); // a real owner reply beats lead capture (§8.5)
          ui.setTyping(false);
        }
        // Own sent messages are never echoed (§3); optimistic copy already rendered.
        if (m.sender !== 'visitor') addMessage(m);
        break;
      }
      case 'autoreply.shown': {
        addMessage(ev.payload.message as ChatMessage);
        api.track('autoreply_shown');
        break;
      }
      case 'lead_capture.request': {
        maybeShowLeadForm(); // server-side timer; local timer is the fallback
        break;
      }
      case 'pow.challenge': {
        const { challenge_id, difficulty_bits } = ev.payload as {
          challenge_id: string;
          difficulty_bits: number;
        };
        void armPow(challenge_id, difficulty_bits); // also fires from the 403/429 body (ADR-006)
        break;
      }
      default:
        if (ev.event.startsWith('call.')) {
          callCtrl.handleDomainEvent(ev);
        }
        break; // unknown events are backward-compatible additions (§10)
    }
  }

  // ===== History poll (ADR-006): the M001 transport for team→visitor =====
  // messages and lead_capture.request. DB is the source of truth (§7.1); the
  // 3 s cadence is the visitor-side latency until DB→realtime broadcast is
  // available on this project. Runs while the panel is open and the tab is
  // visible; reconnect gap-fill (§7.4) covers panel-closed and reconnects.
  const POLL_MS = 3000;
  setInterval(() => {
    if (ui.isOpen() && !document.hidden && lastSeenAt) {
      void fetchAndRender(lastSeenAt);
    }
  }, POLL_MS);
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden && ui.isOpen() && lastSeenAt) void fetchAndRender(lastSeenAt);
  });

  // ===== Lead capture (§8.5): local fallback timer, server event whichever first =====
  let leadTimer: ReturnType<typeof setTimeout> | null = null;

  function armLeadTimer(): void {
    if (leadTimer || leadState() !== null) return;
    leadTimer = setTimeout(maybeShowLeadForm, cfg.chat.lead_capture_after_minutes * 60_000);
  }

  function cancelLeadTimer(): void {
    if (leadTimer) clearTimeout(leadTimer);
    leadTimer = null;
  }

  function maybeShowLeadForm(): void {
    cancelLeadTimer();
    if (leadState() !== null) return;
    setLeadState('shown');
    ui.showLeadForm();
    api.track('lead_capture_shown');
  }

  function submitLead(name: string, whatsapp: string): void {
    ui.hideLeadForm();
    setLeadState('captured');
    void api.lead(name, whatsapp).then(() => api.track('lead_captured'));
  }

  function declineLead(): void {
    ui.hideLeadForm();
    setLeadState('declined'); // silent — the visitor keeps chatting (§3)
  }

  // ===== §8.6 Request-callback (WEB-004): always available — the fallback
  // even when live calling is disabled. The callback_tapped intent nudge
  // fires once per page load; the server dedups per session (§6.8).
  let callbackShown = false;
  function openCallback(): void {
    if (!callbackShown) {
      callbackShown = true;
      api.track('callback_tapped');
    }
    ui.showCallbackForm();
  }
  async function submitCallback(name: string, phone: string, note: string): Promise<void> {
    const status = await api.callback(name, phone, note);
    if (status === 204) {
      ui.callbackDone();
      return;
    }
    if (status === 429) {
      ui.notice('Terlalu banyak permintaan. Coba lagi nanti ya.');
      return;
    }
    ui.notice('Permintaan gagal terkirim. Coba lagi ya.');
  }

  // ===== Typing presence (§4): ephemeral state never hits the DB =====
  let typingTimeout: ReturnType<typeof setTimeout> | null = null;
  function visitorTyping(active: boolean): void {
    rt.trackTyping(active);
    if (typingTimeout) clearTimeout(typingTimeout);
    if (active) typingTimeout = setTimeout(() => rt.trackTyping(false), 2000);
  }

  // ===== Panel open/close: the visitor opens it, never the site (§8.5) =====
  let everOpened = false;
  function closePanel(): void {
    stopVoiceRecording(false);
    ui.close();
    ui.bubble.classList.add('visible');
    ui.bubble.focus();
  }
  function togglePanel(): void {
    if (ui.isOpen()) {
      closePanel();
    } else {
      ui.open();
      ui.hideBubble();
      refreshPublicOverlay();
      // Freshness on open: pull anything that arrived while closed (§7.4).
      if (lastSeenAt) void fetchAndRender(lastSeenAt);
      if (!everOpened) {
        everOpened = true;
        api.track('chat_opened');
      }
    }
  }

  return { api, ui, rt };
}

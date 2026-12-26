/**
 * Widget DOM: delayed bubble (never auto-opens, §8.5), chat panel, message
 * list, honest status line, typing indicator, timed lead-capture form, voice
 * call controls, quick answers, voice note recorder, file/media picker, and
 * location/map picker. Inline CSS keeps it a single-file island; ≥40px tap targets.
 */

import type {
  CallState,
  ChatAttachment,
  ChatMessage,
  ContactConfig,
  PendingMessage,
  QuickAnswerItem,
  ShopLocationConfig,
  StatusLine,
} from './types.ts';
import { CALL_PREPROMPT_TEXT } from './call.ts';

export type MediaPickSource = 'camera' | 'gallery' | 'file';

export interface UIHandlers {
  onBubbleClick: () => void;
  onClose: () => void;
  onSend: (body: string) => void;
  onTypingInput: () => void;
  onLeadSubmit: (name: string, whatsapp: string) => void;
  onLeadDecline: () => void;
  onCallbackOpen: () => void;
  onCallbackSubmit: (name: string, phone: string, note: string) => void;
  onCallClick?: () => void;
  onCallConfirm?: () => void;
  onCallCancelPreprompt?: () => void;
  onCallMute?: () => void;
  onCallHangup?: () => void;
  onFilePicked?: (file: File, source: MediaPickSource) => void;
  onLocationSend?: (loc: { lat: number; lng: number; label?: string; address?: string }) => void;
  onVoiceStart?: () => void;
  onVoiceCancel?: () => void;
  onVoiceSend?: () => void;
  onQuickAnswer?: (qa: QuickAnswerItem) => void;
}

export interface WidgetUI {
  bubble: HTMLElement;
  panel: HTMLElement;
  showBubbleAfter(ms: number): void;
  hideBubble(): void;
  isOpen(): boolean;
  open(): void;
  close(): void;
  addMessage(m: ChatMessage | PendingMessage): void;
  /** Reconcile an optimistic message with its server ack (message.ack). */
  ackPending(clientMsgId: string, attachments?: ChatAttachment[]): void;
  markPendingFailed(clientMsgId: string): void;
  setStatus(status: StatusLine): void;
  setTyping(typing: boolean): void;
  showLeadForm(): void;
  hideLeadForm(): void;
  notice(text: string): void;
  setContact(c: ContactConfig | null): void;
  setQuickAnswers?(items: QuickAnswerItem[]): void;
  setShopLocation?(loc: ShopLocationConfig | null): void;
  setRecording?(active: boolean, durationSec?: number): void;
  closeTray?(): void;
  closeLocationPicker?(): void;
  showCallbackForm(): void;
  callbackDone(): void;
  setCallEnabled?(enabled: boolean): void;
  showPreprompt?(): void;
  hidePreprompt?(): void;
  setCallState?(state: CallState, detail?: { durationSec?: number; label?: string }): void;
  setMuted?(muted: boolean): void;
  attachRemoteAudio?(stream: MediaStream): void;
  clearRemoteAudio?(): void;
}

const STATUS_TEMPLATE = (minutes: number) => `Biasanya membalas dalam ~${minutes} menit`;

function svg(d: string, size = 18, sw = 2): string {
  return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
}

const IC_BACK = svg('<path d="m15 18-6-6 6-6"/>', 20);
const IC_PHONE = svg(
  '<path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.79 19.79 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6A19.79 19.79 0 0 1 2.12 4.18 2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.12.9.33 1.77.62 2.6a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.83.29 1.7.5 2.6.62A2 2 0 0 1 22 16.92z"/>',
  16,
);
const IC_PLUS = svg('<path d="M12 5v14M5 12h14"/>', 20, 2.2);
const IC_SEND = svg('<path d="m22 2-7 20-4-9-9-4Z"/><path d="M22 2 11 13"/>', 17);
const IC_MIC = svg(
  '<rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 10a7 7 0 0 0 14 0M12 17v5M8 22h8"/>',
  17,
);
const IC_CAM = svg(
  '<path d="M14.5 4h-5L7 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2h-3l-2.5-3z"/><circle cx="12" cy="13" r="3"/>',
  18,
);
const IC_IMG = svg(
  '<rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="m21 15-5-5L5 21"/>',
  18,
);
const IC_FILE = svg(
  '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M8 13h8M8 17h5"/>',
  18,
);
const IC_PIN = svg(
  '<path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z"/><circle cx="12" cy="10" r="3"/>',
  18,
);
const IC_WA = svg(
  '<path d="M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5z"/>',
  15,
);
const IC_CAL = svg(
  '<path d="M16 2v4M8 2v4M3 10h18"/><rect x="3" y="4" width="18" height="18" rx="2"/>',
  15,
);

function formatClock(sec: number): string {
  const s = Math.max(0, Math.floor(sec));
  return `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
}

function formatBytes(n?: number): string {
  if (!n || n <= 0) return '';
  if (n < 1024) return `${n} B`;
  if (n < 1024 * 1024) return `${Math.round(n / 1024)} KB`;
  return `${(n / (1024 * 1024)).toFixed(1)} MB`;
}

function safeUrl(raw?: string): string | null {
  if (!raw) return null;
  if (raw.startsWith('/') || raw.startsWith('blob:')) return raw;
  if (/^data:(image|audio|video)\//i.test(raw)) return raw;
  try {
    const u = new URL(raw);
    if (u.protocol === 'https:' || u.protocol === 'http:') return u.href;
  } catch {
    /* ignore */
  }
  return null;
}

function osmEmbedUrl(lat: number, lng: number): string {
  const d = 0.005;
  const bbox = `${(lng - d).toFixed(5)},${(lat - d).toFixed(5)},${(lng + d).toFixed(5)},${(lat + d).toFixed(5)}`;
  return `https://www.openstreetmap.org/export/embed.html?bbox=${bbox}&layer=mapnik&marker=${lat.toFixed(5)},${lng.toFixed(5)}`;
}

function mapsHref(lat: number, lng: number): string {
  return `https://www.google.com/maps/search/?api=1&query=${lat.toFixed(6)},${lng.toFixed(6)}`;
}

export function createUI(handlers: UIHandlers): WidgetUI {
  const root = document.createElement('div');
  root.id = 'lk-widget';
  root.innerHTML = `
    <style>
      #lk-widget { position: fixed; bottom: 16px; right: 16px; z-index: 9999; font: 15px/1.45 'Instrument Sans', system-ui, -apple-system, sans-serif; color: #191C1B; }
      #lk-widget :where(*) { box-sizing: border-box; margin: 0; }
      #lk-widget :focus-visible { outline: 2px solid #0E5244; outline-offset: 2px; }
      .lk-bubble {
        display: none; align-items: center; gap: 10px; height: 52px; max-width: 340px;
        padding: 0 20px 0 14px; border-radius: 9999px; border: 0;
        background: #0E5244; color: #FFFFFF; font: 600 14px/1 'Instrument Sans', system-ui, -apple-system, sans-serif;
        white-space: nowrap; overflow: hidden; cursor: pointer;
        box-shadow: 0 6px 20px rgba(25,28,27,.24);
      }
      .lk-bubble.visible { display: inline-flex; animation: lk-bubble-enter .65s cubic-bezier(.22,1,.36,1) both; }
      .lk-bubble-icon { flex: 0 0 auto; width: 24px; height: 24px; display: inline-flex; align-items: center; justify-content: center; }
      .lk-bubble-label { overflow: hidden; text-overflow: ellipsis; }
      @keyframes lk-bubble-enter {
        0% { opacity: 0; transform: translateY(20px) scale(.82); max-width: 52px; padding: 0 14px; }
        45% { opacity: 1; transform: translateY(0) scale(1); max-width: 52px; padding: 0 14px; }
        100% { opacity: 1; transform: translateY(0) scale(1); max-width: 340px; padding: 0 20px 0 14px; }
      }
      .lk-panel { display: none; flex-direction: column; position: fixed; top: 0; right: 0; bottom: 0; width: min(390px, 100vw); height: 100vh; height: 100dvh;
        background: #F0EFE7; border-left: 1px solid #E3E1D8; box-shadow: -8px 0 28px rgba(25,28,27,.14); overflow: hidden; }
      .lk-panel.visible { display: flex; }
      .lk-head { display: flex; align-items: center; gap: 10px; background: #F8F7F2; color: #191C1B; padding: 10px 12px; border-bottom: 1px solid #E3E1D8; flex: 0 0 auto; }
      .lk-close { display: inline-flex; align-items: center; justify-content: center; background: none; border: 0; color: #191C1B; cursor: pointer; min-width: 36px; min-height: 36px; border-radius: 9999px; flex: 0 0 auto; }
      .lk-close:hover { background: #ECEBE2; }
      .lk-avatar { width: 38px; height: 38px; border-radius: 9999px; background: #DCE7E1; color: #0E4D3B; font-weight: 700; font-size: 13px; display: inline-flex; align-items: center; justify-content: center; flex: 0 0 auto; letter-spacing: .02em; }
      .lk-head-meta { flex: 1; min-width: 0; }
      .lk-head strong { display: block; font-size: 15px; font-weight: 600; line-height: 1.2; color: #191C1B; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
      .lk-status { font-size: 12px; color: #5A625E; line-height: 1.25; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; margin-top: 2px; }
      .lk-call-btn { height: 36px; padding: 0 12px; border-radius: 9999px; border: 0; background: #0E4D3B; color: #FFFFFF; display: inline-flex; align-items: center; justify-content: center; gap: 6px; font: 600 12px/1 inherit; cursor: pointer; flex: 0 0 auto; white-space: nowrap; }
      .lk-call-btn:hover { background: #0A3A2C; }
      .lk-call-btn[hidden] { display: none; }
      @media (max-width: 340px) { .lk-call-btn { width: 36px; padding: 0; } .lk-call-label { display: none; } }
      .lk-msgs { flex: 1; overflow-y: auto; padding: 16px 14px; display: flex; flex-direction: column; gap: 10px; background: #F0EFE7; }
      .lk-msg { max-width: 82%; padding: 10px 14px; border-radius: 14px 14px 14px 4px; background: #FFFFFF; color: #191C1B; border: 1px solid #E5E3DA; box-shadow: 0 1px 2px rgba(25,28,27,.05); overflow-wrap: break-word; font-size: 14px; line-height: 1.45; }
      .lk-msg.visitor { position: relative; align-self: flex-end; background: #0E4D3B; color: #FFFFFF; border-color: #0E4D3B; border-radius: 14px 14px 4px 14px; box-shadow: none; margin-bottom: 18px; }
      .lk-msg.system { background: transparent; border: 0; box-shadow: none; color: #5A625E; font-size: 12px; align-self: center; padding: 4px 10px; text-align: center; }
      .lk-msg .lk-state { position: absolute; right: 2px; bottom: -18px; font: 10.5px/1.2 ui-monospace, SFMono-Regular, Menlo, monospace; color: #5A625E; text-align: right; white-space: nowrap; }
      .lk-msg-text { white-space: pre-wrap; }
      .lk-atts { display: flex; flex-direction: column; gap: 6px; margin-bottom: 4px; }
      .lk-atts:last-child { margin-bottom: 0; }
      .lk-att-img { display: block; max-width: 230px; max-height: 220px; width: 100%; border-radius: 10px; object-fit: cover; background: rgba(0,0,0,.08); }
      .lk-att-vid { display: block; max-width: 240px; max-height: 200px; width: 100%; border-radius: 10px; background: #111; }
      .lk-att-audio-wrap { display: flex; flex-direction: column; gap: 3px; min-width: 200px; }
      .lk-att-audio-meta { font-size: 11px; opacity: .85; font-weight: 600; }
      .lk-att-audio { width: 100%; height: 34px; }
      .lk-att-card { display: flex; align-items: center; gap: 8px; padding: 8px 10px; border-radius: 10px; border: 1px solid rgba(25,28,27,.14); background: rgba(255,255,255,.12); color: inherit; text-decoration: none; font-size: 12.5px; }
      .lk-msg.team .lk-att-card, .lk-msg.system .lk-att-card { background: #F8F7F2; }
      .lk-att-card-ic { flex: 0 0 auto; width: 30px; height: 30px; border-radius: 8px; background: rgba(255,255,255,.2); display: inline-flex; align-items: center; justify-content: center; }
      .lk-msg.team .lk-att-card-ic { background: #DCE7E1; color: #0E4D3B; }
      .lk-att-card-meta { min-width: 0; flex: 1; }
      .lk-att-card-name { display: block; font-weight: 600; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
      .lk-att-card-sub { display: block; font-size: 11px; opacity: .82; }
      .lk-typing { font-size: 12px; color: #5A625E; min-height: 1em; padding: 0 14px 4px; background: #F0EFE7; }
      .lk-notice { font-size: 12px; color: #BA1A1A; padding: 0 14px 6px; min-height: 0; background: #F0EFE7; }
      .lk-notice:empty { display: none; }
      .lk-qrs { display: none; gap: 6px; padding: 6px 12px; overflow-x: auto; background: #F0EFE7; flex: 0 0 auto; scrollbar-width: none; }
      .lk-qrs.visible { display: flex; }
      .lk-qr { flex: 0 0 auto; min-height: 32px; padding: 0 12px; border-radius: 9999px; border: 1px solid #D5D3C8; background: #FFFFFF; color: #0E4D3B; font: 500 12px/1 inherit; cursor: pointer; white-space: nowrap; }
      .lk-qr:hover { border-color: #0E4D3B; }
      .lk-rec { display: none; align-items: center; gap: 8px; padding: 10px 12px; border-top: 1px solid #E3E1D8; background: #FAF9F5; flex: 0 0 auto; }
      .lk-rec.visible { display: flex; }
      .lk-rec-dot { width: 10px; height: 10px; border-radius: 50%; background: #BA1A1A; flex: 0 0 auto; animation: lk-pulse 1s ease-in-out infinite; }
      @keyframes lk-pulse { 50% { opacity: .35; } }
      .lk-rec-time { flex: 1; font: 600 13px/1 ui-monospace, SFMono-Regular, Menlo, monospace; color: #191C1B; }
      .lk-rec button { min-height: 36px; padding: 0 14px; border-radius: 9999px; border: 0; font: 600 12px/1 inherit; cursor: pointer; }
      .lk-rec-cancel { background: #ECEBE2; color: #191C1B; }
      .lk-rec-send { background: #0E4D3B; color: #FFFFFF; }
      .lk-loc { display: none; flex-direction: column; gap: 8px; padding: 10px 12px 12px; border-top: 1px solid #E3E1D8; background: #FAF9F5; flex: 0 0 auto; }
      .lk-loc.visible { display: flex; }
      .lk-loc-head { display: flex; align-items: center; justify-content: space-between; font-size: 13px; font-weight: 600; color: #191C1B; }
      .lk-loc-close { background: none; border: 0; color: #5A625E; font-size: 18px; line-height: 1; width: 32px; height: 32px; border-radius: 9999px; cursor: pointer; }
      .lk-map-frame { width: 100%; height: 132px; border: 1px solid #D5D3C8; border-radius: 12px; background: #E3E1D8; }
      .lk-map-frame[hidden] { display: none; }
      .lk-loc-coords { font: 11.5px/1.3 ui-monospace, SFMono-Regular, Menlo, monospace; color: #5A625E; }
      .lk-loc-btns { display: flex; gap: 6px; flex-wrap: wrap; }
      .lk-loc-btns button { min-height: 34px; padding: 0 12px; border-radius: 9999px; border: 1px solid #D5D3C8; background: #FFFFFF; color: #0E4D3B; font: 600 12px/1 inherit; cursor: pointer; }
      .lk-loc-btns button[hidden] { display: none; }
      .lk-loc-label { width: 100%; min-height: 36px; padding: 0 12px; border: 1px solid #D5D3C8; border-radius: 10px; background: #FFFFFF; color: #191C1B; font: 13px/1.3 inherit; }
      .lk-loc-foot { display: flex; justify-content: flex-end; gap: 8px; }
      .lk-loc-foot button { min-height: 36px; padding: 0 14px; border-radius: 9999px; border: 0; font: 600 12px/1 inherit; cursor: pointer; }
      .lk-loc-cancel { background: #ECEBE2; color: #191C1B; }
      .lk-loc-send { background: #0E4D3B; color: #FFFFFF; }
      .lk-loc-send:disabled { opacity: .45; cursor: not-allowed; }
      .lk-form { display: flex; align-items: center; gap: 8px; padding: 10px 12px; border-top: 1px solid #E3E1D8; background: #FAF9F5; flex: 0 0 auto; }
      .lk-form.hidden-rec { display: none; }
      .lk-plus { width: 40px; height: 40px; border-radius: 9999px; border: 0; background: #0E4D3B; color: #FFFFFF; display: inline-flex; align-items: center; justify-content: center; cursor: pointer; flex: 0 0 auto; transition: transform .18s ease; }
      .lk-plus[aria-expanded="true"] { transform: rotate(45deg); }
      .lk-input-wrap { flex: 1; min-width: 0; display: flex; align-items: center; min-height: 40px; padding: 0 4px 0 14px; border-radius: 9999px; background: #ECEBE2; border: 1px solid #DFDDD3; }
      .lk-input { flex: 1; min-width: 0; min-height: 38px; padding: 0; border: 0; background: transparent; font: 14px/1.4 inherit; color: #191C1B; outline: none; }
      .lk-input::placeholder { color: #6E7571; }
      .lk-mic-btn { width: 34px; height: 34px; border-radius: 9999px; border: 0; background: transparent; color: #0E4D3B; display: inline-flex; align-items: center; justify-content: center; cursor: pointer; flex: 0 0 auto; }
      .lk-mic-btn:hover { background: #DCE7E1; }
      .lk-send { width: 40px; height: 40px; border-radius: 9999px; border: 0; background: #0E4D3B; color: #FFFFFF; display: inline-flex; align-items: center; justify-content: center; cursor: pointer; flex: 0 0 auto; }
      .lk-contact { display: none; flex-direction: column; gap: 10px; padding: 8px 12px 12px; background: #FAF9F5; border-top: 1px solid #EAE8DF; flex: 0 0 auto; }
      .lk-contact.open { display: flex; }
      .lk-tray-handle { width: 36px; height: 4px; border-radius: 9999px; background: #D5D3C8; margin: 0 auto 2px; }
      .lk-attach-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
      .lk-att-tile { min-height: 64px; padding: 8px 4px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 4px; border-radius: 14px; border: 1px solid #E5E3DA; background: #FFFFFF; color: #0E4D3B; font: 600 11px/1.2 inherit; cursor: pointer; }
      .lk-att-tile:hover { border-color: #0E4D3B; }
      .lk-contact-links { display: flex; gap: 8px; }
      .lk-contact-links a, .lk-contact-links button { flex: 1; min-height: 40px; padding: 6px 8px; display: inline-flex; align-items: center; justify-content: center; gap: 6px; border-radius: 9999px; border: 1px solid #E5E3DA; background: #FFFFFF; color: #0E4D3B; font: 600 11.5px/1.1 inherit; text-decoration: none; cursor: pointer; }
      .lk-contact-links a:hover, .lk-contact-links button:hover { border-color: #0E4D3B; }
      .lk-tile-ic { width: 30px; height: 30px; border-radius: 9px; background: #DCE7E1; color: #0E4D3B; display: inline-flex; align-items: center; justify-content: center; }
      .lk-contact [hidden] { display: none; }
      .lk-lead { display: none; padding: 10px 14px; border-top: 1px solid #E3E1D8; background: #FAF9F5; font-size: 13px; }
      .lk-lead.visible { display: block; }
      .lk-lead input { width: 100%; min-height: 40px; margin-top: 6px; padding: 0 12px; border: 1px solid #D5D3C8; border-radius: 10px; background: #FFFFFF; color: #191C1B; }
      .lk-lead .lk-row { display: flex; gap: 8px; margin-top: 8px; align-items: center; }
      .lk-lead button { min-height: 38px; padding: 0 14px; border: 0; border-radius: 9999px; cursor: pointer; font-weight: 600; }
      .lk-lead .lk-ok { background: #0E4D3B; color: #FFFFFF; }
      .lk-lead .lk-no { background: none; color: #5A625E; }
      .lk-cb { display: none; padding: 10px 14px; border-top: 1px solid #E3E1D8; background: #FAF9F5; font-size: 13px; }
      .lk-cb.visible { display: block; }
      .lk-cb input { width: 100%; min-height: 40px; margin-top: 6px; padding: 0 12px; border: 1px solid #D5D3C8; border-radius: 10px; background: #FFFFFF; color: #191C1B; }
      .lk-cb button { min-height: 40px; margin-top: 8px; padding: 0 18px; border: 0; border-radius: 9999px; background: #0E4D3B; color: #FFFFFF; cursor: pointer; font-weight: 600; }
      .lk-preprompt, .lk-call-bar { display: none; padding: 10px 14px; border-bottom: 1px solid #E3E1D8; background: #FAF9F5; font-size: 13px; }
      .lk-preprompt.visible { display: block; }
      .lk-call-bar.visible { display: flex; align-items: center; justify-content: space-between; gap: 8px; background: #DCE7E1; }
      .lk-preprompt .lk-row, .lk-call-actions { display: flex; gap: 8px; margin-top: 8px; }
      .lk-call-actions { margin-top: 0; }
      .lk-preprompt button, .lk-call-bar button { min-height: 36px; padding: 0 14px; border: 0; border-radius: 9999px; cursor: pointer; font-size: 12px; font-weight: 600; }
      .lk-call-go { background: #0E4D3B; color: #FFFFFF; }
      .lk-call-cancel, .lk-call-mute { background: #FFFFFF; color: #191C1B; border: 1px solid #D5D3C8 !important; }
      .lk-call-end { background: #BA1A1A; color: #FFFFFF; }
    </style>
    <button class="lk-bubble" aria-label="Buka chat">
      <span class="lk-bubble-icon" aria-hidden="true">💬</span>
      <span class="lk-bubble-label">Mari kak silakan, cari apa?</span>
    </button>
    <section class="lk-panel" role="dialog" aria-modal="true" aria-label="Chat" hidden>
      <header class="lk-head">
        <button type="button" class="lk-close" aria-label="Tutup chat">${IC_BACK}</button>
        <span class="lk-avatar" aria-hidden="true">LK</span>
        <div class="lk-head-meta">
          <strong class="lk-title"></strong>
          <div class="lk-status"></div>
        </div>
        <button type="button" class="lk-call-btn" aria-label="Panggilan Suara" hidden>${IC_PHONE}<span class="lk-call-label">Telepon</span></button>
      </header>
      <div class="lk-preprompt" role="region" aria-label="Izin mikrofon">
        <p class="lk-preprompt-text"></p>
        <div class="lk-row">
          <button type="button" class="lk-call-go">Izinkan &amp; Telepon</button>
          <button type="button" class="lk-call-cancel">Batal</button>
        </div>
      </div>
      <div class="lk-call-bar" role="status" aria-live="polite">
        <span class="lk-call-status"></span>
        <div class="lk-call-actions">
          <button type="button" class="lk-call-mute">Bisu</button>
          <button type="button" class="lk-call-end">Akhiri</button>
        </div>
      </div>
      <audio class="lk-remote-audio" autoplay playsinline hidden></audio>
      <div class="lk-msgs" role="log" aria-live="polite" aria-relevant="additions"></div>
      <div class="lk-typing" role="status" aria-live="polite"></div>
      <div class="lk-notice" role="alert"></div>
      <div class="lk-qrs" aria-label="Pertanyaan cepat"></div>
      <div class="lk-loc" role="region" aria-label="Pilih lokasi">
        <div class="lk-loc-head">
          <span>Bagikan Lokasi</span>
          <button type="button" class="lk-loc-close" aria-label="Tutup pemilih lokasi">×</button>
        </div>
        <iframe class="lk-map-frame" title="Pratinjau peta lokasi" loading="lazy" referrerpolicy="no-referrer" sandbox="allow-scripts allow-same-origin" hidden></iframe>
        <div class="lk-loc-coords">Pilih lokasi Anda atau lokasi toko.</div>
        <div class="lk-loc-btns">
          <button type="button" class="lk-loc-gps">Gunakan lokasi saya</button>
          <button type="button" class="lk-loc-shop" hidden>Lokasi toko</button>
        </div>
        <input class="lk-loc-label" placeholder="Label atau patokan (opsional)" aria-label="Label lokasi" maxlength="120" />
        <div class="lk-loc-foot">
          <button type="button" class="lk-loc-cancel">Batal</button>
          <button type="button" class="lk-loc-send" disabled>Kirim Lokasi</button>
        </div>
      </div>
      <div class="lk-rec" role="status" aria-live="polite">
        <span class="lk-rec-dot" aria-hidden="true"></span>
        <span class="lk-rec-time">00:00</span>
        <button type="button" class="lk-rec-cancel">Batal</button>
        <button type="button" class="lk-rec-send">Kirim</button>
      </div>
      <form class="lk-form">
        <button type="button" class="lk-plus" aria-label="Tambah lampiran" aria-expanded="false">${IC_PLUS}</button>
        <div class="lk-input-wrap">
          <input class="lk-input" placeholder="Tulis pesan…" aria-label="Pesan" maxlength="2000" autocomplete="off" />
          <button type="button" class="lk-mic-btn" aria-label="Rekam pesan suara">${IC_MIC}</button>
        </div>
        <button type="submit" class="lk-send" aria-label="Kirim pesan">${IC_SEND}</button>
      </form>
      <div class="lk-contact">
        <div class="lk-tray-handle" aria-hidden="true"></div>
        <div class="lk-attach-grid">
          <button type="button" class="lk-att-tile lk-att-camera" aria-label="Ambil foto atau video dari kamera"><span class="lk-tile-ic" aria-hidden="true">${IC_CAM}</span><span>Kamera</span></button>
          <button type="button" class="lk-att-tile lk-att-gallery" aria-label="Pilih foto atau video dari galeri"><span class="lk-tile-ic" aria-hidden="true">${IC_IMG}</span><span>Galeri</span></button>
          <button type="button" class="lk-att-tile lk-att-file" aria-label="Lampirkan file"><span class="lk-tile-ic" aria-hidden="true">${IC_FILE}</span><span>File</span></button>
          <button type="button" class="lk-att-tile lk-att-loc" aria-label="Kirim lokasi atau peta"><span class="lk-tile-ic" aria-hidden="true">${IC_PIN}</span><span>Lokasi</span></button>
        </div>
        <input class="lk-file-camera" type="file" accept="image/*,video/*" capture="environment" hidden />
        <input class="lk-file-gallery" type="file" accept="image/*,video/*" hidden />
        <input class="lk-file-doc" type="file" accept=".pdf,.doc,.docx,.xls,.xlsx,.csv,.txt,.zip,image/*,video/*,audio/*" hidden />
        <div class="lk-contact-links">
          <a class="lk-wa" target="_blank" rel="noopener" hidden>${IC_WA}<span>WhatsApp</span></a>
          <a class="lk-tel" hidden>${IC_PHONE}<span>Telepon</span></a>
          <button type="button" class="lk-cb-open">${IC_CAL}<span>Minta dihubungi</span></button>
        </div>
      </div>
      <div class="lk-lead">
        <p class="lk-lead-text"></p>
        <input class="lk-name" placeholder="Nama (opsional)" aria-label="Nama" />
        <input class="lk-wa" placeholder="Nomor WhatsApp (opsional)" aria-label="WhatsApp" inputmode="tel" />
        <div class="lk-row">
          <button type="button" class="lk-ok">Kirim kontak</button>
          <button type="button" class="lk-no">Lewati, lanjut chat</button>
        </div>
      </div>
      <div class="lk-cb">
        <form class="lk-cb-form">
          <input class="lk-cb-name" placeholder="Nama" aria-label="Nama" maxlength="80" required />
          <input class="lk-cb-phone" placeholder="Nomor HP / WhatsApp" aria-label="Nomor telepon" inputmode="tel" maxlength="32" required />
          <input class="lk-cb-note" placeholder="Catatan (opsional)" aria-label="Catatan" maxlength="500" />
          <button type="submit">Kirim permintaan</button>
        </form>
        <p class="lk-cb-done" role="status" hidden>Terima kasih! Permintaanmu sudah masuk — kami akan menghubungi kamu.</p>
      </div>
    </section>`;
  document.body.append(root);

  const $ = <T extends HTMLElement>(sel: string) => root.querySelector(sel) as T;
  const bubble = $('.lk-bubble');
  const panel = $('.lk-panel');
  const msgs = $('.lk-msgs');
  const typingEl = $('.lk-typing');
  const noticeEl = $('.lk-notice');
  const formEl = $('.lk-form');
  const input = $('.lk-input') as HTMLInputElement;
  const lead = $('.lk-lead');
  const plusBtn = $('.lk-plus');
  const contactTray = $('.lk-contact');
  const recBar = $('.lk-rec');
  const recTime = $('.lk-rec-time');
  const qrsEl = $('.lk-qrs');
  const locCard = $('.lk-loc');
  const mapFrame = $('.lk-map-frame') as HTMLIFrameElement;
  const locCoords = $('.lk-loc-coords');
  const locShopBtn = $('.lk-loc-shop') as HTMLButtonElement;
  const locLabel = $('.lk-loc-label') as HTMLInputElement;
  const locSendBtn = $('.lk-loc-send') as HTMLButtonElement;

  let shopLoc: ShopLocationConfig | null = null;
  let pickedLoc: { lat: number; lng: number; address?: string } | null = null;

  function setTrayOpen(open: boolean): void {
    contactTray.classList.toggle('open', open);
    plusBtn.setAttribute('aria-expanded', String(open));
  }

  function applyPickedLocation(lat: number, lng: number, address?: string): void {
    pickedLoc = { lat, lng, ...(address ? { address } : {}) };
    locCoords.textContent = address
      ? `${address} (${lat.toFixed(5)}, ${lng.toFixed(5)})`
      : `${lat.toFixed(5)}, ${lng.toFixed(5)}`;
    mapFrame.src = osmEmbedUrl(lat, lng);
    mapFrame.removeAttribute('hidden');
    locSendBtn.disabled = false;
  }

  function openLocationPicker(): void {
    setTrayOpen(false);
    locCard.classList.add('visible');
    if (
      !pickedLoc &&
      typeof shopLoc?.lat === 'number' &&
      typeof shopLoc?.lng === 'number' &&
      Number.isFinite(shopLoc.lat) &&
      Number.isFinite(shopLoc.lng)
    ) {
      applyPickedLocation(shopLoc.lat, shopLoc.lng, shopLoc.address);
    }
  }

  function closeLocationPicker(): void {
    locCard.classList.remove('visible');
  }

  bubble.addEventListener('click', handlers.onBubbleClick);
  $('.lk-close').addEventListener('click', handlers.onClose);
  panel.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
      e.preventDefault();
      if (locCard.classList.contains('visible')) closeLocationPicker();
      else handlers.onClose();
    } else if (e.key === 'Tab') {
      trapTab(panel, e);
    }
  });
  formEl.addEventListener('submit', (e) => {
    e.preventDefault();
    const body = input.value.trim();
    if (body) {
      input.value = '';
      handlers.onSend(body);
    }
  });
  input.addEventListener('input', handlers.onTypingInput);
  $('.lk-mic-btn').addEventListener('click', () => handlers.onVoiceStart?.());
  $('.lk-rec-cancel').addEventListener('click', () => handlers.onVoiceCancel?.());
  $('.lk-rec-send').addEventListener('click', () => handlers.onVoiceSend?.());

  const cameraIn = $('.lk-file-camera') as HTMLInputElement;
  const galleryIn = $('.lk-file-gallery') as HTMLInputElement;
  const docIn = $('.lk-file-doc') as HTMLInputElement;
  const bindPicker = (el: HTMLInputElement, source: MediaPickSource) => {
    el.addEventListener('change', () => {
      const f = el.files?.[0];
      el.value = '';
      if (f) {
        setTrayOpen(false);
        handlers.onFilePicked?.(f, source);
      }
    });
  };
  bindPicker(cameraIn, 'camera');
  bindPicker(galleryIn, 'gallery');
  bindPicker(docIn, 'file');
  $('.lk-att-camera').addEventListener('click', () => cameraIn.click());
  $('.lk-att-gallery').addEventListener('click', () => galleryIn.click());
  $('.lk-att-file').addEventListener('click', () => docIn.click());
  $('.lk-att-loc').addEventListener('click', openLocationPicker);

  $('.lk-loc-close').addEventListener('click', closeLocationPicker);
  $('.lk-loc-cancel').addEventListener('click', closeLocationPicker);
  $('.lk-loc-gps').addEventListener('click', () => {
    if (!navigator.geolocation?.getCurrentPosition) {
      noticeEl.textContent = 'Browser tidak mendukung lokasi otomatis.';
      return;
    }
    noticeEl.textContent = '';
    locCoords.textContent = 'Mengambil lokasi…';
    navigator.geolocation.getCurrentPosition(
      (pos) => applyPickedLocation(pos.coords.latitude, pos.coords.longitude),
      () => {
        noticeEl.textContent = 'Izin lokasi ditolak. Anda tetap bisa kirim lokasi toko.';
        locCoords.textContent = pickedLoc
          ? `${pickedLoc.lat.toFixed(5)}, ${pickedLoc.lng.toFixed(5)}`
          : 'Lokasi tidak tersedia.';
      },
      { enableHighAccuracy: true, timeout: 10000 },
    );
  });
  locShopBtn.addEventListener('click', () => {
    if (
      typeof shopLoc?.lat === 'number' &&
      typeof shopLoc?.lng === 'number' &&
      Number.isFinite(shopLoc.lat) &&
      Number.isFinite(shopLoc.lng)
    ) {
      applyPickedLocation(shopLoc.lat, shopLoc.lng, shopLoc.address);
    }
  });
  locSendBtn.addEventListener('click', () => {
    if (!pickedLoc) return;
    const label = locLabel.value.trim();
    handlers.onLocationSend?.({
      lat: pickedLoc.lat,
      lng: pickedLoc.lng,
      ...(pickedLoc.address ? { address: pickedLoc.address } : {}),
      ...(label ? { label } : {}),
    });
    locLabel.value = '';
    closeLocationPicker();
  });

  $('.lk-ok').addEventListener('click', () => {
    handlers.onLeadSubmit(
      ($('.lk-name') as HTMLInputElement).value.trim(),
      ($('.lk-wa') as HTMLInputElement).value.trim(),
    );
  });
  $('.lk-no').addEventListener('click', handlers.onLeadDecline);
  plusBtn.addEventListener('click', () => {
    closeLocationPicker();
    setTrayOpen(!contactTray.classList.contains('open'));
  });
  $('.lk-cb-open').addEventListener('click', handlers.onCallbackOpen);
  $('.lk-preprompt-text').textContent = CALL_PREPROMPT_TEXT;
  $('.lk-call-btn').addEventListener('click', () => handlers.onCallClick?.());
  $('.lk-call-go').addEventListener('click', () => handlers.onCallConfirm?.());
  $('.lk-call-cancel').addEventListener('click', () => handlers.onCallCancelPreprompt?.());
  $('.lk-call-mute').addEventListener('click', () => handlers.onCallMute?.());
  $('.lk-call-end').addEventListener('click', () => handlers.onCallHangup?.());
  $('.lk-cb-form').addEventListener('submit', (e) => {
    e.preventDefault();
    const name = ($('.lk-cb-name') as HTMLInputElement).value.trim();
    const phone = ($('.lk-cb-phone') as HTMLInputElement).value.trim();
    const note = ($('.lk-cb-note') as HTMLInputElement).value.trim();
    if (!name || !phone) {
      noticeEl.textContent = 'Nama dan nomor wajib diisi.';
      return;
    }
    handlers.onCallbackSubmit(name, phone, note);
  });

  function stateGlyph(state: PendingMessage['state']): string {
    if (state === 'delivered') return '✓✓ terkirim';
    if (state === 'failed') return 'gagal kirim — ketuk untuk ulangi';
    return '✓ terkirim';
  }

  function renderAttachments(list: ChatAttachment[]): HTMLElement {
    const wrap = document.createElement('div');
    wrap.className = 'lk-atts';
    for (const att of list) {
      if (att.kind === 'location' && typeof att.lat === 'number' && typeof att.lng === 'number') {
        const a = document.createElement('a');
        a.className = 'lk-att-card lk-att-location';
        a.href = mapsHref(att.lat, att.lng);
        a.target = '_blank';
        a.rel = 'noopener';
        const ic = document.createElement('span');
        ic.className = 'lk-att-card-ic';
        ic.innerHTML = IC_PIN;
        const meta = document.createElement('span');
        meta.className = 'lk-att-card-meta';
        const name = document.createElement('span');
        name.className = 'lk-att-card-name';
        name.textContent = att.label || att.address || 'Lokasi dibagikan';
        const sub = document.createElement('span');
        sub.className = 'lk-att-card-sub';
        sub.textContent = `${att.lat.toFixed(5)}, ${att.lng.toFixed(5)} · Buka di Maps`;
        meta.append(name, sub);
        a.append(ic, meta);
        wrap.append(a);
        continue;
      }
      const href = safeUrl(att.url);
      if (att.kind === 'image' && href) {
        const a = document.createElement('a');
        a.href = href;
        a.target = '_blank';
        a.rel = 'noopener';
        const img = document.createElement('img');
        img.className = 'lk-att-img';
        img.src = href;
        img.alt = att.name || 'Foto';
        img.loading = 'lazy';
        a.append(img);
        wrap.append(a);
        continue;
      }
      if (att.kind === 'video' && href) {
        const vid = document.createElement('video');
        vid.className = 'lk-att-vid';
        vid.src = href;
        vid.controls = true;
        vid.playsInline = true;
        vid.preload = 'metadata';
        wrap.append(vid);
        continue;
      }
      if (att.kind === 'audio') {
        const box = document.createElement('div');
        box.className = 'lk-att-audio-wrap';
        const meta = document.createElement('span');
        meta.className = 'lk-att-audio-meta';
        meta.textContent =
          typeof att.duration_sec === 'number'
            ? `Pesan suara · ${formatClock(att.duration_sec)}`
            : 'Pesan suara';
        box.append(meta);
        if (href) {
          const audio = document.createElement('audio');
          audio.className = 'lk-att-audio';
          audio.src = href;
          audio.controls = true;
          audio.preload = 'none';
          box.append(audio);
        }
        wrap.append(box);
        continue;
      }
      const card = document.createElement(href ? 'a' : 'div');
      card.className = 'lk-att-card';
      if (href && card instanceof HTMLAnchorElement) {
        card.href = href;
        card.target = '_blank';
        card.rel = 'noopener';
      }
      const ic = document.createElement('span');
      ic.className = 'lk-att-card-ic';
      ic.innerHTML = IC_FILE;
      const meta = document.createElement('span');
      meta.className = 'lk-att-card-meta';
      const name = document.createElement('span');
      name.className = 'lk-att-card-name';
      name.textContent = att.name || 'Dokumen';
      const sizeStr = formatBytes(att.size_bytes);
      meta.append(name);
      if (sizeStr) {
        const sub = document.createElement('span');
        sub.className = 'lk-att-card-sub';
        sub.textContent = sizeStr;
        meta.append(sub);
      }
      card.append(ic, meta);
      wrap.append(card);
    }
    return wrap;
  }

  const ui: WidgetUI = {
    bubble,
    panel,
    showBubbleAfter(ms: number) {
      setTimeout(() => bubble.classList.add('visible'), ms);
    },
    hideBubble() {
      bubble.classList.remove('visible');
    },
    isOpen: () => panel.classList.contains('visible'),
    open() {
      const titleText = ($('.lk-title').textContent ?? '').trim();
      if (titleText) {
        $('.lk-avatar').textContent = titleText
          .split(/\s+/)
          .slice(0, 2)
          .map((w) => w[0]?.toUpperCase() ?? '')
          .join('');
      }
      panel.classList.add('visible');
      panel.removeAttribute('hidden');
      input.focus();
      msgs.scrollTop = msgs.scrollHeight;
    },
    close() {
      panel.classList.remove('visible');
      panel.setAttribute('hidden', '');
    },
    addMessage(m) {
      const el = document.createElement('div');
      el.className = `lk-msg ${m.sender}`;
      el.dataset.clientMsgId = (m as PendingMessage).client_msg_id ?? (m as ChatMessage).id;
      if (m.sender === 'team' && m.sender_label) {
        const strong = document.createElement('strong');
        strong.textContent = m.sender_label;
        el.append(strong, document.createElement('br'));
      }
      if (m.attachments?.length) {
        el.append(renderAttachments(m.attachments));
      }
      if (m.body) {
        const text = document.createElement('span');
        text.className = 'lk-msg-text';
        text.textContent = m.body;
        el.append(text);
      }
      if (m.sender === 'visitor') {
        const st = document.createElement('span');
        st.className = 'lk-state';
        st.textContent = stateGlyph((m as PendingMessage).state);
        el.append(st);
      }
      msgs.append(el);
      msgs.scrollTop = msgs.scrollHeight;
    },
    ackPending(clientMsgId, attachments) {
      const row = msgs.querySelector(`[data-client-msg-id="${clientMsgId}"]`);
      if (!row) return;
      const st = row.querySelector('.lk-state');
      if (st) st.textContent = stateGlyph('delivered');
      if (attachments?.length) {
        const old = row.querySelector('.lk-atts');
        const fresh = renderAttachments(attachments);
        if (old) old.replaceWith(fresh);
        else row.prepend(fresh);
      }
    },
    markPendingFailed(clientMsgId) {
      const el = msgs.querySelector(`[data-client-msg-id="${clientMsgId}"] .lk-state`);
      if (el) el.textContent = stateGlyph('failed');
    },
    setStatus(status) {
      $('.lk-status').textContent =
        status.source === 'away' ? 'Sedang tidak di tempat' : STATUS_TEMPLATE(status.expected_reply_minutes);
    },
    setTyping(typing) {
      typingEl.textContent = typing ? 'Sedang menulis…' : '';
    },
    showLeadForm() {
      lead.classList.add('visible');
    },
    hideLeadForm() {
      lead.classList.remove('visible');
    },
    notice(text) {
      noticeEl.textContent = text;
    },
    setContact(c) {
      const wa = $('.lk-wa') as HTMLAnchorElement;
      const tel = $('.lk-tel') as HTMLAnchorElement;
      const digits = (c?.whatsapp ?? '').replace(/\D/g, '');
      if (c?.whatsapp && c.whatsapp_enabled !== false && digits) {
        const prefill = c.whatsapp_prefill
          ? `?text=${encodeURIComponent(c.whatsapp_prefill)}`
          : '';
        wa.href = `https://wa.me/${digits}${prefill}`;
        wa.hidden = false;
      }
      if (c?.phone && c.tel_enabled !== false) {
        tel.href = `tel:${c.phone.replace(/\s+/g, '')}`;
        tel.hidden = false;
      }
    },
    setQuickAnswers(items) {
      qrsEl.innerHTML = '';
      if (!items.length) {
        qrsEl.classList.remove('visible');
        return;
      }
      for (const qa of items.slice(0, 6)) {
        const btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'lk-qr';
        btn.textContent = qa.q;
        btn.addEventListener('click', () => handlers.onQuickAnswer?.(qa));
        qrsEl.append(btn);
      }
      qrsEl.classList.add('visible');
    },
    setShopLocation(loc) {
      shopLoc = loc;
      if (
        loc &&
        typeof loc.lat === 'number' &&
        typeof loc.lng === 'number' &&
        Number.isFinite(loc.lat) &&
        Number.isFinite(loc.lng)
      ) {
        locShopBtn.removeAttribute('hidden');
      } else {
        locShopBtn.setAttribute('hidden', '');
      }
    },
    setRecording(active, durationSec = 0) {
      recBar.classList.toggle('visible', active);
      formEl.classList.toggle('hidden-rec', active);
      recTime.textContent = formatClock(durationSec);
    },
    closeTray() {
      setTrayOpen(false);
    },
    closeLocationPicker,
    showCallbackForm() {
      $('.lk-cb').classList.add('visible');
    },
    callbackDone() {
      $('.lk-cb-form').setAttribute('hidden', '');
      ($('.lk-cb-done') as HTMLElement).removeAttribute('hidden');
    },
    setCallEnabled(enabled) {
      const btn = $('.lk-call-btn') as HTMLButtonElement;
      if (enabled) btn.removeAttribute('hidden');
      else btn.setAttribute('hidden', '');
    },
    showPreprompt() {
      $('.lk-preprompt').classList.add('visible');
    },
    hidePreprompt() {
      $('.lk-preprompt').classList.remove('visible');
    },
    setCallState(state, detail) {
      const bar = $('.lk-call-bar');
      const statusEl = $('.lk-call-status');
      if (state === 'idle' || state === 'preprompt' || state === 'ended' || state === 'fallback') {
        bar.classList.remove('visible');
        return;
      }
      bar.classList.add('visible');
      if (state === 'calling') statusEl.textContent = 'Menyiapkan telepon…';
      else if (state === 'ringing') statusEl.textContent = 'Memanggil toko…';
      else if (state === 'connected') {
        statusEl.textContent = `Terhubung ${formatClock(detail?.durationSec ?? 0)}`;
      }
    },
    setMuted(muted) {
      $('.lk-call-mute').textContent = muted ? 'Suarakan' : 'Bisu';
    },
    attachRemoteAudio(stream) {
      const audio = $('.lk-remote-audio') as HTMLAudioElement;
      audio.srcObject = stream;
      void audio.play?.().catch(() => {});
    },
    clearRemoteAudio() {
      const audio = $('.lk-remote-audio') as HTMLAudioElement;
      audio.srcObject = null;
    },
  };
  return ui;
}

const FOCUSABLE =
  'a[href], button:not([disabled]), input:not([disabled]), textarea:not([disabled]), select:not([disabled])';

function trapTab(container: HTMLElement, e: KeyboardEvent): void {
  const items = Array.from(container.querySelectorAll<HTMLElement>(FOCUSABLE)).filter(
    (el) => !el.closest('[hidden]') && (el.offsetParent !== null || el === document.activeElement),
  );
  if (!items.length) return;
  const first = items[0];
  const last = items[items.length - 1];
  const active = document.activeElement;
  if (!container.contains(active)) {
    e.preventDefault();
    first.focus();
  } else if (e.shiftKey && active === first) {
    e.preventDefault();
    last.focus();
  } else if (!e.shiftKey && active === last) {
    e.preventDefault();
    first.focus();
  }
}

/**
 * Widget DOM: delayed bubble (never auto-opens, §8.5), chat panel, message
 * list, honest status line, typing indicator, timed lead-capture form.
 * Inline CSS keeps it a single-file island; ~44px tap targets (§16).
 */

import type { ChatMessage, ContactConfig, PendingMessage, StatusLine } from './types.ts';

export interface UIHandlers {
  onBubbleClick: () => void;
  onClose: () => void;
  onSend: (body: string) => void;
  onTypingInput: () => void;
  onLeadSubmit: (name: string, whatsapp: string) => void;
  onLeadDecline: () => void;
  onCallbackOpen: () => void;
  onCallbackSubmit: (name: string, phone: string, note: string) => void;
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
  ackPending(clientMsgId: string): void;
  markPendingFailed(clientMsgId: string): void;
  setStatus(status: StatusLine): void;
  setTyping(typing: boolean): void;
  showLeadForm(): void;
  hideLeadForm(): void;
  notice(text: string): void;
  setContact(c: ContactConfig | null): void;
  showCallbackForm(): void;
  callbackDone(): void;
}

const STATUS_TEMPLATE = (minutes: number) => `Biasanya membalas dalam ~${minutes} menit`;

export function createUI(handlers: UIHandlers): WidgetUI {
  const root = document.createElement('div');
  root.id = 'lk-widget';
  root.innerHTML = `
    <style>
      #lk-widget { position: fixed; bottom: 16px; right: 16px; z-index: 9999; font: 15px/1.45 'Instrument Sans', system-ui, -apple-system, sans-serif; color: #191C1B; }
      #lk-widget * { box-sizing: border-box; margin: 0; }
      #lk-widget :focus-visible { outline: 2px solid #0E5244; outline-offset: 2px; }
      .lk-bubble { width: 56px; height: 56px; border-radius: 50%; border: 0; background: #0E5244; color: #FFFFFF;
        font-size: 24px; cursor: pointer; box-shadow: 0 4px 14px rgba(25,28,27,.22); display: none; }
      .lk-bubble.visible { display: block; }
      .lk-panel { display: none; flex-direction: column; width: min(340px, calc(100vw - 32px)); height: min(480px, 70vh);
        background: #FFFFFF; border: 1px solid #BFC9C4; border-radius: 16px; box-shadow: 0 8px 28px rgba(25,28,27,.2); overflow: hidden; }
      .lk-panel.visible { display: flex; }
      .lk-head { background: #0E5244; color: #FFFFFF; padding: 10px 14px; }
      .lk-head strong { font-size: 1rem; }
      .lk-close { float: right; background: none; border: 0; color: #FFFFFF; font-size: 18px; cursor: pointer; min-width: 44px; min-height: 44px; }
      .lk-status { font-size: .8rem; opacity: .92; }
      .lk-msgs { flex: 1; overflow-y: auto; padding: 10px 14px; display: flex; flex-direction: column; gap: 6px; background: #ECEEEC; }
      .lk-msg { max-width: 85%; padding: 7px 10px; border-radius: 6px; background: #F2F4F1; color: #191C1B; overflow-wrap: break-word; }
      .lk-msg.visitor { align-self: flex-end; background: #CFE8DF; }
      .lk-msg.system { background: transparent; color: #404945; font-size: .85rem; align-self: center; }
      .lk-msg .lk-state { display: block; font-size: .7rem; color: #404945; text-align: right; }
      .lk-typing { font-size: .8rem; color: #404945; min-height: 1.1em; padding: 0 14px 4px; background: #ECEEEC; }
      .lk-form { display: flex; gap: 6px; padding: 8px; border-top: 1px solid #BFC9C4; background: #F2F4F1; }
      .lk-form input { flex: 1; min-height: 44px; padding: 0 10px; border: 1px solid #BFC9C4; border-radius: 4px; font: inherit; background: #FFFFFF; color: #191C1B; }
      .lk-form button { min-width: 44px; min-height: 44px; border: 0; border-radius: 4px; background: #0E5244; color: #FFFFFF; cursor: pointer; }
      .lk-lead { display: none; padding: 10px 14px; border-top: 1px solid #BFC9C4; background: #F2F4F1; font-size: .85rem; }
      .lk-lead.visible { display: block; }
      .lk-lead input { width: 100%; min-height: 40px; margin-top: 6px; padding: 0 8px; border: 1px solid #BFC9C4; border-radius: 4px; background: #FFFFFF; color: #191C1B; }
      .lk-lead .lk-row { display: flex; gap: 8px; margin-top: 8px; align-items: center; }
      .lk-lead button { min-height: 40px; padding: 0 14px; border: 0; border-radius: 4px; cursor: pointer; }
      .lk-lead .lk-ok { background: #0E5244; color: #FFFFFF; }
      .lk-lead .lk-no { background: none; color: #404945; }
      .lk-notice { font-size: .8rem; color: #BA1A1A; padding: 0 14px 6px; min-height: 1em; }
      .lk-contact { display: flex; gap: 6px; padding: 8px 10px 0; }
      .lk-contact a, .lk-contact button {
        flex: 1; min-height: 40px; display: flex; align-items: center; justify-content: center;
        border-radius: 4px; border: 1px solid #BFC9C4; background: #F2F4F1; color: #191C1B;
        font-size: .85rem; text-decoration: none; cursor: pointer; }
      .lk-contact [hidden] { display: none; }
      .lk-cb { display: none; padding: 10px 14px; border-top: 1px solid #BFC9C4; background: #F2F4F1; font-size: .85rem; }
      .lk-cb.visible { display: block; }
      .lk-cb input { width: 100%; min-height: 40px; margin-top: 6px; padding: 0 8px; border: 1px solid #BFC9C4; border-radius: 4px; background: #FFFFFF; color: #191C1B; }
      .lk-cb button { min-height: 40px; margin-top: 8px; padding: 0 14px; border: 0; border-radius: 4px; background: #0E5244; color: #FFFFFF; cursor: pointer; }
    </style>
    <button class="lk-bubble" aria-label="Buka chat">💬</button>
    <section class="lk-panel" role="dialog" aria-modal="true" aria-label="Chat" hidden>
      <header class="lk-head">
        <button class="lk-close" aria-label="Tutup chat">✕</button>
        <strong class="lk-title"></strong>
        <div class="lk-status"></div>
      </header>
      <div class="lk-contact">
        <a class="lk-wa" target="_blank" rel="noopener" hidden>WhatsApp</a>
        <a class="lk-tel" hidden>Telepon</a>
        <button type="button" class="lk-cb-open">Minta dihubungi</button>
      </div>
      <div class="lk-msgs" role="log" aria-live="polite" aria-relevant="additions"></div>
      <div class="lk-typing" role="status" aria-live="polite"></div>
      <div class="lk-notice" role="alert"></div>
      <form class="lk-form">
        <input class="lk-input" placeholder="Tulis pesan…" aria-label="Pesan" maxlength="2000" autocomplete="off" />
        <button type="submit" aria-label="Kirim pesan">➤</button>
      </form>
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
  const input = $('.lk-input') as HTMLInputElement;
  const lead = $('.lk-lead');

  bubble.addEventListener('click', handlers.onBubbleClick);
  $('.lk-close').addEventListener('click', handlers.onClose);
  panel.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') {
      e.preventDefault();
      handlers.onClose();
    } else if (e.key === 'Tab') {
      trapTab(panel, e);
    }
  });
  $('.lk-form').addEventListener('submit', (e) => {
    e.preventDefault();
    const body = input.value.trim();
    if (body) {
      input.value = '';
      handlers.onSend(body);
    }
  });
  input.addEventListener('input', handlers.onTypingInput);
  $('.lk-ok').addEventListener('click', () => {
    handlers.onLeadSubmit(
      ($('.lk-name') as HTMLInputElement).value.trim(),
      ($('.lk-wa') as HTMLInputElement).value.trim(),
    );
  });
  $('.lk-no').addEventListener('click', handlers.onLeadDecline);
  $('.lk-cb-open').addEventListener('click', handlers.onCallbackOpen);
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
    return '✓ terkirim'; // sending → server ack promotes to delivered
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
      const label = m.sender === 'system' ? '' : m.sender === 'team' && m.sender_label ? `<strong>${m.sender_label}</strong><br>` : '';
      const state =
        m.sender === 'visitor' ? `<span class="lk-state">${stateGlyph((m as PendingMessage).state)}</span>` : '';
      el.innerHTML = `${label}${escapeHtml(m.body)}${state}`;
      msgs.append(el);
      msgs.scrollTop = msgs.scrollHeight;
    },
    ackPending(clientMsgId) {
      const el = msgs.querySelector(`[data-client-msg-id="${clientMsgId}"] .lk-state`);
      if (el) el.textContent = stateGlyph('delivered');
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
    showCallbackForm() {
      $('.lk-cb').classList.add('visible');
    },
    callbackDone() {
      $('.lk-cb-form').setAttribute('hidden', '');
      ($('.lk-cb-done') as HTMLElement).removeAttribute('hidden');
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

function escapeHtml(s: string): string {
  return s.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
}

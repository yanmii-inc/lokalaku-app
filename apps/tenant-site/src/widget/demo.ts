/**
 * Deterministic in-memory transport for tenant-site demo mode (TASK-WEB-006).
 * Zero network requests: intercepts widget HTTP calls and provides a no-op
 * Phoenix-compatible WebSocket.
 */
import type { ChatAttachment, ChatMessage, WidgetConfig } from './types.ts';

function jsonRes(status: number, body?: unknown): Response {
  if (status === 204) return new Response(null, { status: 204 });
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

function demoReplyText(body: string, businessName: string): string {
  const lower = body.toLowerCase();
  if (lower.includes('jam') || lower.includes('buka')) {
    return `[Demo ${businessName}] Kami buka setiap hari 08.00–21.00 (Sabtu/Minggu mulai 09.00).`;
  }
  if (lower.includes('harga') || lower.includes('menu')) {
    return `[Demo ${businessName}] Menu contoh tersedia mulai Rp 15.000 (Kopi Susu Contoh Rp 18.000).`;
  }
  return `[Demo ${businessName}] Terima kasih! Pesan "${body}" diterima secara lokal (tanpa server).`;
}

export function createDemoTransport(cfg: WidgetConfig): {
  fetchFn: typeof fetch;
  socketCtor: typeof WebSocket;
} {
  let seq = 1;
  const baseTs = Date.now() - 60_000;
  const messages: ChatMessage[] = [
    {
      id: 'demo-welcome-1',
      body: `Halo! Ini mode demo lokal untuk ${cfg.business_name}. Semua interaksi berjalan offline.`,
      sender: 'system',
      sender_label: null,
      created_at: new Date(baseTs).toISOString(),
    },
  ];

  const fetchFn: typeof fetch = async (input, init) => {
    const url = typeof input === 'string' ? input : input instanceof Request ? input.url : String(input);
    const parsed = new URL(url, 'https://demo.invalid');
    const path = parsed.pathname;
    const rawBody = typeof init?.body === 'string' ? init.body : '{}';
    let data: Record<string, unknown> = {};
    try {
      data = JSON.parse(rawBody) as Record<string, unknown>;
    } catch {
      data = {};
    }

    if (path.endsWith('/public/config')) {
      return jsonRes(200, {
        contact: {
          phone: '+62 800-0000-0000',
          whatsapp: '6280000000000',
          whatsapp_prefill: `Halo ${cfg.business_name}, saya sedang melihat halaman demo.`,
          whatsapp_enabled: true,
          tel_enabled: true,
        },
        availability: { on_duty: true, away_message: null },
        flags: { live_calls: true, voice_calls: true },
      });
    }

    if (path.endsWith('/visitor-attachment')) {
      const kind = (parsed.searchParams.get('kind') ?? 'file') as ChatAttachment['kind'];
      const name = parsed.searchParams.get('filename') ?? 'lampiran';
      const durRaw = parsed.searchParams.get('duration_sec');
      const dur = durRaw ? Number(durRaw) : undefined;
      const blob = init?.body instanceof Blob ? init.body : null;
      const url = blob && typeof URL.createObjectURL === 'function' ? URL.createObjectURL(blob) : undefined;
      const att: ChatAttachment = {
        id: `demo-att-${++seq}`,
        kind,
        name,
        mime_type: blob?.type || 'application/octet-stream',
        size_bytes: blob?.size ?? 0,
        ...(typeof dur === 'number' && Number.isFinite(dur) ? { duration_sec: dur } : {}),
        ...(url ? { url } : {}),
      };
      return jsonRes(201, { attachment: att });
    }

    if (path.endsWith('/visitor-call')) {
      return jsonRes(200, { status: 'busy_fallback', reason: 'no_recipients', fallback: 'callback' });
    }

    if (path.endsWith('/visitor-history')) {
      const after = parsed.searchParams.get('after');
      const filtered = after ? messages.filter((m) => m.created_at > after) : [...messages];
      return jsonRes(200, {
        messages: filtered,
        status_line: cfg.status_line,
        lead_capture_pending: false,
      });
    }

    if (path.endsWith('/visitor-message')) {
      const msgBody = String(data.body ?? '');
      const attachments = Array.isArray(data.attachments) ? (data.attachments as ChatAttachment[]) : undefined;
      if (msgBody.trim() === '__demo_429__') {
        return jsonRes(429, { retry_after_seconds: 30 });
      }
      const now = new Date(Date.now() + seq * 10).toISOString();
      const msgId = `demo-msg-${++seq}`;
      const replyId = `demo-reply-${++seq}`;
      const replyTs = new Date(Date.now() + seq * 10).toISOString();
      messages.push({
        id: msgId,
        body: msgBody,
        sender: 'visitor',
        sender_label: null,
        ...(attachments?.length ? { attachments } : {}),
        created_at: now,
      });
      const replyInput =
        msgBody || (attachments?.length ? `[Lampiran: ${attachments[0].label ?? attachments[0].name ?? attachments[0].kind}]` : '');
      const autoreply: ChatMessage = {
        id: replyId,
        body: demoReplyText(replyInput, cfg.business_name),
        sender: 'team',
        sender_label: cfg.business_name,
        created_at: replyTs,
      };
      messages.push(autoreply);
      return jsonRes(202, { message_id: msgId, created_at: now, attachments, autoreply });
    }

    if (path.endsWith('/visitor-callback')) {
      const note = String(data.note ?? '');
      if (note.includes('__demo_429__')) return jsonRes(429, {});
      if (note.includes('__demo_error__')) return jsonRes(500, {});
      return jsonRes(204);
    }

    if (path.endsWith('/visitor-lead') || path.endsWith('/visitor-event')) {
      return jsonRes(204);
    }

    return jsonRes(404, { error: 'demo_unknown_endpoint' });
  };

  class DemoWebSocket {
    static readonly OPEN = 1;
    static readonly CLOSED = 3;
    readyState = 1;
    onopen: ((ev: Event) => void) | null = null;
    onmessage: ((ev: MessageEvent) => void) | null = null;
    onclose: ((ev: CloseEvent) => void) | null = null;
    onerror: ((ev: Event) => void) | null = null;

    constructor(_url: string) {
      queueMicrotask(() => {
        this.onopen?.(new Event('open'));
      });
    }

    send(raw: string): void {
      try {
        const frame = JSON.parse(raw) as { topic?: string; event?: string; ref?: string };
        if (frame.event === 'phx_join') {
          queueMicrotask(() => {
            this.onmessage?.(
              new MessageEvent('message', {
                data: JSON.stringify({
                  topic: frame.topic,
                  event: 'phx_reply',
                  ref: frame.ref,
                  payload: { status: 'ok', response: {} },
                }),
              }),
            );
          });
        }
      } catch {
        /* ignore */
      }
    }

    close(): void {
      this.readyState = 3;
    }
  }

  return {
    fetchFn,
    socketCtor: DemoWebSocket as unknown as typeof WebSocket,
  };
}

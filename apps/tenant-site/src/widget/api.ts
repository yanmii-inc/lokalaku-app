/**
 * HTTP write/read path (contract §5, §7.1): visitors never write tables
 * directly — everything goes through the rate-limited edge functions owned by
 * TASK-BACK-005. track() emits §12 metrics events fire-and-forget.
 *
 * ADR-006: with DB→realtime broadcast unavailable, this module is also the
 * M001 transport for team→visitor messages (3 s history poll, §7.4) and for
 * the synchronous ack / PoW-challenge payloads on the send path.
 */

import type {
  ChatAttachment,
  ChatMessage,
  ContactConfig,
  PublicConfigOverlay,
  StatusLine,
  TurnCredentials,
  WidgetConfig,
} from './types.ts';

export interface PowChallenge {
  challenge_id: string;
  difficulty_bits: number;
  expires_at: string;
}

export interface SendResult {
  queued: boolean;
  status: number;
  retryAfterSeconds?: number; // 429 → Retry-After
  /** message.ack fields (contract §3), answered synchronously (ADR-006). */
  messageId?: string | null;
  createdAt?: string | null;
  attachments?: ChatAttachment[];
  autoreply?: ChatMessage | null;
  /** Present on 403 pow_required / 429 — solve, then retry the send (§11). */
  challenge?: PowChallenge | null;
}

export interface HistoryResult {
  messages: ChatMessage[];
  status_line?: StatusLine;
  /** lead_capture.request equivalent (contract §3), polled (ADR-006). */
  lead_capture_pending?: boolean;
}

export class Api {
  constructor(
    private readonly cfg: WidgetConfig,
    private readonly fetchFn: typeof fetch,
    private readonly visitorId: string,
    private readonly sessionId: string,
  ) {}

  /** GET /functions/v1/visitor-history — restore, gap-fill, and the M001 poll (§7.1, §7.4). */
  async history(after?: string): Promise<HistoryResult> {
    const params = new URLSearchParams({ site_key: this.cfg.site_key, visitor_id: this.visitorId });
    if (after) params.set('after', after);
    const res = await this.fetchFn(`${this.cfg.api_base}/visitor-history?${params}`);
    if (!res.ok) return { messages: [] };
    const body = (await res.json()) as HistoryResult;
    return {
      messages: body.messages ?? [],
      status_line: body.status_line,
      lead_capture_pending: body.lead_capture_pending === true,
    };
  }

  /** POST /visitor-attachment — raw binary upload for chat media/voice/file. */
  async uploadAttachment(
    blob: Blob,
    opts: { kind: 'image' | 'video' | 'audio' | 'file'; filename: string; durationSec?: number },
  ): Promise<{ ok: boolean; status: number; attachment?: ChatAttachment }> {
    const params = new URLSearchParams({
      site_key: this.cfg.site_key,
      visitor_id: this.visitorId,
      kind: opts.kind,
      filename: opts.filename,
    });
    if (typeof opts.durationSec === 'number' && Number.isFinite(opts.durationSec)) {
      params.set('duration_sec', opts.durationSec.toFixed(1));
    }
    const res = await this.fetchFn(`${this.cfg.api_base}/visitor-attachment?${params}`, {
      method: 'POST',
      headers: { 'content-type': blob.type || 'application/octet-stream' },
      body: blob,
    });
    const parsed = ((await res.json().catch(() => null)) ?? {}) as {
      attachment?: ChatAttachment;
    };
    return { ok: res.ok && Boolean(parsed.attachment), status: res.status, attachment: parsed.attachment };
  }

  /** POST /functions/v1/visitor-message — 202 ack; team replies arrive via poll (§7.4). */
  async send(
    clientMsgId: string,
    body: string,
    extra?: {
      pow?: { challenge_id: string; nonce: string };
      honeypot?: string;
      attachments?: ChatAttachment[];
    },
  ): Promise<SendResult> {
    const res = await this.fetchFn(`${this.cfg.api_base}/visitor-message`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        site_key: this.cfg.site_key,
        visitor_id: this.visitorId,
        session_id: this.sessionId,
        client_msg_id: clientMsgId,
        body,
        honeypot: extra?.honeypot ?? '',
        ...(extra?.attachments?.length ? { attachments: extra.attachments } : {}),
        ...(extra?.pow ? { pow: extra.pow } : {}),
      }),
    });
    const parsed = ((await res.json().catch(() => null)) ?? {}) as {
      message_id?: string | null;
      created_at?: string | null;
      attachments?: ChatAttachment[];
      autoreply?: ChatMessage | null;
      challenge?: PowChallenge | null;
    };
    return {
      queued: res.status === 202,
      status: res.status,
      retryAfterSeconds: res.status === 429 ? Number(res.headers.get('retry-after')) || undefined : undefined,
      messageId: parsed.message_id ?? null,
      createdAt: parsed.created_at ?? null,
      attachments: parsed.attachments,
      autoreply: parsed.autoreply ?? null,
      challenge: parsed.challenge ?? null,
    };
  }

  /** POST /functions/v1/visitor-lead — optional name + WhatsApp (§8.5). */
  async lead(name: string, whatsapp: string): Promise<boolean> {
    const res = await this.fetchFn(`${this.cfg.api_base}/visitor-lead`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        site_key: this.cfg.site_key,
        visitor_id: this.visitorId,
        ...(name ? { name } : {}),
        ...(whatsapp ? { whatsapp }: {}),
      }),
    });
    return res.status === 204;
  }

  private configCache: { value: PublicConfigOverlay; fetchedAt: number } | null = null;

  /** GET /public/config — live overlay with short cache (30 s) for §8.6 & §5.8. */
  async publicConfig(maxAgeMs = 30_000): Promise<PublicConfigOverlay | null> {
    if (this.configCache && Date.now() - this.configCache.fetchedAt < maxAgeMs) {
      return this.configCache.value;
    }
    try {
      const res = await this.fetchFn(
        `${this.cfg.api_base}/public/config?site=${encodeURIComponent(this.cfg.site_key)}`,
      );
      if (res.status !== 200) return null;
      const parsed = (await res.json()) as {
        contact?: ContactConfig;
        availability?: { on_duty: boolean; away_message: string | null };
        flags?: { live_calls?: boolean; voice_calls?: boolean };
        calls?: PublicConfigOverlay['calls'];
      };
      const value: PublicConfigOverlay = {
        contact: parsed.contact ?? null,
        availability: parsed.availability ?? null,
        flags: parsed.flags ?? null,
        calls: parsed.calls ?? null,
      };
      this.configCache = { value, fetchedAt: Date.now() };
      return value;
    } catch {
      return null; // baked values stand when the overlay can't load
    }
  }

  /** GET /public/config — live overlay for §8.6 contact options (WEB-004). */
  async config(): Promise<ContactConfig | null> {
    const overlay = await this.publicConfig();
    return overlay?.contact ?? null;
  }

  /** POST /visitor-call — initiate a live voice call (TASK-WEB-005). */
  async requestCall(entrySource = 'tenant_site'): Promise<{
    ok: boolean;
    status: number;
    call_id?: string;
    call_status?: string;
    fallback?: string;
    reason?: string;
    ring_timeout_seconds?: number;
    ice_servers?: { turn_urls?: string[]; stun_urls?: string[] };
  }> {
    const res = await this.fetchFn(`${this.cfg.api_base}/visitor-call`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        site_key: this.cfg.site_key,
        visitor_id: this.visitorId,
        entry_source: entrySource,
      }),
    });
    const parsed = ((await res.json().catch(() => null)) ?? {}) as Record<string, unknown>;
    return {
      ok: res.ok,
      status: res.status,
      call_id: typeof parsed.call_id === 'string' ? parsed.call_id : undefined,
      call_status: typeof parsed.status === 'string' ? parsed.status : undefined,
      fallback: typeof parsed.fallback === 'string' ? parsed.fallback : undefined,
      reason: typeof parsed.reason === 'string' ? parsed.reason : undefined,
      ring_timeout_seconds:
        typeof parsed.ring_timeout_seconds === 'number' ? parsed.ring_timeout_seconds : undefined,
      ice_servers: parsed.ice_servers as { turn_urls?: string[]; stun_urls?: string[] } | undefined,
    };
  }

  /** POST /calls/{id}/cancel — cancel a ringing call. */
  async cancelCall(callId: string): Promise<boolean> {
    const res = await this.fetchFn(`${this.cfg.api_base}/calls/${encodeURIComponent(callId)}/cancel`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({ site_key: this.cfg.site_key, visitor_id: this.visitorId }),
    });
    return res.ok;
  }

  /** POST /calls/{id}/signal — HTTP fallback for SDP/ICE/end signaling. */
  async signalCall(
    callId: string,
    type: string,
    payload: Record<string, unknown>,
  ): Promise<boolean> {
    const res = await this.fetchFn(`${this.cfg.api_base}/calls/${encodeURIComponent(callId)}/signal`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        site_key: this.cfg.site_key,
        visitor_id: this.visitorId,
        type,
        payload,
      }),
    });
    return res.ok;
  }

  /** GET /turn-credentials — short-lived HMAC TURN/STUN credentials for call. */
  async turnCredentials(callId: string): Promise<TurnCredentials | null> {
    try {
      const params = new URLSearchParams({
        call: callId,
        visitor_id: this.visitorId,
        site_key: this.cfg.site_key,
      });
      const res = await this.fetchFn(`${this.cfg.api_base}/turn-credentials?${params}`);
      if (!res.ok) return null;
      return (await res.json()) as TurnCredentials;
    } catch {
      return null;
    }
  }

  /** POST /functions/v1/visitor-callback — §6.7 form (§8.6, WEB-004 AC1). */
  async callback(name: string, phone: string, note: string): Promise<number> {
    const res = await this.fetchFn(`${this.cfg.api_base}/visitor-callback`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        site_key: this.cfg.site_key,
        visitor_id: this.visitorId,
        name,
        phone,
        ...(note ? { note }: {}),
      }),
    });
    return res.status;
  }

  /** POST /functions/v1/visitor-event — §12 metrics; never blocks the UI. */
  track(type: string, props?: Record<string, unknown>): void {
    void this.fetchFn(`${this.cfg.api_base}/visitor-event`, {
      method: 'POST',
      keepalive: true,
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify({
        site_key: this.cfg.site_key,
        visitor_id: this.visitorId,
        session_id: this.sessionId,
        type,
        ...(props ? { props }: {}),
      }),
    }).catch(() => {});
  }
}

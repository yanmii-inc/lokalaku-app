/**
 * Widget types — mirrors the frozen contract in
 * docs/design/01-chat-realtime-contract.md (ADR-002: raw Phoenix protocol,
 * no supabase-js — the contract IS the validation, §10).
 */

export interface StatusLine {
  expected_reply_minutes: number;
  source: 'owner_default' | 'computed' | 'away';
}

/** Response of GET /public/config?site=... (TASK-BACK-005). */
export interface WidgetConfig {
  realtime_contract: string; // "1" — see contract §10
  site_key: string;
  business_id: string;
  business_name: string;
  api_base: string; // https://<ref>.supabase.co/functions/v1
  ws_url: string; // wss://<ref>.supabase.co/realtime/v1/websocket
  anon_key: string;
  availability: { on_duty: boolean; away_message: string | null };
  status_line: StatusLine;
  chat: {
    bubble_delay_ms: number; // §8.5: 3000–5000, configurable
    lead_capture_after_minutes: number; // §8.5: default 3
  };
  // §8.6 contact options (WEB-004): fetched live from /public/config at
  // init; optional because build-time configs predate it.
  contact?: ContactConfig;
  demo?: boolean; // opt-in local demo mode (TASK-WEB-006)
}

/** §8.6 WhatsApp/tel options — always-live via the /public/config overlay. */
export interface ContactConfig {
  phone: string | null;
  whatsapp: string | null;
  whatsapp_prefill: string | null;
  whatsapp_enabled: boolean;
  tel_enabled: boolean;
}

export type MessageSender = 'visitor' | 'team' | 'system';

/** message.new / autoreply.shown message shape (contract §3). */
export interface ChatMessage {
  id: string;
  body: string;
  sender: MessageSender;
  sender_label: string | null; // business name — never staff personal names (§6.6)
  created_at: string;
}

/** Optimistic (client-side) message before the server ack reconciles it. */
export interface PendingMessage extends ChatMessage {
  client_msg_id: string;
  state: 'sending' | 'delivered' | 'failed';
}

/** Domain event envelope carried inside a Phoenix broadcast (contract §2). */
export interface DomainEvent {
  event: string;
  payload: Record<string, unknown>;
  ts?: string;
}

export const REALTIME_CONTRACT_VERSION = '1';

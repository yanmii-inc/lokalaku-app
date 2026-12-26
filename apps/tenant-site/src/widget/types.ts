/**
 * Widget types — mirrors the owned Rust HTTP/WebSocket contract.
 */

export interface StatusLine {
  expected_reply_minutes: number;
  source: 'owner_default' | 'computed' | 'away';
}

export interface QuickAnswerItem {
  q: string;
  a: string;
}

export interface ShopLocationConfig {
  lat?: number;
  lng?: number;
  address?: string;
}

/** Response of GET /public/config?site=... (TASK-BACK-005). */
export interface WidgetConfig {
  realtime_contract: string; // "1" — see contract §10
  site_key: string;
  business_id: string;
  business_name: string;
  api_base: string; // owned Rust HTTP API, usually /api/v1
  ws_url: string; // owned Rust Phoenix-compatible WebSocket endpoint
  availability: { on_duty: boolean; away_message: string | null };
  status_line: StatusLine;
  chat: {
    bubble_delay_ms: number; // §8.5: 3000–5000, configurable
    lead_capture_after_minutes: number; // §8.5: default 3
  };
  // §8.6 contact options (WEB-004): fetched live from /public/config at
  // init; optional because build-time configs predate it.
  contact?: ContactConfig;
  flags?: { live_calls?: boolean; voice_calls?: boolean };
  calls?: PublicCallsConfig;
  quick_answers?: QuickAnswerItem[];
  location?: ShopLocationConfig;
  demo?: boolean; // opt-in local demo mode (TASK-WEB-006)
}

export interface PublicCallsConfig {
  ring_timeout_seconds?: number;
  connect_timeout_seconds?: number;
  turn_urls?: string[];
  stun_urls?: string[];
  turn_credential_ttl_seconds?: number;
}

export interface PublicConfigOverlay {
  contact: ContactConfig | null;
  availability: { on_duty: boolean; away_message: string | null } | null;
  flags: { live_calls?: boolean; voice_calls?: boolean } | null;
  calls: PublicCallsConfig | null;
}

export type CallState =
  | 'idle'
  | 'preprompt'
  | 'calling'
  | 'ringing'
  | 'connected'
  | 'ended'
  | 'fallback';

export interface TurnCredentials {
  call_id: string;
  username: string;
  credential: string;
  uris: string[];
  turn_uris?: string[];
  stun_uris?: string[];
  expires_at?: string;
  ttl_seconds?: number;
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

export type AttachmentKind = 'image' | 'video' | 'audio' | 'file' | 'location';

export interface ChatAttachment {
  id?: string;
  kind: AttachmentKind;
  name?: string;
  mime_type?: string;
  size_bytes?: number;
  duration_sec?: number;
  url?: string;
  lat?: number;
  lng?: number;
  label?: string;
  address?: string;
}

/** message.new / autoreply.shown message shape (contract §3). */
export interface ChatMessage {
  id: string;
  body: string;
  sender: MessageSender;
  sender_label: string | null; // business name — never staff personal names (§6.6)
  attachments?: ChatAttachment[];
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

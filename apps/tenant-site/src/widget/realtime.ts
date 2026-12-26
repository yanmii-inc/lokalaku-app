/**
 * Minimal owned realtime client — hand-rolled Phoenix protocol subset:
 * join, broadcast receive, presence, heartbeat, reconnect with
 * exponential backoff + jitter. No channels framework (contract §2, §8).
 */

import type { DomainEvent } from './types.ts';

export interface RealtimeOptions {
  wsUrl: string;
  topic: string;
  joinPayload: Record<string, unknown>;
  socketCtor: typeof WebSocket;
  onDomainEvent: (ev: DomainEvent) => void;
  /** Presence metas carry { visitor_id?, typing? }; bool = anyone else typing. */
  onTyping: (typing: boolean) => void;
  /** Fired after a successful join (also on every reconnect) — caller gap-fills history (§7.4). */
  onJoined: () => void;
  heartbeatIntervalMs?: number;
}

const BACKOFF_LADDER_MS = [1000, 2000, 5000, 10000]; // cap 30 s, ±20% jitter (§7.4)
const BACKOFF_CAP_MS = 30000;
const WS_OPEN = 1; // WebSocket.OPEN without depending on the global constructor

interface PhoenixMessage {
  topic?: string;
  event: string;
  payload: any;
  ref?: string;
}

export class RealtimeClient {
  private ws: WebSocket | null = null;
  private ref = 0;
  private joinRef: string | null = null;
  private heartbeatRef: string | null = null;
  private attempts = 0;
  private heartbeatTimer: ReturnType<typeof setInterval> | null = null;
  private reconnectTimer: ReturnType<typeof setTimeout> | null = null;
  private awaitingHeartbeatAck = false;
  private closedByCaller = false;

  constructor(private readonly opts: RealtimeOptions) {}

  connect(): void {
    this.closedByCaller = false;
    const url = `${this.opts.wsUrl}?vsn=1.0.0`;
    const ws = new this.opts.socketCtor(url);
    this.ws = ws;

    ws.onopen = () => {
      this.joinRef = String(++this.ref);
      ws.send(
        JSON.stringify({
          topic: this.opts.topic,
          event: 'phx_join',
          ref: this.joinRef,
          payload: {
            ...this.opts.joinPayload,
            config: {
              broadcast: { self: false },
              presence: { key: String(this.opts.joinPayload.visitor_id ?? '') },
            },
          },
        }),
      );
    };
    ws.onmessage = (e) => this.handleMessage(String(e.data));
    ws.onclose = () => this.handleDrop();
    ws.onerror = () => ws.close();
  }

  close(): void {
    this.closedByCaller = true;
    this.stopTimers();
    this.ws?.close();
    this.ws = null;
  }

  /** presence track — the typing indicator is presence, never an event (§4). */
  trackTyping(typing: boolean): void {
    if (this.ws?.readyState !== WS_OPEN) return;
    this.ws.send(
      JSON.stringify({
        topic: this.opts.topic,
        event: 'presence',
        ref: String(++this.ref),
        payload: { type: 'track', payload: { typing } },
      }),
    );
  }

  /** Send a call.* signaling frame over the joined Phoenix topic. */
  sendCall(event: string, payload: Record<string, unknown>): boolean {
    if (this.ws?.readyState !== WS_OPEN) return false;
    this.ws.send(
      JSON.stringify({
        topic: this.opts.topic,
        event,
        ref: String(++this.ref),
        payload: { ...this.opts.joinPayload, ...payload },
      }),
    );
    return true;
  }

  private handleMessage(raw: string): void {
    let msg: PhoenixMessage;
    try {
      msg = JSON.parse(raw);
    } catch {
      return; // non-JSON frame — ignore
    }

    if (msg.event === 'phx_reply') {
      if (msg.payload?.status === 'ok') {
        this.attempts = 0;
        if (msg.ref !== null && msg.ref === this.joinRef) {
          this.startHeartbeat();
          this.opts.onJoined(); // join ack — resync point (§7.4)
        }
      }
      if (msg.ref !== null && msg.ref === this.heartbeatRef) this.awaitingHeartbeatAck = false;
      return;
    }

    if (msg.event === 'broadcast') {
      // The owned backend nests domain events: {event:"broadcast", payload:{event, payload}}.
      const inner = msg.payload as { event?: string; payload?: Record<string, unknown> };
      if (inner && typeof inner.event === 'string') {
        this.opts.onDomainEvent({
          event: inner.event,
          payload: (inner.payload ?? {}) as Record<string, unknown>,
        });
      }
      return;
    }

    if (msg.event === 'presence_state' || msg.event === 'presence_diff') {
      this.mergePresence(msg.payload);
      this.opts.onTyping(this.computeTyping());
    }
  }

  /** Merged presence map — a diff only carries the changed keys. */
  private presence: Record<string, { metas?: Array<Record<string, unknown>> }> = {};

  private mergePresence(payload: unknown): void {
    if (!payload || typeof payload !== 'object') return;
    for (const [key, entry] of Object.entries(
      payload as Record<string, { metas?: Array<Record<string, unknown>> }>,
    )) {
      if (entry && Array.isArray(entry.metas) && entry.metas.length > 0) this.presence[key] = entry;
      else delete this.presence[key];
    }
  }

  /** Someone else typing (never our own visitor_id, §4). */
  private computeTyping(): boolean {
    const me = String(this.opts.joinPayload.visitor_id ?? '');
    return Object.values(this.presence).some(
      (entry) =>
        entry && Array.isArray(entry.metas) &&
        entry.metas.some((meta) => meta.typing === true && String(meta.visitor_id ?? '') !== me),
    );
  }

  private startHeartbeat(): void {
    this.stopTimers(); // clears any pending reconnect too
    const interval = this.opts.heartbeatIntervalMs ?? 30000;
    this.heartbeatTimer = setInterval(() => {
      if (this.awaitingHeartbeatAck) {
        this.ws?.close(); // server silent a full interval — treat as dead (§2)
        return;
      }
      this.awaitingHeartbeatAck = true;
      if (this.ws?.readyState === WS_OPEN) {
        this.heartbeatRef = String(++this.ref);
        this.ws.send(
          JSON.stringify({ topic: 'phoenix', event: 'heartbeat', ref: this.heartbeatRef, payload: {} }),
        );
      }
    }, interval);
  }

  private handleDrop(): void {
    this.stopTimers();
    if (this.closedByCaller) return;
    const base = BACKOFF_LADDER_MS[Math.min(this.attempts, BACKOFF_LADDER_MS.length - 1)];
    this.attempts++;
    const delay = Math.min(BACKOFF_CAP_MS, base) * (0.8 + Math.random() * 0.4); // §7.4
    this.reconnectTimer = setTimeout(() => this.connect(), delay);
  }

  private stopTimers(): void {
    if (this.heartbeatTimer) clearInterval(this.heartbeatTimer);
    if (this.reconnectTimer) clearTimeout(this.reconnectTimer);
    this.heartbeatTimer = null;
    this.reconnectTimer = null;
    this.awaitingHeartbeatAck = false;
  }
}

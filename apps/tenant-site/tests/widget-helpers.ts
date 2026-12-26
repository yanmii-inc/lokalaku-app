/**
 * Mock transport for widget tests: a scriptable WebSocket (Phoenix frames)
 * plus a fetch stub routing the contract §5 endpoints. Tests drive the real
 * widget code paths — only the network is fake.
 */

type Frame = { topic?: string; event: string; payload?: any; ref?: string };

export class MockWebSocket {
  static instances: MockWebSocket[] = [];
  static OPEN = 1;
  static CONNECTING = 0;
  static CLOSED = 3;

  url: string;
  readyState = 0;
  onopen: (() => void) | null = null;
  onmessage: ((e: { data: string }) => void) | null = null;
  onclose: (() => void) | null = null;
  onerror: (() => void) | null = null;
  sent: Frame[] = [];

  constructor(url: string) {
    this.url = url;
    MockWebSocket.instances.push(this);
  }

  send(data: string): void {
    this.sent.push(JSON.parse(data));
  }
  close(): void {
    if (this.readyState === 3) return;
    this.readyState = 3;
    this.onclose?.();
  }

  // ===== test-side controls =====
  serverOpen(): void {
    this.readyState = 1;
    this.onopen?.();
  }
  serverSend(frame: Frame): void {
    this.onmessage?.({ data: JSON.stringify(frame) });
  }
  /** Ack the join this socket produced (join ref = first frame's ref). */
  serverAcceptJoin(): void {
    const join = this.sent.find((f) => f.event === 'phx_join');
    this.serverSend({ event: 'phx_reply', ref: join?.ref, payload: { status: 'ok', response: { status: 'ok' } } });
  }
  broadcast(event: string, payload: unknown): void {
    this.serverSend({ event: 'broadcast', payload: { event, payload } });
  }
}

export interface FetchRoute {
  method: string;
  match: (url: string) => boolean;
  respond: (url: string, init?: RequestInit) => { status: number; body?: unknown; headers?: Record<string, string> };
}

export class FetchMock {
  calls: Array<{ url: string; init?: RequestInit; body?: any }> = [];
  constructor(public routes: FetchRoute[]) {}

  fn = ((url: string, init?: RequestInit): Promise<unknown> => {
    const body = typeof init?.body === 'string' ? JSON.parse(init.body) : init?.body;
    this.calls.push({ url, init, body });
    const route = this.routes.find((r) => r.method === (init?.method ?? 'GET') && r.match(url));
    if (!route) return Promise.resolve({ ok: false, status: 404, headers: { get: () => null }, json: async () => ({}) });
    const res = route.respond(url, init);
    return Promise.resolve({
      ok: res.status >= 200 && res.status < 300,
      status: res.status,
      headers: { get: (h: string) => (res.headers?.[h] !== undefined ? String(res.headers[h]) : null) },
      json: async () => res.body,
    });
  }) as unknown as typeof fetch;

  callsTo(path: string): Array<{ url: string; body?: any }> {
    return this.calls.filter((c) => c.url.includes(path));
  }
  events(): string[] {
    return this.callsTo('visitor-event').map((c) => c.body.type);
  }
}

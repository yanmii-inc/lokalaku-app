// @vitest-environment happy-dom
// Widget island behavior tests (TASK-WEB-002, PRD §8.5, contract design/01).
// The real widget code runs against the mock transport: only the network is
// fake, so the ACs are exercised through the actual UI + state machine.
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { initWidget } from '../src/widget/widget.ts';
import { FetchMock, MockWebSocket } from './widget-helpers.ts';
import type { WidgetConfig } from '../src/widget/types.ts';

function makeCfg(overrides: Partial<WidgetConfig> = {}): WidgetConfig {
  return {
    realtime_contract: '1',
    site_key: 'warung-budi',
    business_id: 'a0000000-0000-0000-0000-00000000000a',
    business_name: 'Warung Budi',
    api_base: 'https://ref.supabase.co/functions/v1',
    ws_url: 'wss://ref.supabase.co/realtime/v1/websocket',
    anon_key: 'anon-key',
    availability: { on_duty: true, away_message: null },
    status_line: { expected_reply_minutes: 10, source: 'owner_default' },
    chat: { bubble_delay_ms: 4000, lead_capture_after_minutes: 3 },
    ...overrides,
  };
}

const HISTORY = [
  {
    id: 'm1',
    body: 'Buka jam berapa?',
    sender: 'visitor',
    sender_label: null,
    created_at: '2026-09-27T09:00:00Z',
  },
  {
    id: 'm2',
    body: 'Sampai 17.00 kak',
    sender: 'team',
    sender_label: 'Warung Budi',
    created_at: '2026-09-27T09:05:00Z',
  },
];

let fetchMock: FetchMock;
let socket: typeof MockWebSocket;

function boot(cfg: Partial<WidgetConfig> = {}) {
  return initWidget({
    cfg: makeCfg(cfg),
    fetchFn: fetchMock.fn,
    socketCtor: socket as unknown as typeof WebSocket,
  });
}

beforeEach(() => {
  // Fake only timer APIs: the PoW solver's WebCrypto promises are real
  // microtasks and must resolve during advanceTimersByTimeAsync.
  vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval', 'Date'] });
  localStorage.clear();
  document.cookie = 'lk_visitor=; Max-Age=0';
  document.body.innerHTML = '';
  MockWebSocket.instances = [];
  socket = MockWebSocket;
  fetchMock = new FetchMock([
    {
      method: 'GET',
      match: (u) => u.includes('visitor-history'),
      respond: () => ({ status: 200, body: { messages: [] } }),
    },
    { method: 'POST', match: (u) => u.includes('visitor-message'), respond: () => ({ status: 202, body: { queued: true } }) },
    { method: 'POST', match: (u) => u.includes('visitor-lead'), respond: () => ({ status: 204 }) },
    { method: 'POST', match: (u) => u.includes('visitor-event'), respond: () => ({ status: 200 }) },
  ]);
});

afterEach(() => {
  vi.useRealTimers();
});

async function flush(ms = 0): Promise<void> {
  await vi.advanceTimersByTimeAsync(ms);
}

async function sendViaUi(w: ReturnType<typeof boot>, body: string): Promise<void> {
  const input = document.querySelector('.lk-input') as HTMLInputElement;
  input.value = body;
  (input.closest('form') as HTMLFormElement).dispatchEvent(new Event('submit', { cancelable: true }));
  await flush();
}

function lastWs(): MockWebSocket {
  return MockWebSocket.instances[MockWebSocket.instances.length - 1];
}

describe('AC1: delayed bubble, never auto-opens', () => {
  it('bubble hidden initially, appears after the configured delay, panel stays closed', async () => {
    boot({ chat: { bubble_delay_ms: 4000, lead_capture_after_minutes: 3 } });
    const bubble = document.querySelector('.lk-bubble')!;
    expect(bubble.classList.contains('visible')).toBe(false);
    await flush(3999);
    expect(bubble.classList.contains('visible')).toBe(false);
    await flush(1);
    expect(bubble.classList.contains('visible')).toBe(true);
    expect(document.querySelector('.lk-panel')!.classList.contains('visible')).toBe(false);
  });

  it('visitor click opens the panel — never the site itself', async () => {
    boot();
    await flush(5000);
    (document.querySelector('.lk-bubble') as HTMLElement).click();
    expect(document.querySelector('.lk-panel')!.classList.contains('visible')).toBe(true);
  });
});

describe('AC2: anonymous identity + session restore', () => {
  it('persists a visitor UUID in localStorage and mirrors it to a cookie', async () => {
    boot();
    await flush();
    const id = localStorage.getItem('lk.visitor');
    expect(id).toMatch(/[0-9a-f-]{36}/);
    expect(document.cookie).toContain(`lk_visitor=${id}`);
    // Returning visitor keeps the same id.
    const w2 = boot();
    expect(w2.api).toBeDefined();
    expect(localStorage.getItem('lk.visitor')).toBe(id);
  });

  it('restores history on return and anchors the gap-fill to the newest message', async () => {
    localStorage.setItem('lk.visitor', '11111111-1111-1111-1111-111111111111');
    localStorage.setItem('lk.session.warung-budi', 'sess-1');
    fetchMock.routes[0].respond = () => ({ status: 200, body: { messages: HISTORY } });
    boot();
    await flush();
    const msgs = document.querySelectorAll('.lk-msg');
    expect(msgs.length).toBe(2);
    expect(msgs[1].textContent).toContain('Sampai 17.00 kak');
    // Reconnect gap-fill continues from the anchor (contract §7.4).
    lastWs().close(); // network drop
    await flush(1200); // ladder[0]=1s ±20% jitter
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await flush();
    const historyCalls = fetchMock.callsTo('visitor-history');
    expect(historyCalls.some((c) => c.url.includes('after=2026-09-27T09%3A05%3A00Z'))).toBe(true);
  });
});

describe('AC3: send → optimistic → ack → auto-reply', () => {
  it('optimistically renders, posts to the edge function, reconciles on ack', async () => {
    const w = boot();
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, 'Buka jam berapa?');

    const sent = fetchMock.callsTo('visitor-message');
    expect(sent.length).toBe(1);
    expect(sent[0].body).toMatchObject({
      site_key: 'warung-budi',
      visitor_id: localStorage.getItem('lk.visitor'),
      body: 'Buka jam berapa?',
      honeypot: '',
    });
    expect(sent[0].body.client_msg_id).toBeTruthy();
    // Optimistic message with sending state, then delivered on message.ack.
    const mine = document.querySelectorAll('.lk-msg.visitor');
    expect(mine.length).toBe(1);
    expect(mine[0].querySelector('.lk-state')!.textContent).toContain('terkirim');
    const clientMsgId = JSON.parse(JSON.stringify(sent[0].body.client_msg_id));
    lastWs().broadcast('message.ack', { client_msg_id: clientMsgId, message_id: 'srv-1' });
    await flush();
    expect(mine[0].querySelector('.lk-state')!.textContent).toContain('✓✓');

    // Server-side auto-reply renders as a system message.
    lastWs().broadcast('autoreply.shown', {
      message: {
        id: 'srv-2',
        body: 'Terima kasih, kami balas segera. Biasanya dalam 10 menit.',
        sender: 'system',
        sender_label: null,
        created_at: '2026-09-27T09:10:00Z',
      },
    });
    await flush();
    expect(document.querySelectorAll('.lk-msg.system').length).toBe(1);
    expect(fetchMock.events()).toContain('autoreply_shown');
    expect(fetchMock.events()).toContain('message_sent_visitor');
  });

  it('never renders an echoed own message (own sends are optimistic-only)', async () => {
    const w = boot();
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, 'halo');
    lastWs().broadcast('message.new', {
      conversation_id: 'c1',
      message: { id: 'srv-3', body: 'halo', sender: 'visitor', sender_label: null, created_at: '2026-09-27T09:11:00Z' },
    });
    await flush();
    expect(document.querySelectorAll('.lk-msg.visitor').length).toBe(1);
  });
});

describe('AC4: honest status line', () => {
  it('shows the owner-default reply time and updates from message.new', async () => {
    const w = boot();
    await flush();
    expect(document.querySelector('.lk-status')!.textContent).toBe('Biasanya membalas dalam ~10 menit');
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    lastWs().broadcast('message.new', {
      conversation_id: 'c1',
      status_line: { expected_reply_minutes: 4, source: 'computed' },
      message: { id: 'srv-4', body: 'ya kak', sender: 'team', sender_label: 'Warung Budi', created_at: '2026-09-27T09:12:00Z' },
    });
    await flush();
    expect(document.querySelector('.lk-status')!.textContent).toBe('Biasanya membalas dalam ~4 menit');
  });
});

describe('AC5: lead capture — timed, optional, decline-able', () => {
  it('shows the form after N unanswered minutes, submits via visitor-lead', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, ' halo'); // starts the unanswered timer
    expect(document.querySelector('.lk-lead')!.classList.contains('visible')).toBe(false);
    await flush(3 * 60_000);
    expect(document.querySelector('.lk-lead')!.classList.contains('visible')).toBe(true);
    expect(fetchMock.events()).toContain('lead_capture_shown');

    (document.querySelector('.lk-name') as HTMLInputElement).value = 'Budi';
    (document.querySelector('.lk-wa') as HTMLInputElement).value = '628123456789';
    (document.querySelector('.lk-ok') as HTMLElement).click();
    await flush();
    const leads = fetchMock.callsTo('visitor-lead');
    expect(leads.length).toBe(1);
    expect(leads[0].body).toMatchObject({ name: 'Budi', whatsapp: '628123456789' });
    expect(fetchMock.events()).toContain('lead_captured');
  });

  it('declining keeps the chat working and never re-shows', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 1 } });
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, 'halo');
    await flush(60_000);
    (document.querySelector('.lk-no') as HTMLElement).click();
    expect(document.querySelector('.lk-lead')!.classList.contains('visible')).toBe(false);
    await sendViaUi(w, 'masih di sini');
    await flush(10 * 60_000);
    expect(document.querySelector('.lk-lead')!.classList.contains('visible')).toBe(false);
    expect(fetchMock.callsTo('visitor-message').length).toBe(2);
    // Server event after decline also stays silent.
    lastWs().broadcast('lead_capture.request', { conversation_id: 'c1', after_minutes: 1 });
    await flush();
    expect(document.querySelector('.lk-lead')!.classList.contains('visible')).toBe(false);
  });

  it('a team reply cancels the pending lead timer', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 1 } });
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, 'halo');
    lastWs().broadcast('message.new', {
      conversation_id: 'c1',
      message: { id: 'srv-5', body: 'hadir kak', sender: 'team', sender_label: 'Warung Budi', created_at: '2026-09-27T09:13:00Z' },
    });
    await flush(5 * 60_000);
    expect(document.querySelector('.lk-lead')!.classList.contains('visible')).toBe(false);
    expect(fetchMock.events()).not.toContain('lead_capture_shown');
  });
});

describe('AC6: reconnect, typing, PoW, rate limit', () => {
  it('reconnects with backoff and re-joins after a socket drop', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush();
    expect(MockWebSocket.instances.length).toBe(1);
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    lastWs().close(); // network drop
    await flush(1200); // ladder[0]=1s ±20% jitter
    expect(MockWebSocket.instances.length).toBe(2);
    lastWs().serverOpen(); // join frame goes out on open
    expect(lastWs().sent.some((f) => f.event === 'phx_join')).toBe(true);
    expect(fetchMock.events()).not.toContain('chat_opened'); // reconnect ≠ reopen
  });

  it('sends presence typing tracks and shows team typing indicator', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    const input = document.querySelector('.lk-input') as HTMLInputElement;
    input.value = 'h';
    input.dispatchEvent(new Event('input'));
    await flush();
    expect(lastWs().sent.some((f) => f.event === 'presence' && f.payload?.payload?.typing === true)).toBe(true);
    // Team presence diff → "Sedang menulis…" (someone else, not us).
    lastWs().serverSend({
      event: 'presence_state',
      payload: { 'team:1': { metas: [{ visitor_id: 'staff-9', typing: true }] } },
    });
    await flush();
    expect(document.querySelector('.lk-typing')!.textContent).toBe('Sedang menulis…');
    // Our own presence must NOT trigger the indicator.
    lastWs().serverSend({
      event: 'presence_diff',
      payload: { [String(localStorage.getItem('lk.visitor'))]: { metas: [{ visitor_id: localStorage.getItem('lk.visitor'), typing: true }] } },
    });
    await flush();
    expect(document.querySelector('.lk-typing')!.textContent).toBe('Sedang menulis…'); // staff still typing
  });

  it('solves a PoW challenge and retries the send with the solution', async () => {
    let messageCalls = 0;
    fetchMock.routes[1].respond = () => {
      messageCalls++;
      return messageCalls === 1 ? { status: 403 } : { status: 202, body: { queued: true } };
    };
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, 'spam-ish');
    expect(messageCalls).toBe(1);
    lastWs().broadcast('pow.challenge', { challenge_id: 'ch-1', difficulty_bits: 8 });
    // The solver awaits native WebCrypto digests (~256 for 8 bits); fake timers
    // never pump real macrotasks, so switch to real time and poll until the
    // retry lands.
    vi.useRealTimers();
    for (let i = 0; i < 200 && fetchMock.callsTo('visitor-message').length < 2; i++) {
      await new Promise((r) => setTimeout(r, 5));
    }
    const calls = fetchMock.callsTo('visitor-message');
    expect(calls.length).toBe(2);
    expect(calls[1].body.pow).toMatchObject({ challenge_id: 'ch-1' });
    expect(calls[1].body.pow.nonce).toBeTruthy();
  });

  it('surfaces the rate limit with Retry-After instead of losing the message', async () => {
    fetchMock.routes[1].respond = () => ({ status: 429, headers: { 'retry-after': '30' } });
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, 'flood');
    expect(document.querySelector('.lk-notice')!.textContent).toContain('30');
  });
});

describe('AC7: contract guard + §12 events', () => {
  it('refuses to run on a contract version mismatch', () => {
    expect(() => boot({ realtime_contract: '2' })).toThrow(/realtime contract/);
  });

  it('emits the §12 widget event set through the event endpoint', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 1 } });
    await flush(100); // bubble shows
    (document.querySelector('.lk-bubble') as HTMLElement).click(); // open
    await sendViaUi(w, 'halo');
    await flush(60_000); // lead capture fires
    const events = fetchMock.events();
    for (const expected of ['page_view', 'chat_bubble_shown', 'chat_opened', 'message_sent_visitor', 'lead_capture_shown']) {
      expect(events).toContain(expected);
    }
  });
});

describe('ADR-006 transport (TASK-BACK-007): history poll + synchronous acks', () => {
  it('polls while the panel is open and renders the team reply', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush(100);
    (document.querySelector('.lk-bubble') as HTMLElement).click();
    await flush();
    // First send seeds the poll anchor via the ack's server timestamp.
    fetchMock.routes[1].respond = () => ({
      status: 202,
      body: { queued: true, message_id: 'm9', created_at: '2026-09-28T09:10:00Z' },
    });
    await sendViaUi(w, 'halo');
    // Then the poll returns a team reply anchored strictly after the send.
    fetchMock.routes[0].respond = () => ({
      status: 200,
      body: {
        messages: [{
          id: 'm10',
          body: 'Sampai 17.00 kak',
          sender: 'team',
          sender_label: 'Warung Budi',
          created_at: '2026-09-28T09:11:00Z',
        }],
      },
    });
    await flush(3001); // poll tick
    const msgs = document.querySelectorAll('.lk-msg');
    expect(msgs.length).toBe(2); // optimistic visitor msg + team reply
    expect(msgs[1].textContent).toContain('Sampai 17.00 kak');
    expect(fetchMock.callsTo('visitor-history').some((c) => c.url.includes('after='))).toBe(true);
  });

  it('does not double-render an acked own message when the poll returns it', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush(100);
    (document.querySelector('.lk-bubble') as HTMLElement).click();
    await flush();
    fetchMock.routes[1].respond = () => ({
      status: 202,
      body: { queued: true, message_id: 'm9', created_at: '2026-09-28T09:10:00Z' },
    });
    await sendViaUi(w, 'halo');
    fetchMock.routes[0].respond = () => ({
      status: 200,
      body: {
        messages: [{
          id: 'm9', // the ack already registered this id — must be deduped
          body: 'halo',
          sender: 'visitor',
          sender_label: null,
          created_at: '2026-09-28T09:10:00Z',
        }],
      },
    });
    await flush(3001);
    expect(document.querySelectorAll('.lk-msg.visitor').length).toBe(1);
  });

  it('triggers lead capture from the polled lead_capture_pending flag', async () => {
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush(100);
    (document.querySelector('.lk-bubble') as HTMLElement).click();
    await flush();
    // Seed the anchor with an ack so the poll starts; the sweep (migration 30)
    // has flipped the flag server-side.
    fetchMock.routes[1].respond = () => ({
      status: 202,
      body: { queued: true, message_id: 'm9', created_at: '2026-09-28T09:10:00Z' },
    });
    await sendViaUi(w, 'kak masih buka?');
    fetchMock.routes[0].respond = () => ({
      status: 200,
      body: { messages: [], lead_capture_pending: true },
    });
    await flush(3001);
    expect(document.querySelector('.lk-lead')!.classList.contains('visible')).toBe(true);
    expect(fetchMock.events()).toContain('lead_capture_shown');
  });

  it('solves a PoW challenge delivered in the 403 body and retries', async () => {
    let messageCalls = 0;
    fetchMock.routes[1].respond = () => {
      messageCalls++;
      return messageCalls === 1
        ? {
            status: 403,
            body: {
              error: 'pow_required',
              challenge: { challenge_id: 'ch-9', difficulty_bits: 8, expires_at: '2026-09-28T09:20:00Z' },
            },
          }
        : { status: 202, body: { queued: true } };
    };
    const w = boot({ chat: { bubble_delay_ms: 100, lead_capture_after_minutes: 3 } });
    await flush();
    lastWs().serverOpen();
    lastWs().serverAcceptJoin();
    await sendViaUi(w, 'spam-ish');
    expect(messageCalls).toBe(1);
    // The solver awaits native WebCrypto digests; fake timers never pump real
    // macrotasks, so switch to real time and poll until the retry lands.
    vi.useRealTimers();
    for (let i = 0; i < 200 && fetchMock.callsTo('visitor-message').length < 2; i++) {
      await new Promise((r) => setTimeout(r, 5));
    }
    const calls = fetchMock.callsTo('visitor-message');
    expect(calls.length).toBe(2);
    expect(calls[1].body.pow).toMatchObject({ challenge_id: 'ch-9' });
    expect(calls[1].body.pow.nonce).toBeTruthy();
  });
});

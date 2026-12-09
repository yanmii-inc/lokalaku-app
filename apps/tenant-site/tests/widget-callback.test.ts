// @vitest-environment happy-dom
// WEB-004: §8.6 contact row + Request-callback form + §6.8 intent nudges.
// Same discipline as widget.test.ts — real widget code, fake network.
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

const CONTACT = {
  phone: '+62-21-555-0123',
  whatsapp: '62812-3456-7890',
  whatsapp_prefill: 'Halo, saya mau tanya',
  whatsapp_enabled: true,
  tel_enabled: true,
};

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
  vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval', 'Date'] });
  localStorage.clear();
  document.cookie = 'lk_visitor=; Max-Age=0';
  document.body.innerHTML = '';
  MockWebSocket.instances = [];
  socket = MockWebSocket;
  fetchMock = new FetchMock([
    {
      method: 'GET',
      match: (u) => u.includes('public/config'),
      respond: () => ({ status: 200, body: { contact: CONTACT } }),
    },
    {
      method: 'GET',
      match: (u) => u.includes('visitor-history'),
      respond: () => ({ status: 200, body: { messages: [] } }),
    },
    { method: 'POST', match: (u) => u.includes('visitor-event'), respond: () => ({ status: 200 }) },
  ]);
});

afterEach(() => {
  vi.useRealTimers();
});

async function flush(ms = 0): Promise<void> {
  await vi.advanceTimersByTimeAsync(ms);
}

describe('§8.6 contact row (WEB-004 AC2)', () => {
  it('renders wa.me (digits + encoded prefill) and tel: links when enabled', async () => {
    boot();
    await flush();
    const wa = document.querySelector('.lk-wa') as HTMLAnchorElement;
    const tel = document.querySelector('.lk-tel') as HTMLAnchorElement;
    expect(wa.hidden).toBe(false);
    expect(tel.hidden).toBe(false);
    expect(wa.getAttribute('href')).toBe(
      'https://wa.me/6281234567890?text=' + encodeURIComponent('Halo, saya mau tanya'),
    );
    expect(tel.getAttribute('href')).toBe('tel:+62-21-555-0123');
  });
  it('hides a disabled WhatsApp button but shows tel', async () => {
    fetchMock.routes[0].respond = () => ({
      status: 200,
      body: { contact: { ...CONTACT, whatsapp_enabled: false } },
    });
    boot();
    await flush();
    expect((document.querySelector('.lk-wa') as HTMLAnchorElement).hidden).toBe(true);
    expect((document.querySelector('.lk-tel') as HTMLAnchorElement).hidden).toBe(false);
  });

  it('hides both when the overlay is absent (404)', async () => {
    fetchMock.routes[0].respond = () => ({ status: 404, body: {} });
    boot();
    await flush();
    expect((document.querySelector('.lk-wa') as HTMLAnchorElement).hidden).toBe(true);
    expect((document.querySelector('.lk-tel') as HTMLAnchorElement).hidden).toBe(true);
  });

  it('survives an overlay network failure', async () => {
    fetchMock.routes[0].respond = () => {
      throw new Error('network dead');
    };
    boot();
    await flush();
    expect((document.querySelector('.lk-wa') as HTMLAnchorElement).hidden).toBe(true);
    expect((document.querySelector('.lk-tel') as HTMLAnchorElement).hidden).toBe(true);
  });
});

describe('§8.6 callback form (WEB-004 AC1 + AC3)', () => {
  it('opening the form fires callback_tapped once per page load, with session_id', async () => {
    boot();
    await flush();
    (document.querySelector('.lk-cb-open') as HTMLButtonElement).click();
    await flush();
    const call = fetchMock.callsTo('visitor-event').find((c) => c.body.type === 'callback_tapped');
    expect(call, 'callback_tapped emitted').toBeTruthy();
    expect(call?.body.session_id).toBeTypeOf('string');
    expect(String(call?.body.session_id).length).toBeGreaterThan(0);
    (document.querySelector('.lk-cb-open') as HTMLButtonElement).click();
    await flush();
    expect(fetchMock.events().filter((t) => t === 'callback_tapped').length).toBe(1);
  });

  function openAndFill(): void {
    (document.querySelector('.lk-cb-open') as HTMLButtonElement).click();
    (document.querySelector('.lk-cb-name') as HTMLInputElement).value = 'Siti';
    (document.querySelector('.lk-cb-phone') as HTMLInputElement).value = '0812-3456-7890';
    (document.querySelector('.lk-cb-note') as HTMLInputElement).value = 'sore sebelum tutup';
  }

  it('submits name/phone/note via visitor-callback and confirms', async () => {
    fetchMock.routes.push({
      method: 'POST',
      match: (u) => u.includes('visitor-callback'),
      respond: () => ({ status: 204 }),
    });
    boot();
    await flush();
    openAndFill();
    (document.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
      new Event('submit', { cancelable: true }),
    );
    await flush();
    const post = fetchMock.callsTo('visitor-callback')[0];
    expect(post, 'visitor-callback posted').toBeTruthy();
    expect(post.body).toEqual({
      site_key: 'warung-budi',
      visitor_id: expect.any(String),
      name: 'Siti',
      phone: '0812-3456-7890',
      note: 'sore sebelum tutup',
    });
    expect((document.querySelector('.lk-cb-done') as HTMLElement).hidden).toBe(false);
  });

  it('shows the localized rate-limit notice on 429 and keeps the form', async () => {
    fetchMock.routes.push({
      method: 'POST',
      match: (u) => u.includes('visitor-callback'),
      respond: () => ({ status: 429 }),
    });
    boot();
    await flush();
    openAndFill();
    (document.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
      new Event('submit', { cancelable: true }),
    );
    await flush();
    expect((document.querySelector('.lk-notice') as HTMLElement).textContent).toContain('Terlalu banyak');
    expect((document.querySelector('.lk-cb-done') as HTMLElement).hidden).toBe(true);
  });

  it('shows a generic failure notice on other errors', async () => {
    fetchMock.routes.push({
      method: 'POST',
      match: (u) => u.includes('visitor-callback'),
      respond: () => ({ status: 500 }),
    });
    boot();
    await flush();
    openAndFill();
    (document.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
      new Event('submit', { cancelable: true }),
    );
    await flush();
    expect((document.querySelector('.lk-notice') as HTMLElement).textContent).toContain('gagal');
    expect((document.querySelector('.lk-cb-done') as HTMLElement).hidden).toBe(true);
  });

  it('blocks whitespace-only submits client-side without a POST', async () => {
    boot();
    await flush();
    (document.querySelector('.lk-cb-open') as HTMLButtonElement).click();
    (document.querySelector('.lk-cb-name') as HTMLInputElement).value = '   ';
    (document.querySelector('.lk-cb-phone') as HTMLInputElement).value = '';
    (document.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
      new Event('submit', { cancelable: true }),
    );
    await flush();
    expect(fetchMock.callsTo('visitor-callback').length).toBe(0);
    expect((document.querySelector('.lk-notice') as HTMLElement).textContent).toContain('wajib');
  });
});

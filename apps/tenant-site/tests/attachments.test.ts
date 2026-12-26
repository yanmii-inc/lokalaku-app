// @vitest-environment happy-dom
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { initWidget } from '../src/widget/widget.ts';
import { FetchMock, MockWebSocket } from './widget-helpers.ts';
import type { WidgetConfig } from '../src/widget/types.ts';

function makeCfg(overrides: Partial<WidgetConfig> = {}): WidgetConfig {
  return {
    realtime_contract: '1',
    site_key: 'toko-uji',
    business_id: '11111111-1111-1111-1111-111111111111',
    business_name: 'Toko Uji',
    api_base: 'http://127.0.0.1:8080/api/v1',
    ws_url: 'ws://127.0.0.1:8080/api/v1/realtime',
    availability: { on_duty: true, away_message: null },
    status_line: { expected_reply_minutes: 5, source: 'owner_default' },
    chat: { bubble_delay_ms: 0, lead_capture_after_minutes: 3 },
    quick_answers: [{ q: 'Buka jam berapa?', a: '08.00-17.00' }],
    location: { lat: -6.2, lng: 106.8166, address: 'Jl. Melati No. 12' },
    ...overrides,
  };
}

let fetchMock: FetchMock;

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout', 'setInterval', 'clearInterval', 'Date'] });
  document.body.innerHTML = '';
  localStorage.clear();
  MockWebSocket.instances = [];
  fetchMock = new FetchMock([
    {
      method: 'GET',
      match: (u) => u.includes('/public/config'),
      respond: () => ({
        status: 200,
        body: {
          availability: { on_duty: true },
          flags: { live_calls: true },
          contact: { whatsapp_enabled: false, tel_enabled: false },
        },
      }),
    },
    {
      method: 'GET',
      match: (u) => u.includes('/visitor-history'),
      respond: () => ({ status: 200, body: { messages: [] } }),
    },
    {
      method: 'POST',
      match: (u) => u.includes('/visitor-attachment'),
      respond: () => ({
        status: 201,
        body: {
          attachment: {
            id: 'att-1',
            kind: 'image',
            name: 'foto.png',
            mime_type: 'image/png',
            size_bytes: 4,
            url: 'https://cdn.example/foto.png',
          },
        },
      }),
    },
    {
      method: 'POST',
      match: (u) => u.includes('/visitor-message'),
      respond: () => ({
        status: 202,
        body: {
          queued: true,
          message_id: 'srv-att-1',
          created_at: '2026-12-23T00:00:00Z',
          attachments: [
            {
              id: 'att-1',
              kind: 'image',
              name: 'foto.png',
              mime_type: 'image/png',
              size_bytes: 4,
              url: 'https://cdn.example/foto.png',
            },
          ],
        },
      }),
    },
    {
      method: 'POST',
      match: (u) => u.includes('/visitor-event'),
      respond: () => ({ status: 204 }),
    },
  ]);
});

afterEach(() => {
  vi.useRealTimers();
  vi.restoreAllMocks();
});

async function flush(): Promise<void> {
  await vi.advanceTimersByTimeAsync(0);
}

describe('widget call button, attachments, location, voice, and quick answers', () => {
  it('renders 4 attachment tiles, mic button, call pill when live_calls enabled, and quick answers', async () => {
    const { ui } = initWidget({
      cfg: makeCfg(),
      fetchFn: fetchMock.fn,
      socketCtor: MockWebSocket as unknown as typeof WebSocket,
    });
    await flush();

    expect(ui.panel.querySelector('.lk-call-btn')?.hasAttribute('hidden')).toBe(false);
    expect(ui.panel.querySelector('.lk-mic-btn')).toBeTruthy();
    expect(ui.panel.querySelectorAll('.lk-att-tile')).toHaveLength(4);
    expect(ui.panel.querySelector('.lk-qr')?.textContent).toBe('Buka jam berapa?');
    expect(ui.panel.querySelector('.lk-file-camera')?.getAttribute('capture')).toBe('environment');
    expect(ui.panel.querySelector('.lk-file-gallery')?.getAttribute('accept')).toBe('image/*,video/*');
  });

  it('uploads a picked gallery image and sends it as an attachment message', async () => {
    const { ui } = initWidget({
      cfg: makeCfg(),
      fetchFn: fetchMock.fn,
      socketCtor: MockWebSocket as unknown as typeof WebSocket,
    });
    await flush();

    const fileInput = ui.panel.querySelector('.lk-file-gallery') as HTMLInputElement;
    const file = new File([new Uint8Array([1, 2, 3, 4])], 'foto.png', { type: 'image/png' });
    Object.defineProperty(fileInput, 'files', { value: [file], configurable: true });
    fileInput.dispatchEvent(new Event('change'));
    await flush();

    const uploads = fetchMock.calls.filter((c) => c.url.includes('/visitor-attachment'));
    expect(uploads).toHaveLength(1);
    expect(uploads[0].url).toContain('kind=image');
    expect(uploads[0].url).toContain('filename=foto.png');

    const msgs = fetchMock.callsTo('/visitor-message');
    expect(msgs).toHaveLength(1);
    expect(msgs[0].body.attachments).toEqual([{ id: 'att-1', kind: 'image' }]);
    const img = ui.panel.querySelector('.lk-att-img') as HTMLImageElement | null;
    expect(img?.getAttribute('src')).toBe('https://cdn.example/foto.png');
  });

  it('opens location picker with shop location and sends a location attachment', async () => {
    fetchMock.routes[3].respond = () => ({
      status: 202,
      body: {
        queued: true,
        message_id: 'srv-loc-1',
        created_at: '2026-12-23T00:01:00Z',
        attachments: [{ kind: 'location', lat: -6.2, lng: 106.8166, address: 'Jl. Melati No. 12', label: 'Depan pagar' }],
      },
    });
    const { ui } = initWidget({
      cfg: makeCfg(),
      fetchFn: fetchMock.fn,
      socketCtor: MockWebSocket as unknown as typeof WebSocket,
    });
    await flush();

    (ui.panel.querySelector('.lk-att-loc') as HTMLButtonElement).click();
    expect(ui.panel.querySelector('.lk-loc')?.classList.contains('visible')).toBe(true);
    (ui.panel.querySelector('.lk-loc-label') as HTMLInputElement).value = 'Depan pagar';
    (ui.panel.querySelector('.lk-loc-send') as HTMLButtonElement).click();
    await flush();

    const msgs = fetchMock.callsTo('/visitor-message');
    expect(msgs).toHaveLength(1);
    expect(msgs[0].body.attachments).toEqual([
      { kind: 'location', lat: -6.2, lng: 106.8166, address: 'Jl. Melati No. 12', label: 'Depan pagar' },
    ]);
    const locLink = ui.panel.querySelector('.lk-att-location') as HTMLAnchorElement | null;
    expect(locLink?.getAttribute('href')).toContain('query=-6.200000,106.816600');
  });

  it('records and uploads a voice message with MediaRecorder', async () => {
    const stopTrack = vi.fn();
    Object.defineProperty(navigator, 'mediaDevices', {
      configurable: true,
      value: {
        getUserMedia: vi.fn(async () => ({
          getTracks: () => [{ stop: stopTrack }],
        })),
      },
    });
    class FakeMediaRecorder {
      static isTypeSupported = () => true;
      state: RecordingState = 'inactive';
      mimeType = 'audio/webm';
      ondataavailable: ((e: { data: Blob }) => void) | null = null;
      onstop: (() => void) | null = null;
      start() {
        this.state = 'recording';
      }
      stop() {
        this.state = 'inactive';
        this.ondataavailable?.({ data: new Blob([new Uint8Array([9, 8, 7])], { type: 'audio/webm' }) });
        this.onstop?.();
      }
    }
    vi.stubGlobal('MediaRecorder', FakeMediaRecorder);

    fetchMock.routes[2].respond = () => ({
      status: 201,
      body: {
        attachment: {
          id: 'att-voice-1',
          kind: 'audio',
          name: 'pesan-suara.webm',
          mime_type: 'audio/webm',
          size_bytes: 3,
          duration_sec: 1.5,
          url: 'https://cdn.example/voice.webm',
        },
      },
    });
    fetchMock.routes[3].respond = () => ({
      status: 202,
      body: {
        queued: true,
        message_id: 'srv-v-1',
        created_at: '2026-12-23T00:02:00Z',
        attachments: [
          {
            id: 'att-voice-1',
            kind: 'audio',
            name: 'pesan-suara.webm',
            mime_type: 'audio/webm',
            size_bytes: 3,
            duration_sec: 1.5,
            url: 'https://cdn.example/voice.webm',
          },
        ],
      },
    });

    const { ui } = initWidget({
      cfg: makeCfg(),
      fetchFn: fetchMock.fn,
      socketCtor: MockWebSocket as unknown as typeof WebSocket,
    });
    await flush();

    (ui.panel.querySelector('.lk-mic-btn') as HTMLButtonElement).click();
    await flush();
    expect(ui.panel.querySelector('.lk-rec')?.classList.contains('visible')).toBe(true);

    (ui.panel.querySelector('.lk-rec-send') as HTMLButtonElement).click();
    await flush();

    expect(stopTrack).toHaveBeenCalled();
    expect(fetchMock.calls.some((c) => c.url.includes('/visitor-attachment') && c.url.includes('kind=audio'))).toBe(true);
    expect(ui.panel.querySelector('.lk-att-audio')?.getAttribute('src')).toBe('https://cdn.example/voice.webm');
  });

  it('shows notice when selected file exceeds 10 MB without uploading', async () => {
    const { ui } = initWidget({
      cfg: makeCfg(),
      fetchFn: fetchMock.fn,
      socketCtor: MockWebSocket as unknown as typeof WebSocket,
    });
    await flush();

    const fileInput = ui.panel.querySelector('.lk-file-doc') as HTMLInputElement;
    const huge = { name: 'big.zip', type: 'application/zip', size: 10 * 1024 * 1024 + 1 } as File;
    Object.defineProperty(fileInput, 'files', { value: [huge], configurable: true });
    fileInput.dispatchEvent(new Event('change'));
    await flush();

    expect(fetchMock.calls.filter((c) => c.url.includes('/visitor-attachment'))).toHaveLength(0);
    expect(ui.panel.querySelector('.lk-notice')?.textContent).toContain('10 MB');
  });
});

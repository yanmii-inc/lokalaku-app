// @vitest-environment happy-dom
/**
 * TASK-WEB-017/019/006: page-level demo flow tests.
 * Builds the opt-in demo site into a temp dir, checks that the page is
 * data-driven and emits the demo widget bootstrap config, then mounts the
 * real widget island on that page with the extracted config. Network is
 * blocked: any real fetch/WebSocket call fails the test.
 */
import { execSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { Window } from 'happy-dom';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { demoBusiness } from '../src/data/demo.ts';
import { buildWidgetConfig } from '../src/lib/widget-config.ts';
import { initWidget } from '../src/widget/widget.ts';
import { withAstroBuildLock } from './build-lock.ts';
import type { WidgetConfig } from '../src/widget/types.ts';

const root = path.resolve(__dirname, '..');
const demoOut = mkdtempSync(path.join(tmpdir(), 'lokalaku-demo-'));
let demoHtml = '';
let pageConfig: WidgetConfig;

function extractConfig(html: string): WidgetConfig {
  const match = html.match(/const widgetConfig = (\{.*?\});/s);
  if (!match) throw new Error('widget config script not found in demo page');
  return JSON.parse(match[1]) as WidgetConfig;
}

beforeAll(() => {
  withAstroBuildLock(() => {
    execSync(`LOKALAKU_DEMO=true LOKALAKU_OUT_DIR=${demoOut} npx astro build`, { cwd: root, stdio: 'pipe' });
  });
  demoHtml = readFileSync(path.join(demoOut, 'index.html'), 'utf8');
  pageConfig = extractConfig(demoHtml);
}, 120_000);

afterAll(() => {
  rmSync(demoOut, { recursive: true, force: true });
});

function loadPage() {
  const netFetch = vi.fn(async () => {
    throw new Error('real fetch must not be called in demo mode');
  });
  const netWs = vi.fn(() => {
    throw new Error('real WebSocket must not be called in demo mode');
  });
  const win = new Window({ url: 'https://demo.lokalaku.example/' });
  (win as unknown as { fetch: typeof fetch }).fetch = netFetch as unknown as typeof fetch;
  (win as unknown as { WebSocket: typeof WebSocket }).WebSocket =
    netWs as unknown as typeof WebSocket;
  win.document.write(demoHtml);
  return { win, doc: win.document, netFetch, netWs };
}

function flush(ms = 30): Promise<void> {
  return new Promise((r) => setTimeout(r, ms));
}

describe('TASK-WEB-019/006: demo page build', () => {
  it('renders the opt-in demo profile from BusinessData with no inline chat', () => {
    expect(demoHtml).toContain('data-demo-banner="true"');
    expect(demoHtml).toContain(demoBusiness.name);
    expect(demoHtml).toContain(demoBusiness.about);
    for (const id of ['hero', 'about', 'gallery', 'details', 'location']) {
      expect(demoHtml).toContain(`id="${id}"`);
    }
    for (const legacy of ['id="chat-drawer"', 'id="floating-chat-popup"', 'openChatDrawer', 'sendChatMessage', 'toggleVoiceCall']) {
      expect(demoHtml).not.toContain(legacy);
    }
    expect(typeof (window as unknown as Record<string, unknown>).openChatDrawer).not.toBe('function');
  });

  it('emits the demo widget bootstrap config and loads /widget.js', () => {
    expect(demoHtml).toMatch(/<script[^>]+src="\/widget\.js"[^>]+defer/);
    expect(demoHtml).toContain('window.__LOKALAKU__');
    expect(pageConfig).toEqual(buildWidgetConfig(demoBusiness));
    expect(pageConfig.demo).toBe(true);
    expect(pageConfig.api_base).toContain('.invalid');
    expect(pageConfig.ws_url).toContain('.invalid');
    expect(pageConfig.business_name).toBe(demoBusiness.name);
  });
});

describe('TASK-WEB-017/006: widget island on the demo page', () => {
  it('chat: opens the panel and sends a demo message with no network', async () => {
    const { doc, netFetch, netWs } = loadPage();
    const g = globalThis as unknown as Record<string, unknown>;
    const prev = { document: g.document, window: g.window, localStorage: g.localStorage };
    g.document = doc;
    g.window = doc.defaultView;
    g.localStorage = doc.defaultView?.localStorage;
    try {
      const { ui } = initWidget({
        cfg: { ...pageConfig, chat: { ...pageConfig.chat, bubble_delay_ms: 0 } },
      });
      await flush();

      expect(doc.getElementById('lk-widget')).toBeTruthy();
      ui.bubble.click();
      const input = ui.panel.querySelector('.lk-input') as HTMLInputElement;
      const form = ui.panel.querySelector('.lk-form') as HTMLFormElement;
      input.value = 'Jam buka hari ini?';
      form.dispatchEvent(new Event('submit', { cancelable: true }));
      await flush();

      const msgsText = ui.panel.querySelector('.lk-msgs')?.textContent ?? '';
      expect(msgsText).toContain('Jam buka hari ini?');
      expect(msgsText).toContain('[Demo Toko Kopi Contoh (Demo)]');
      expect(msgsText).toContain('08.00–21.00');
      expect(netFetch).not.toHaveBeenCalled();
      expect(netWs).not.toHaveBeenCalled();
    } finally {
      g.document = prev.document;
      g.window = prev.window;
      g.localStorage = prev.localStorage;
    }
  });

  it('callback happy path and deterministic error states still use no network', async () => {
    const { doc, netFetch, netWs } = loadPage();
    const g = globalThis as unknown as Record<string, unknown>;
    const prev = { document: g.document, window: g.window, localStorage: g.localStorage };
    g.document = doc;
    g.window = doc.defaultView;
    g.localStorage = doc.defaultView?.localStorage;
    try {
      const { ui } = initWidget({
        cfg: { ...pageConfig, chat: { ...pageConfig.chat, bubble_delay_ms: 0 } },
      });
      await flush();

      ui.bubble.click();
      const input = ui.panel.querySelector('.lk-input') as HTMLInputElement;
      const form = ui.panel.querySelector('.lk-form') as HTMLFormElement;

      // Callback happy path
      (ui.panel.querySelector('.lk-cb-open') as HTMLButtonElement).click();
      (ui.panel.querySelector('.lk-cb-name') as HTMLInputElement).value = 'Sari Demo';
      (ui.panel.querySelector('.lk-cb-phone') as HTMLInputElement).value = '+62 800-1111-2222';
      (ui.panel.querySelector('.lk-cb-note') as HTMLInputElement).value = 'Tolong hubungi';
      (ui.panel.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
        new Event('submit', { cancelable: true }),
      );
      await flush();
      expect((ui.panel.querySelector('.lk-cb-done') as HTMLElement).hidden).toBe(false);

      // Error states: chat 429 notice, then callback failure notice.
      input.value = '__demo_429__';
      form.dispatchEvent(new Event('submit', { cancelable: true }));
      await flush();
      const notice = ui.panel.querySelector('.lk-notice') as HTMLElement;
      expect(notice.textContent).toContain('Terlalu banyak pesan');

      (ui.panel.querySelector('.lk-cb-note') as HTMLInputElement).value = '__demo_error__';
      (ui.panel.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
        new Event('submit', { cancelable: true }),
      );
      await flush();
      expect(notice.textContent).toContain('Permintaan gagal terkirim');
      expect(netFetch).not.toHaveBeenCalled();
      expect(netWs).not.toHaveBeenCalled();
    } finally {
      g.document = prev.document;
      g.window = prev.window;
      g.localStorage = prev.localStorage;
    }
  });
});

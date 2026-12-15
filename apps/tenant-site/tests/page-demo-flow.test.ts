// @vitest-environment happy-dom
/**
 * TASK-WEB-017 S5: page-level demo flow tests.
 * Runs a demo build of dist/index.html (with its inline page scripts) in a
 * detached happy-dom window, plus the demo widget island mounted on that page.
 * The demo build goes to a temp dir so it never races seo.test.ts, which
 * builds the normal site into dist/ at the same time.
 * Network is blocked: throwing fetch/WebSocket stubs guard the window, and
 * the widget runs on the in-memory demo transport (TASK-WEB-006).
 */
import { execSync } from 'node:child_process';
import { mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { Window } from 'happy-dom';
import { afterAll, beforeAll, describe, expect, it, vi } from 'vitest';
import { demoBusiness } from '../src/data/demo.ts';
import { initWidget } from '../src/widget/widget.ts';
import type { WidgetConfig } from '../src/widget/types.ts';

const root = path.resolve(__dirname, '..');
const demoOut = mkdtempSync(path.join(tmpdir(), 'lokalaku-demo-'));
let demoHtml = '';

beforeAll(() => {
  execSync(`LOKALAKU_DEMO=true npx astro build --outDir ${demoOut}`, { cwd: root, stdio: 'pipe' });
  demoHtml = readFileSync(path.join(demoOut, 'index.html'), 'utf8');
}, 120_000);

afterAll(() => {
  execSync(`rm -rf ${demoOut}`, { stdio: 'pipe' });
});

function makeDemoCfg(): WidgetConfig {
  return {
    realtime_contract: '1',
    site_key: demoBusiness.widget!.site_key,
    business_id: demoBusiness.widget!.business_id,
    business_name: demoBusiness.name,
    api_base: demoBusiness.widget!.api_base,
    ws_url: demoBusiness.widget!.ws_url,
    anon_key: demoBusiness.widget!.anon_key,
    availability: { on_duty: true, away_message: null },
    status_line: { expected_reply_minutes: 5, source: 'owner_default' },
    chat: { bubble_delay_ms: 0, lead_capture_after_minutes: 3 },
    demo: true,
  };
}

/** Load the demo-built page in a detached window with network access blocked. */
function loadPage() {
  const html = demoHtml;
  const netFetch = vi.fn(async () => {
    throw new Error('real fetch must not be called in demo mode');
  });
  const netWs = vi.fn(() => {
    throw new Error('real WebSocket must not be called in demo mode');
  });
  const win = new Window({ url: 'https://demo.invalid/' });
  const w = win as unknown as Record<string, unknown> & {
    document: Document;
    fetch: unknown;
    WebSocket: unknown;
  };
  (win as unknown as { fetch: typeof fetch }).fetch = netFetch as unknown as typeof fetch;
  (win as unknown as { WebSocket: typeof WebSocket }).WebSocket =
    netWs as unknown as typeof WebSocket;
  win.document.write(html);
  return { win, doc: win.document, netFetch, netWs, html };
}

function flush(ms = 30): Promise<void> {
  return new Promise((r) => setTimeout(r, ms));
}

describe('TASK-WEB-017 S5: page-level demo flow (built page + demo widget)', () => {
  it('page chat: opens the drawer and sends a message with no network', async () => {
    const { win, doc, netFetch, netWs } = loadPage();
    const w = win as unknown as {
      lkIcon: (name: string, cls: string) => string;
      openChatDrawer: () => void;
      closeChatDrawer: () => void;
      sendChatMessage: (e: { preventDefault: () => void }) => void;
    };

    // Demo build carries the demo banner and the inline icon helper.
    expect(doc.querySelector('[data-demo-banner]')).toBeTruthy();
    expect(typeof w.lkIcon).toBe('function');

    // Open via the real floating button (inline handler runs in happy-dom).
    (doc.getElementById('floating-chat-button') as unknown as HTMLElement).click();
    const drawer = doc.getElementById('chat-drawer')!;
    expect(drawer.classList.contains('hidden')).toBe(false);

    const input = doc.getElementById('chat-input') as unknown as HTMLInputElement;
    const before = doc.getElementById('chat-messages')!.children.length;
    input.value = 'Jam buka hari ini?';
    w.sendChatMessage({ preventDefault() {} });

    const msgs = doc.getElementById('chat-messages')!;
    expect(msgs.textContent).toContain('Jam buka hari ini?');
    expect(msgs.children.length).toBe(before + 1);
    expect(input.value).toBe('');
    expect(netFetch).not.toHaveBeenCalled();
    expect(netWs).not.toHaveBeenCalled();

    w.closeChatDrawer();
    expect(drawer.classList.contains('hidden')).toBe(true);
  });

  it('page chat empty state: a blank submit adds no message', async () => {
    const { win, doc, netFetch, netWs } = loadPage();
    const w = win as unknown as {
      sendChatMessage: (e: { preventDefault: () => void }) => void;
    };

    const input = doc.getElementById('chat-input') as unknown as HTMLInputElement;
    const before = doc.getElementById('chat-messages')!.children.length;
    input.value = '   ';
    w.sendChatMessage({ preventDefault() {} });

    expect(doc.getElementById('chat-messages')!.children.length).toBe(before);
    expect(netFetch).not.toHaveBeenCalled();
    expect(netWs).not.toHaveBeenCalled();
  });

  it('widget chat + callback in the page, with error simulation and no network', async () => {
    const { doc, netFetch, netWs } = loadPage();
    // happy-dom globals for the widget code under test.
    const g = globalThis as unknown as Record<string, unknown>;
    const prevDocument = g.document;
    const prevWindow = g.window;
    const prevLocalStorage = g.localStorage;
    g.document = doc;
    g.window = doc.defaultView;
    g.localStorage = doc.defaultView?.localStorage;
    try {
      const { ui } = initWidget({ cfg: makeDemoCfg() });
      await flush();

      // Mounted on the page, bubble visible after the configured delay.
      expect(doc.getElementById('lk-widget')).toBeTruthy();
      ui.bubble.click();
      const input = ui.panel.querySelector('.lk-input') as HTMLInputElement;
      const form = ui.panel.querySelector('.lk-form') as HTMLFormElement;
      input.value = 'Jam buka hari ini?';
      form.dispatchEvent(new (doc.defaultView as unknown as Window).Event('submit', { cancelable: true } as never) as unknown as Event);
      await flush();

      const msgsText = ui.panel.querySelector('.lk-msgs')?.textContent ?? '';
      expect(msgsText).toContain('Jam buka hari ini?');
      expect(msgsText).toContain('[Demo Toko Kopi Contoh (Demo)]');
      expect(msgsText).toContain('08.00–21.00');
      expect(netFetch).not.toHaveBeenCalled();
      expect(netWs).not.toHaveBeenCalled();

      // Callback happy path -> confirmation; still no network.
      (ui.panel.querySelector('.lk-cb-open') as HTMLButtonElement).click();
      (ui.panel.querySelector('.lk-cb-name') as HTMLInputElement).value = 'Sari Demo';
      (ui.panel.querySelector('.lk-cb-phone') as HTMLInputElement).value = '+62 800-1111-2222';
      (ui.panel.querySelector('.lk-cb-note') as HTMLInputElement).value = 'Tolong hubungi';
      (ui.panel.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
        new (doc.defaultView as unknown as Window).Event('submit', { cancelable: true } as never) as unknown as Event,
      );
      await flush();

      expect((ui.panel.querySelector('.lk-cb-done') as HTMLElement).hidden).toBe(false);
      expect(netFetch).not.toHaveBeenCalled();
      expect(netWs).not.toHaveBeenCalled();

      // Error state: chat 429 notice, then callback failure notice.
      input.value = '__demo_429__';
      form.dispatchEvent(new (doc.defaultView as unknown as Window).Event('submit', { cancelable: true } as never) as unknown as Event);
      await flush();
      const notice = ui.panel.querySelector('.lk-notice') as HTMLElement;
      expect(notice.textContent).toContain('Terlalu banyak pesan');

      (ui.panel.querySelector('.lk-cb-note') as HTMLInputElement).value = '__demo_error__';
      (ui.panel.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(
        new (doc.defaultView as unknown as Window).Event('submit', { cancelable: true } as never) as unknown as Event,
      );
      await flush();
      expect(notice.textContent).toContain('Permintaan gagal terkirim');
      expect(netFetch).not.toHaveBeenCalled();
      expect(netWs).not.toHaveBeenCalled();
    } finally {
      g.document = prevDocument;
      g.window = prevWindow;
      g.localStorage = prevLocalStorage;
    }
  });
});

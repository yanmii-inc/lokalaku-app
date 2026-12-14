// @vitest-environment happy-dom
/**
 * TASK-WEB-006: Tenant-site demo fixtures and deterministic widget interactions.
 * Verifies opt-in demo profile selection, zero-network chat/callback outcomes,
 * error-path simulation, and unchanged non-demo behavior.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';
import { sampleBusiness } from '../src/data/business.ts';
import { demoBusiness, getBusinessData, isDemoMode } from '../src/data/demo.ts';
import { initWidget } from '../src/widget/widget.ts';
import type { WidgetConfig } from '../src/widget/types.ts';

function flush(ms = 20): Promise<void> {
  return new Promise((r) => setTimeout(r, ms));
}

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

describe('TASK-WEB-006: tenant-site demo fixtures & interactions', () => {
  const origFetch = globalThis.fetch;
  const origWs = globalThis.WebSocket;

  afterEach(() => {
    globalThis.fetch = origFetch;
    globalThis.WebSocket = origWs;
    document.body.innerHTML = '';
    localStorage.clear();
  });

  it('keeps non-demo business data by default and enables demo only when opted in', () => {
    expect(isDemoMode({})).toBe(false);
    expect(isDemoMode({ LOKALAKU_DEMO: 'false' })).toBe(false);
    expect(getBusinessData({})).toBe(sampleBusiness);

    expect(isDemoMode({ LOKALAKU_DEMO: 'true' })).toBe(true);
    expect(isDemoMode({ LOKALAKU_DEMO: '1' })).toBe(true);
    const demo = getBusinessData({ LOKALAKU_DEMO: 'true' });
    expect(demo).toBe(demoBusiness);
    expect(demo.name).toContain('Demo');
    expect(demo.widget?.demo).toBe(true);
    expect(demo.widget?.api_base).toContain('.invalid');
  });

  it('runs chat and callback deterministically in demo mode without network calls', async () => {
    const netFetch = vi.fn(() => {
      throw new Error('real fetch must not be called in demo mode');
    });
    const netWs = vi.fn(() => {
      throw new Error('real WebSocket must not be called in demo mode');
    });
    globalThis.fetch = netFetch as unknown as typeof fetch;
    globalThis.WebSocket = netWs as unknown as typeof WebSocket;

    const { ui } = initWidget({ cfg: makeDemoCfg() });
    await flush();

    expect(netFetch).not.toHaveBeenCalled();
    expect(netWs).not.toHaveBeenCalled();

    // Contact row populated from demo /public/config
    const wa = ui.panel.querySelector('.lk-wa') as HTMLAnchorElement;
    const tel = ui.panel.querySelector('.lk-tel') as HTMLAnchorElement;
    expect(wa.href).toContain('https://wa.me/6280000000000');
    expect(tel.href).toContain('tel:+62800-0000-0000');

    // Open chat and send a keyword message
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

    // Callback happy path
    (ui.panel.querySelector('.lk-cb-open') as HTMLButtonElement).click();
    (ui.panel.querySelector('.lk-cb-name') as HTMLInputElement).value = 'Sari Demo';
    (ui.panel.querySelector('.lk-cb-phone') as HTMLInputElement).value = '+62 800-1111-2222';
    (ui.panel.querySelector('.lk-cb-note') as HTMLInputElement).value = 'Tolong hubungi';
    (ui.panel.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(new Event('submit', { cancelable: true }));
    await flush();

    const cbDone = ui.panel.querySelector('.lk-cb-done') as HTMLElement;
    expect(cbDone.hidden).toBe(false);
    expect(netFetch).not.toHaveBeenCalled();
    expect(netWs).not.toHaveBeenCalled();
  });

  it('simulates deterministic error paths in demo mode for chat 429 and callback failure', async () => {
    const { ui } = initWidget({ cfg: makeDemoCfg() });
    await flush();

    ui.bubble.click();
    const input = ui.panel.querySelector('.lk-input') as HTMLInputElement;
    const form = ui.panel.querySelector('.lk-form') as HTMLFormElement;
    input.value = '__demo_429__';
    form.dispatchEvent(new Event('submit', { cancelable: true }));
    await flush();

    const notice = ui.panel.querySelector('.lk-notice') as HTMLElement;
    expect(notice.textContent).toContain('Terlalu banyak pesan');

    (ui.panel.querySelector('.lk-cb-open') as HTMLButtonElement).click();
    (ui.panel.querySelector('.lk-cb-name') as HTMLInputElement).value = 'Sari Demo';
    (ui.panel.querySelector('.lk-cb-phone') as HTMLInputElement).value = '+62 800-1111-2222';
    (ui.panel.querySelector('.lk-cb-note') as HTMLInputElement).value = '__demo_error__';
    (ui.panel.querySelector('.lk-cb-form') as HTMLFormElement).dispatchEvent(new Event('submit', { cancelable: true }));
    await flush();

    expect(notice.textContent).toContain('Permintaan gagal terkirim');
  });
});

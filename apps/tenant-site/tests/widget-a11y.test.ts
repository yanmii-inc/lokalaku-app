// @vitest-environment happy-dom
/**
 * TASK-WEB-017 S4: keyboard and screen-reader support in the demo widget.
 * Covers dialog semantics, live regions, Escape to close, focus wrap.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';
import { createUI, type UIHandlers } from '../src/widget/ui.ts';

function makeUI() {
  const handlers: UIHandlers = {
    onBubbleClick: vi.fn(),
    onClose: vi.fn(),
    onSend: vi.fn(),
    onTypingInput: vi.fn(),
    onLeadSubmit: vi.fn(),
    onLeadDecline: vi.fn(),
    onCallbackOpen: vi.fn(),
    onCallbackSubmit: vi.fn(),
  };
  return { ui: createUI(handlers), handlers };
}

describe('demo widget accessibility', () => {
  afterEach(() => {
    document.body.innerHTML = '';
  });

  it('exposes dialog semantics, labels, and live regions', () => {
    const { ui } = makeUI();
    const panel = ui.panel;
    expect(panel.getAttribute('role')).toBe('dialog');
    expect(panel.getAttribute('aria-modal')).toBe('true');
    expect(panel.getAttribute('aria-label')).toBe('Chat');
    expect(panel.querySelector('.lk-msgs')?.getAttribute('role')).toBe('log');
    expect(panel.querySelector('.lk-msgs')?.getAttribute('aria-live')).toBe('polite');
    expect(panel.querySelector('.lk-typing')?.getAttribute('role')).toBe('status');
    expect(panel.querySelector('.lk-notice')?.getAttribute('role')).toBe('alert');
    expect(panel.querySelector('.lk-input')?.getAttribute('aria-label')).toBe('Pesan');
    expect(ui.bubble.getAttribute('aria-label')).toBe('Buka chat');
  });

  it('closes on Escape', () => {
    const { ui, handlers } = makeUI();
    ui.open();
    ui.panel.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }));
    expect(handlers.onClose).toHaveBeenCalledTimes(1);
  });

  it('wraps Tab focus inside the open panel', () => {
    const { ui } = makeUI();
    ui.open();
    ui.panel.classList.add('visible');
    const input = ui.panel.querySelector('.lk-input') as HTMLInputElement;
    input.focus();
    const focusables = Array.from(
      ui.panel.querySelectorAll<HTMLElement>('a[href], button:not([disabled]), input:not([disabled])'),
    );
    const last = focusables[focusables.length - 1];
    last.focus();
    const event = new KeyboardEvent('keydown', { key: 'Tab', bubbles: true, cancelable: true });
    ui.panel.dispatchEvent(event);
    expect(event.defaultPrevented).toBe(true);
  });
});

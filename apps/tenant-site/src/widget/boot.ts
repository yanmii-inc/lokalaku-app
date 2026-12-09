/**
 * Production entry: reads the build-time bootstrap config (PRD §5.1 rule 3 —
 * API base comes from config, nothing hardcoded) and inits after idle so the
 * island never competes with LCP (§8.1). Bundled to public/widget.js.
 */

import type { WidgetConfig } from './types.ts';
import { initWidget } from './widget.ts';

declare global {
  interface Window {
    __LOKALAKU__?: WidgetConfig;
  }
}

function boot(): void {
  const cfg = window.__LOKALAKU__;
  if (!cfg || document.getElementById('lk-widget')) return; // no config / already mounted
  initWidget({ cfg });
}

const w = window as { requestIdleCallback?: (cb: () => void) => number };
if (typeof w.requestIdleCallback === 'function') {
  w.requestIdleCallback(boot);
} else {
  setTimeout(boot, 1);
}

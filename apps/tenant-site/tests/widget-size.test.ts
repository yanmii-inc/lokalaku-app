// AC7: the island must stay ≤30 KB gzipped (PRD §8.1 / ADR-002), CI-enforced.
// Builds the production bundle in-memory (same settings as scripts/build-widget.mjs)
// so this passes regardless of whether `pnpm build` ran first.
import { gzipSync } from 'node:zlib';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { describe, expect, it } from 'vitest';
import { build } from 'esbuild';

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

async function widgetGzipSize(): Promise<number> {
  const result = await build({
    entryPoints: [path.join(root, 'src/widget/boot.ts')],
    bundle: true,
    minify: true,
    format: 'iife',
    target: ['es2019'],
    legalComments: 'none',
    write: false,
    logLevel: 'silent',
  });
  const js = result.outputFiles[0].text;
  return gzipSync(Buffer.from(js, 'utf8')).length;
}

describe('widget size budget', () => {
  it('islands gzips to ≤30 KB (ADR-002)', async () => {
    const bytes = await widgetGzipSize();
    expect(bytes).toBeLessThanOrEqual(30 * 1024);
  });

  it('comfortably under budget with headroom for the call button (M003)', async () => {
    const bytes = await widgetGzipSize();
    // Warn-level: keep ≥8 KB of headroom so TASK-WEB-003/005 don't break the gate.
    expect(bytes).toBeLessThanOrEqual(22 * 1024);
  });
});

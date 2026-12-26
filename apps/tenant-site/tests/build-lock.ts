/**
 * Serializes Astro builds across vitest worker processes: they share the
 * project's `.astro/` generated cache and can race when files build in
 * parallel. Uses an atomic mkdir lock under the OS temp dir.
 */
import { mkdirSync, rmSync, statSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';

const lockDir = path.join(tmpdir(), 'lokalaku-tenant-site-astro-build.lock');
const staleMs = 180_000;
const waitMs = 120_000;
const sleeper = new Int32Array(new SharedArrayBuffer(4));

function sleepSync(ms: number): void {
  Atomics.wait(sleeper, 0, 0, ms);
}

export function withAstroBuildLock<T>(fn: () => T): T {
  const started = Date.now();
  for (;;) {
    try {
      mkdirSync(lockDir);
      break;
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code !== 'EEXIST') throw error;
      try {
        if (Date.now() - statSync(lockDir).mtimeMs > staleMs) {
          rmSync(lockDir, { recursive: true, force: true });
          continue;
        }
      } catch {
        // Lock disappeared between mkdir and stat; retry immediately.
        continue;
      }
      if (Date.now() - started > waitMs) {
        throw new Error(`Timed out waiting for Astro build lock at ${lockDir}`);
      }
      sleepSync(50);
    }
  }
  try {
    return fn();
  } finally {
    rmSync(lockDir, { recursive: true, force: true });
  }
}

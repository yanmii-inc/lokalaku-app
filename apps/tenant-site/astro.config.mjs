// Astro config (TASK-WEB-001): static output, single-page per business.
// Performance budget (PRD §8.1) enforced by CI (TASK-INFRA-004).
import { defineConfig } from 'astro/config';

// LOKALAKU_OUT_DIR lets the backend worker build into a versioned staging
// folder; when unset Astro uses its default `dist/`.
export default defineConfig({
  output: 'static',
  compressHTML: true,
  outDir: process.env.LOKALAKU_OUT_DIR || './dist',
  build: { inlineStylesheets: 'auto' },
});

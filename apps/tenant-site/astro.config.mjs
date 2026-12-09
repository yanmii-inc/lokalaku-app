// Astro config (TASK-WEB-001): static output, single-page per business.
// Performance budget (PRD §8.1) enforced by CI (TASK-INFRA-004).
import { defineConfig } from 'astro/config';

export default defineConfig({
  output: 'static',
  compressHTML: true,
  build: { inlineStylesheets: 'auto' },
});

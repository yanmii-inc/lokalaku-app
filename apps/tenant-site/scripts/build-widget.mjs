// Builds the chat widget island (TASK-WEB-002) as a single defer-loaded IIFE.
// Same settings as tests/widget-size.test.ts, which asserts the ≤30 KB gz
// budget (ADR-002) in CI.
import { build } from 'esbuild';

await build({
  entryPoints: ['src/widget/boot.ts'],
  bundle: true,
  minify: true,
  format: 'iife',
  target: ['es2019'],
  legalComments: 'none',
  outfile: 'public/widget.js',
});

console.log('widget island built → public/widget.js');

// JSON-LD validation gate (TASK-INFRA-004): parses application/ld+json from the
// built index.html and asserts the LocalBusiness graph shape TASK-WEB-001 froze.
import { readFileSync } from 'node:fs';

const html = readFileSync(new URL('../dist/index.html', import.meta.url), 'utf8');
const blocks = [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)];

if (!blocks.length) {
  console.error('FAIL: no application/ld+json block found in dist/index.html');
  process.exit(1);
}

const data = JSON.parse(blocks.map((m) => m[1]).join());
const graphs = Array.isArray(data) ? data : [data];
const nodes = graphs.flatMap((g) => (Array.isArray(g['@graph']) ? g['@graph'] : [g]));
const business = nodes.find((n) =>
  ['LocalBusiness', 'Store', 'FoodEstablishment', 'ProfessionalService'].includes(n['@type'])
);

if (!business) {
  console.error('FAIL: no LocalBusiness node in JSON-LD');
  process.exit(1);
}

const required = ['@type', 'name', 'address', 'telephone', 'url'];
const missing = required.filter((k) => business[k] == null || business[k] === '');
if (missing.length) {
  console.error(`FAIL: LocalBusiness missing fields: ${missing.join(', ')}`);
  process.exit(1);
}

console.log(`JSON-LD OK: ${business['@type']} "${business.name}" with ${required.join(', ')}`);

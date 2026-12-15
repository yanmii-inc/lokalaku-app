// JSON-LD validation gate (TASK-INFRA-004): parses application/ld+json from the
// built index.html and validates entity fields when present.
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
const SUPPORTED_TYPES = ['LocalBusiness', 'Store', 'FoodEstablishment', 'ProfessionalService', 'Organization'];
const entity = nodes.find((n) => SUPPORTED_TYPES.includes(n['@type']));

if (!entity) {
  console.error('FAIL: no supported entity node in JSON-LD');
  process.exit(1);
}

const required = ['@type', 'name', 'url'];
const missing = required.filter((k) => entity[k] == null || entity[k] === '');
if (missing.length) {
  console.error(`FAIL: JSON-LD entity missing fields: ${missing.join(', ')}`);
  process.exit(1);
}

if (entity.address !== undefined && !entity.address?.streetAddress) {
  console.error('FAIL: JSON-LD address present without streetAddress');
  process.exit(1);
}
if (entity.telephone !== undefined && String(entity.telephone).trim() === '') {
  console.error('FAIL: JSON-LD telephone present but empty');
  process.exit(1);
}
if (
  entity.geo !== undefined &&
  (typeof entity.geo.latitude !== 'number' || typeof entity.geo.longitude !== 'number')
) {
  console.error('FAIL: JSON-LD geo present without numeric latitude/longitude');
  process.exit(1);
}

console.log(`JSON-LD OK: ${entity['@type']} "${entity.name}" with ${required.join(', ')}`);

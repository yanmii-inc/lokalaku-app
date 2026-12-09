import { describe, expect, it, beforeAll } from 'vitest';
import { execSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';

let dist: string;

beforeAll(() => {
  // Build once for output-shape assertions (CI also runs the Lighthouse budget).
  execSync('pnpm build', { cwd: path.resolve(__dirname, '..'), stdio: 'pipe' });
  dist = path.resolve(__dirname, '..', 'dist');
}, 120_000);

const indexHtml = () => readFileSync(path.join(dist, 'index.html'), 'utf8');

describe('build output', () => {
  it('produces index.html and robots.txt', () => {
    expect(existsSync(path.join(dist, 'index.html'))).toBe(true);
    expect(existsSync(path.join(dist, 'robots.txt'))).toBe(true);
  });
});

describe('SEO (PRD §8.2)', () => {
  it('has title, description, canonical, OG tags, lang=id', () => {
    const html = indexHtml();
    expect(html).toContain('<title>Warung Budi');
    expect(html).toContain('name="description"');
    expect(html).toContain('rel="canonical"');
    expect(html).toContain('property="og:title"');
    expect(html).toContain('lang="id"');
  });

  it('embeds valid JSON-LD LocalBusiness with hours and geo', () => {
    const html = indexHtml();
    const match = html.match(/<script type="application\/ld\+json">(.*?)<\/script>/s);
    expect(match).toBeTruthy();
    const json = JSON.parse(match![1]);
    expect(json['@type']).toBe('LocalBusiness');
    expect(json.geo.latitude).toBeCloseTo(-6.4);
    expect(json.telephone).toBe('+62 812-3456-7890');
    expect(json.openingHoursSpecification.length).toBe(6);
    expect(json.openingHoursSpecification[0].opens).toBe('08:00');
  });
});

describe('structure & accessibility (PRD §8.1, §16)', () => {
  it('renders all §8.3 sections with semantic headings', () => {
    const html = indexHtml();
    for (const id of ['hero', 'jawaban-cepat', 'tentang', 'menu', 'galeri', 'jam-lokasi', 'kontak']) {
      expect(html).toContain(`id="${id}"`);
    }
  });

  it('images carry width/height, srcset, and lazy loading below the fold', () => {
    const html = indexHtml();
    expect(html).toMatch(/<img[^>]+width="1200"[^>]+height="800"/);
    expect(html).toContain('srcset=');
    expect(html).toContain('loading="lazy"');
  });

  it('shows open/closed badge computed from hours', () => {
    expect(indexHtml()).toMatch(/Buka sekarang|Tutup/);
  });

  it('footer attribution and report link present (§8.2, §11)', () => {
    const html = indexHtml();
    expect(html).toContain('Dibuat dengan');
    expect(html).toContain('/report');
  });
});

import { describe, expect, it, beforeAll } from 'vitest';
import { execSync } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { sampleBusiness, type BusinessData } from '../src/data/business.ts';
import { buildJsonLd, hasValidCoords } from '../src/lib/structured-data.ts';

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

describe('structure & prototype layout', () => {
  it('renders all Senja Calm Local sections and interactive containers', () => {
    const html = indexHtml();
    for (const id of ['hero', 'details', 'location', 'gallery', 'updates', 'floating-chat-popup', 'chat-drawer', 'lightbox-modal']) {
      expect(html).toContain(`id="${id}"`);
    }
  });

  it('renders hero storefront banner with dimensions and lazy loading below the fold', () => {
    const html = indexHtml();
    expect(html).toContain('/images/hero-storefront.jpg');
    expect(html).toMatch(/<img[^>]+width="1344"[^>]+height="756"/);
    expect(html).toContain('loading="lazy"');
  });

  it('shows open status pill and report link in footer (§11)', () => {
    const html = indexHtml();
    expect(html).toContain('Open now');
    expect(html).toContain('/report');
  });
});

describe('universal structured data (JSON-LD)', () => {
  it('emits LocalBusiness with optional location/hours when present', () => {
    const ld = buildJsonLd(sampleBusiness);
    expect(ld['@type']).toBe('LocalBusiness');
    expect(ld.address).toEqual({ '@type': 'PostalAddress', streetAddress: sampleBusiness.address });
    expect(ld.telephone).toBe(sampleBusiness.contact.tel_number);
    expect(ld.geo).toEqual({ '@type': 'GeoCoordinates', latitude: sampleBusiness.lat, longitude: sampleBusiness.lng });
  });

  it('emits Organization and omits absent address, phone, geo, and hours', () => {
    const community: BusinessData = {
      ...sampleBusiness,
      slug: 'komunitas-baca',
      name: 'Komunitas Baca',
      category: 'Komunitas',
      address: '   ',
      lat: Number.NaN,
      lng: Number.NaN,
      hours: [],
      holiday_note: undefined,
      services: [],
      photos: [],
      quick_answers: [],
      about: '',
      contact: { web_chat: true, voice_call: false, request_callback: false },
    };
    const ld = buildJsonLd(community);
    expect(ld['@type']).toBe('Organization');
    expect(ld.name).toBe('Komunitas Baca');
    expect(ld.url).toBe(community.site_url);
    expect(ld).not.toHaveProperty('address');
    expect(ld).not.toHaveProperty('telephone');
    expect(ld).not.toHaveProperty('geo');
    expect(ld).not.toHaveProperty('openingHoursSpecification');
    expect(ld).not.toHaveProperty('image');
  });

  it('treats 0,0 coordinates as valid numbers and NaN/undefined as invalid', () => {
    expect(hasValidCoords(0, 0)).toBe(true);
    expect(hasValidCoords(Number.NaN, 106.8)).toBe(false);
    expect(hasValidCoords(undefined, undefined)).toBe(false);
  });
});

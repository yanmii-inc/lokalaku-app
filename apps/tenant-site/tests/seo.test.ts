import { describe, expect, it, beforeAll } from 'vitest';
import { execSync } from 'node:child_process';
import { existsSync, readdirSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { resolveBusinessLogo, sampleBusiness, type BusinessData } from '../src/data/business.ts';
import { withAstroBuildLock } from './build-lock.ts';
import { demoBusiness } from '../src/data/demo.ts';
import { buildJsonLd, hasValidCoords } from '../src/lib/structured-data.ts';

let dist: string;

beforeAll(() => {
  // Build once for output-shape assertions (CI also runs the Lighthouse budget).
  withAstroBuildLock(() => {
    execSync('pnpm build', { cwd: path.resolve(__dirname, '..'), stdio: 'pipe' });
  });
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
  it('renders every PRD section from BusinessData', () => {
    const html = indexHtml();
    for (const id of [
      'hero',
      'about',
      'gallery',
      'updates',
      'details',
      'location',
      'lightbox-modal',
    ]) {
      expect(html).toContain(`id="${id}"`);
    }
  });

  it('renders hero storefront banner with dimensions and lazy loading below the fold', () => {
    const html = indexHtml();
    expect(html).toContain(sampleBusiness.photos[0].src);
    expect(html).toMatch(/<img[^>]+width="1200"[^>]+height="800"/);
    expect(html).toContain('loading="lazy"');
  });

  it('renders a non-interactive static map snapshot in the location card', () => {
    const html = indexHtml();
    const locationStart = html.indexOf('id="location"');
    const locationHtml = html.slice(locationStart, html.indexOf('</section>', locationStart));
    expect(locationHtml).toContain('src="/images/map-snapshot.jpg"');
    expect(locationHtml).not.toContain(`src="${sampleBusiness.photos[0].src}"`);
    expect(locationHtml).not.toMatch(/<iframe|<canvas|leaflet|mapbox|google\.maps/i);
    expect(existsSync(path.join(dist, 'images/map-snapshot.jpg'))).toBe(true);
  });

  it('renders the dedicated business logo even when it differs from the hero', () => {
    const html = indexHtml();
    expect(sampleBusiness.logo?.src).toBe('/images/logo.jpg');
    expect(sampleBusiness.photos[0].src).toBe('/images/hero.jpg');
    expect(sampleBusiness.logo?.src).not.toBe(sampleBusiness.photos[0].src);
    expect(html).toContain(`src="${sampleBusiness.logo!.src}"`);
    expect(html).toContain('alt="Logo Warung Budi"');
    expect(demoBusiness.logo?.src).toBe('/images/logo.jpg');
  });

  it('falls back to the bundled logo when a business has no dedicated logo', () => {
    expect(resolveBusinessLogo({ name: 'Warung Baru', logo: null })).toEqual({
      src: '/images/logo.jpg',
      alt: 'Warung Baru logo',
    });
    expect(resolveBusinessLogo({ name: 'Warung Baru', logo: { src: '/assets/logo.webp' } })).toEqual({
      src: '/assets/logo.webp',
      alt: 'Warung Baru logo',
    });
  });

  it('derives the gallery from media feed posts and Quick Updates from text-only posts', () => {
    const html = indexHtml();
    const galleryStart = html.indexOf('id="gallery-grid"');
    const updatesStart = html.indexOf('id="updates"');
    const galleryHtml = html.slice(galleryStart, updatesStart);
    const updatesHtml = html.slice(updatesStart, html.indexOf('</section>', updatesStart));
    const sampleUpdates = sampleBusiness.updates ?? [];
    const mediaPosts = sampleUpdates.filter((u) => u.media_kind === 'photo' || u.media_kind === 'video');
    const textPosts = sampleUpdates.filter((u) => u.media_kind !== 'photo' && u.media_kind !== 'video');

    expect(mediaPosts).toHaveLength(4);
    expect(textPosts).toHaveLength(3);
    for (const post of mediaPosts) {
      expect(galleryHtml).toContain(post.media_url ?? '');
      expect(updatesHtml).not.toContain(post.body);
    }
    for (const post of textPosts) {
      expect(updatesHtml).toContain(post.body);
      expect(galleryHtml).not.toContain(post.body);
    }
    expect(galleryHtml).toContain('<video');
    expect(html).toContain('View all (4)');
  });

  it('renders about, hours, contact links and footer from data', () => {
    const html = indexHtml();
    expect(html).toContain(sampleBusiness.about);
    expect(html).toContain('Senin');
    expect(html).toContain('08:00 – 17:00');
    expect(html).toContain(sampleBusiness.holiday_note!);
    expect(html).toContain(`href="tel:${sampleBusiness.contact.tel_number!.replace(/[^\d+]/g, '')}"`);
    expect(html).toMatch(new RegExp(`rel="canonical" href="${sampleBusiness.site_url.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}"`));
  });

  it('shows the computed open/closed status and report link in footer (§11)', () => {
    const html = indexHtml();
    expect(html).toMatch(/data-open-status="(open|closed)"/);
    expect(html).toMatch(/Buka sekarang|Tutup/);
    expect(html).toContain('/report');
    expect(html).toContain('Dibuat dengan Lokalaku');
  });

  it('contains no hardcoded demo business copy or seeded chat content', () => {
    const html = indexHtml();
    for (const legacy of [
      'Sore ini batch kedua roti sourdough',
      'Parkir motor',
      'Bawa tumbler sendiri',
      'Rina P.',
      'Halo! Mari kak, cari apa?',
      'Toko Kopi Contoh',
      'Mari kak, cari apa?',
    ]) {
      expect(html).not.toContain(legacy);
    }
  });
});

describe('widget island boot (TASK-WEB-019 AC4)', () => {
  it('loads /widget.js with the BusinessData widget config', () => {
    const html = indexHtml();
    expect(html).toMatch(/<script[^>]+src="\/widget\.js"[^>]+defer/);
    expect(html).toContain('window.__LOKALAKU__');
    expect(html).toContain(`"site_key":"${sampleBusiness.widget!.site_key}"`);
    expect(html).toContain(`"business_id":"${sampleBusiness.widget!.business_id}"`);
    expect(html).toContain(`"api_base":"${sampleBusiness.widget!.api_base}"`);
    expect(html).toContain(`"ws_url":"${sampleBusiness.widget!.ws_url}"`);
    expect(html).toContain('"business_name":"Warung Budi"');
    expect(html).toContain('"realtime_contract":"1"');
  });

  it('has no inline chat drawer, floating chat, or voice-call demo code', () => {
    const html = indexHtml();
    for (const legacy of [
      'id="chat-drawer"',
      'id="floating-chat-popup"',
      'id="voice-call-bar"',
      'openChatDrawer',
      'closeChatDrawer',
      'toggleVoiceCall',
      'sendChatMessage',
      'appendOutgoingMessage',
      'voice-call-bar',
    ]) {
      expect(html).not.toContain(legacy);
    }
  });
});

describe('accessibility', () => {
  it('has a skip link and a labelled main landmark', () => {
    const html = indexHtml();
    expect(html).toContain('href="#main-content"');
    expect(html).toContain('Skip to content');
    expect(html).toContain('id="main-content"');
  });

  it('marks the lightbox as a dialog and labels gallery controls', () => {
    const html = indexHtml();
    expect(html).toMatch(/id="lightbox-modal"[^>]*role="dialog"[^>]*aria-modal="true"/);
    expect(html).toContain('aria-label="Inspect photo 1 from Warung Budi updates"');
    expect(html).toContain('aria-label="Close gallery photo"');
    expect(html).toMatch(/id="updates"[\s\S]*aria-controls="comment-live-1"/);
  });

  it('exposes expanded state for gallery and comment toggles', () => {
    const html = indexHtml();
    expect(html).toMatch(/id="btn-toggle-gallery"[^>]*aria-expanded="false"[^>]*aria-controls="gallery-grid"/);
    expect(html).toContain('aria-controls="comment-live-1"');
    expect(html).toContain('aria-controls="comment-live-2"');
    expect(html).toContain('aria-controls="comment-live-3"');
    expect(html).toContain('aria-label="Write a comment for update 1"');
  });

  it('ships a visible focus ring and reduced-motion rules', () => {
    const dir = path.join(dist, '_astro');
    const css = readdirSync(dir)
      .filter((f) => f.endsWith('.css'))
      .map((f) => readFileSync(path.join(dir, f), 'utf8'))
      .join('\n');
    expect(css).toContain(':focus-visible');
    expect(css).toMatch(/prefers-reduced-motion:\s*reduce/);
  });
});

describe('local assets (no remote CDN, fonts, or icon font)', () => {
  const builtCss = () => {
    const dir = path.join(dist, '_astro');
    return readdirSync(dir)
      .filter((f) => f.endsWith('.css'))
      .map((f) => readFileSync(path.join(dir, f), 'utf8'))
      .join('\n');
  };

  it('ships no remote Tailwind, font, or icon-font requests', () => {
    const html = indexHtml();
    const css = builtCss();
    for (const remote of ['cdn.tailwindcss.com', 'fonts.googleapis.com', 'fonts.gstatic.com', 'cdn.jsdelivr.net']) {
      expect(html).not.toContain(remote);
      expect(css).not.toContain(remote);
    }
    expect(html).not.toContain('material-symbols');
  });

  it('links compiled local CSS and preloads self-hosted fonts', () => {
    const html = indexHtml();
    expect(html).toMatch(/<link[^>]+rel="stylesheet"[^>]+href="\/_astro\/[^"]+\.css"/);
    expect(html).toContain('href="/fonts/instrumentsans-latin.woff2"');
    expect(html).toContain('href="/fonts/wixmadefor-latin.woff2"');
    for (const font of ['instrumentsans-latin.woff2', 'wixmadefor-latin.woff2', 'redhatmono-latin.woff2']) {
      expect(existsSync(path.join(dist, 'fonts', font))).toBe(true);
    }
    const css = builtCss();
    expect(css).toContain('@font-face');
    expect(css).toContain('/fonts/redhatmono-latin.woff2');
  });

  it('renders icons as inline SVG instead of a font', () => {
    const html = indexHtml();
    expect(html).toContain('viewBox="0 -960 960 960"');
    expect(html).toContain('fill="currentColor"');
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

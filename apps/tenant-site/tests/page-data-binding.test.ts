/**
 * TASK-WEB-019 AC1/AC3/AC4/AC6: built pages render from BusinessData, compute
 * open status with the business timezone/hours/holiday note, and conditionally
 * load the widget island only when widget config exists. Uses isolated temp
 * output dirs so builds never race seo.test.ts.
 */
import { execSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { sampleBusiness, type BusinessData } from '../src/data/business.ts';
import { demoBusiness } from '../src/data/demo.ts';
import { buildWidgetConfig } from '../src/lib/widget-config.ts';
import { withAstroBuildLock } from './build-lock.ts';

const root = path.resolve(__dirname, '..');

function makeFixture(overrides: Partial<BusinessData>): BusinessData {
  return {
    ...sampleBusiness,
    slug: 'kedai-uji',
    name: 'Kedai Uji',
    category: 'Kafe',
    description: 'Deskripsi khusus untuk pengujian data binding.',
    about: 'Tentang Kedai Uji dari data kanonik.',
    address: 'Jl. Pengujian No. 7, Bandung',
    lat: -6.91,
    lng: 107.6,
    hours: Array.from({ length: 7 }, (_, day) => ({ day, open: '00:00', close: '24:00' })),
    holiday_note: undefined,
    photos: [
      {
        src: '/images/hero.jpg',
        srcset: '/images/hero.jpg 1200w',
        webp: '/images/hero.jpg',
        alt: 'Foto Kedai Uji',
        width: 1200,
        height: 800,
        is_hero: true,
      },
    ],
    logo: { src: '/images/logo.jpg', alt: 'Logo Kedai Uji' },
    services: [{ name: 'Produk Uji', price_text: 'Rp 9.999', note: 'Catatan produk uji' }],
    quick_answers: [{ q: 'Buka kapan?', a: 'Selalu buka untuk pengujian.' }],
    contact: {
      web_chat: true,
      voice_call: true,
      request_callback: true,
      whatsapp_number: '+62 811-0000-2222',
      tel_number: '+62 811-0000-1111',
    },
    seo: { title: 'Kedai Uji — SEO Khusus', meta_description: 'Meta deskripsi khusus Kedai Uji.' },
    site_url: 'https://kedai-uji.lokalaku.example',
    expected_reply_minutes: 7,
    availability_on: true,
    updates: [
      {
        id: 'u-1',
        author_name: 'Kedai Uji',
        author_handle: 'kedaiuji',
        body: 'Update teks khusus Kedai Uji.',
        media_kind: 'none',
        media_url: null,
        created_at: '2026-12-20T00:00:00Z',
      },
    ],
    widget: undefined,
    ...overrides,
  };
}

function buildFixture(name: string, business: BusinessData): string {
  const dir = mkdtempSync(path.join(tmpdir(), `lokalaku-${name}-`));
  const input = path.join(dir, 'business.input.json');
  const out = path.join(dir, 'dist');
  writeFileSync(input, JSON.stringify(business));
  const env: NodeJS.ProcessEnv = { ...process.env, LOKALAKU_INPUT: input, LOKALAKU_OUT_DIR: out };
  delete env.LOKALAKU_DEMO;
  withAstroBuildLock(() => {
    execSync('npx astro build', { cwd: root, env, stdio: 'pipe' });
  });
  return dir;
}

let openDir: string;
let holidayDir: string;
let openHtml: string;
let holidayHtml: string;
const dirs: string[] = [];

beforeAll(() => {
  openDir = buildFixture('open', makeFixture({}));
  dirs.push(openDir);
  const closed = makeFixture({
    slug: 'kedai-libur',
    name: 'Kedai Libur',
    holiday_note: 'Tutup sementara untuk uji libur nasional.',
    seo: { title: 'Kedai Libur — SEO', meta_description: 'Meta libur.' },
  });
  holidayDir = buildFixture('holiday', closed);
  dirs.push(holidayDir);
  openHtml = readFileSync(path.join(openDir, 'dist', 'index.html'), 'utf8');
  holidayHtml = readFileSync(path.join(holidayDir, 'dist', 'index.html'), 'utf8');
}, 120_000);

afterAll(() => {
  for (const dir of dirs) rmSync(dir, { recursive: true, force: true });
});

describe('TASK-WEB-019 AC1/AC2: BusinessData drives rendered content and SEO', () => {
  it('renders every section from the input fixture without sample data leakage', () => {
    for (const id of [
      'hero',
      'about',
      'gallery',
      'updates',
      'details',
      'location',
    ]) {
      expect(openHtml).toContain(`id="${id}"`);
    }
    for (const expected of [
      'Kedai Uji',
      'Deskripsi khusus untuk pengujian data binding.',
      'Tentang Kedai Uji dari data kanonik.',
      'Jl. Pengujian No. 7, Bandung',
      'Update teks khusus Kedai Uji.',
    ]) {
      expect(openHtml).toContain(expected);
    }
    expect(openHtml).toContain('href="https://wa.me/6281100002222"');
    expect(openHtml).toContain('href="tel:+6281100001111"');
    expect(openHtml).toContain('<title>Kedai Uji — SEO Khusus</title>');
    expect(openHtml).toContain('content="Meta deskripsi khusus Kedai Uji."');
    expect(openHtml).toContain('href="https://kedai-uji.lokalaku.example"');
    expect(openHtml).toContain('"name":"Kedai Uji"');
    expect(openHtml).toContain('"telephone":"+62 811-0000-1111"');
    expect(openHtml).not.toContain('Warung Budi');
    expect(openHtml).not.toContain('Nasi Uduk Komplit');
  });
});

describe('TASK-WEB-019 AC3: open status uses timezone, hours, and holiday_note', () => {
  it('shows Buka sekarang when open at build time', () => {
    expect(openHtml).toContain('data-open-status="open"');
    expect(openHtml).toContain('Buka sekarang');
  });

  it('shows Tutup and the holiday note when holiday_note is set', () => {
    expect(holidayHtml).toContain('data-open-status="closed"');
    expect(holidayHtml).toContain('Tutup');
    expect(holidayHtml).toContain('Tutup sementara untuk uji libur nasional.');
    expect(holidayHtml).not.toContain('data-open-status="open"');
  });
});

describe('TASK-WEB-019 AC4: widget island is conditional', () => {
  it('omits /widget.js, bootstrap config, and inline chat when widget is absent', () => {
    expect(openHtml).not.toContain('/widget.js');
    expect(openHtml).not.toContain('__LOKALAKU__');
    for (const legacy of [
      'id="chat-drawer"',
      'id="floating-chat-popup"',
      'id="voice-call-bar"',
      'openChatDrawer',
      'sendChatMessage',
      'toggleVoiceCall',
    ]) {
      expect(openHtml).not.toContain(legacy);
    }
  });

  it('emits the full widget config from BusinessData when widget exists', () => {
    const cfg = buildWidgetConfig(sampleBusiness);
    expect(cfg).toMatchObject({
      realtime_contract: '1',
      site_key: 'warung-budi',
      business_id: 'a0000000-0000-0000-0000-00000000000a',
      business_name: 'Warung Budi',
      api_base: 'http://127.0.0.1:8080/api/v1',
      ws_url: 'ws://127.0.0.1:8080/api/v1/realtime',
      availability: { on_duty: true, away_message: null },
      status_line: { expected_reply_minutes: 10, source: 'owner_default' },
      chat: { bubble_delay_ms: 4000, lead_capture_after_minutes: 3 },
    });
    expect(cfg?.demo).toBeUndefined();
    expect(buildWidgetConfig(makeFixture({}))).toBeNull();
  });

  it('marks demo config when the fixture opts into demo mode', () => {
    const cfg = buildWidgetConfig(demoBusiness);
    expect(cfg?.demo).toBe(true);
    expect(cfg?.site_key).toBe('demo-lokalaku');
    expect(cfg?.api_base).toContain('.invalid');
  });
});

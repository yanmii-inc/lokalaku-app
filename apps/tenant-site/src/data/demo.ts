import { readFileSync } from 'node:fs';
import { sampleBusiness, type BusinessData } from './business.ts';

/**
 * Clearly synthetic business profile for local demo mode (TASK-WEB-006).
 * Opt-in only via LOKALAKU_DEMO=true|1; never used in normal/production builds.
 */
export const demoBusiness: BusinessData = {
  slug: 'demo-lokalaku',
  name: 'Toko Kopi Contoh (Demo)',
  category: 'Kopi & Camilan (Demo)',
  description: 'Profil bisnis sintetis untuk demo lokal Lokalaku — tidak terhubung ke backend produksi.',
  about:
    'Toko Kopi Contoh adalah bisnis fiktif untuk menguji tampilan situs tenant, jam buka, serta interaksi chat dan callback secara lokal tanpa koneksi jaringan.',
  address: 'Jl. Contoh Raya No. 123, Kota Simulasi',
  lat: -6.2,
  lng: 106.816666,
  timezone: 'Asia/Jakarta',
  hours: [
    { day: 0, open: '09:00', close: '20:00' },
    { day: 1, open: '08:00', close: '21:00' },
    { day: 2, open: '08:00', close: '21:00' },
    { day: 3, open: '08:00', close: '21:00' },
    { day: 4, open: '08:00', close: '21:00' },
    { day: 5, open: '08:00', close: '21:00' },
    { day: 6, open: '09:00', close: '21:00' },
  ],
  holiday_note: 'Mode demo lokal: jadwal dan kontak di halaman ini bersifat sintetis.',
  services: [
    { name: 'Kopi Susu Contoh', price_text: 'Rp 18.000', note: 'Menu demo — espresso + susu segar' },
    { name: 'Roti Bakar Simulasi', price_text: 'Rp 15.000', note: 'Cokelat keju' },
    { name: 'Paket Hemat Demo', price_text: 'Rp 30.000' },
  ],
  photos: [
    {
      src: '/demo-hero.svg',
      srcset: '/demo-hero.svg 1200w',
      webp: '/demo-hero.svg',
      alt: 'Ilustrasi Toko Kopi Contoh (Demo)',
      width: 1200,
      height: 600,
      is_hero: true,
    },
  ],
  logo: { src: '/images/logo.jpg', alt: 'Logo Toko Kopi Contoh (Demo)' },
  quick_answers: [
    { q: 'Apakah ini bisnis sungguhan?', a: 'Bukan — ini adalah profil demo lokal dengan data sintetis.' },
    { q: 'Jam buka demo?', a: 'Senin–Jumat 08.00–21.00, Sabtu–Minggu 09.00–21.00.' },
    { q: 'Apakah pesan chat dikirim ke server?', a: 'Tidak. Semua balasan chat dan permintaan telepon disimulasikan di browser.' },
  ],
  contact: {
    web_chat: true,
    voice_call: true,
    request_callback: true,
    whatsapp_number: '6280000000000',
    tel_number: '+62 800-0000-0000',
  },
  seo: {
    title: 'Toko Kopi Contoh (Demo) — Simulasi Lokalaku',
    meta_description: 'Halaman demo lokal Lokalaku dengan data bisnis sintetis dan widget interaktif tanpa jaringan.',
  },
  site_url: 'https://demo.lokalaku.example',
  expected_reply_minutes: 5,
  widget: {
    api_base: 'https://demo.invalid/functions/v1',
    ws_url: 'wss://demo.invalid/realtime/v1/websocket',
    business_id: '00000000-0000-0000-0000-000000000000',
    site_key: 'demo-lokalaku',
    realtime_contract: '1',
    demo: true,
  },
};

export function isDemoMode(env: Record<string, string | undefined> = process.env): boolean {
  return env.LOKALAKU_DEMO === 'true' || env.LOKALAKU_DEMO === '1';
}

export function getBusinessData(env: Record<string, string | undefined> = process.env): BusinessData {
  if (isDemoMode(env)) return demoBusiness;
  const inputPath = env.LOKALAKU_INPUT;
  if (inputPath) {
    try {
      const parsed = JSON.parse(readFileSync(inputPath, 'utf8')) as BusinessData;
      if (parsed && typeof parsed === 'object' && parsed.slug && parsed.name) return parsed;
    } catch (error) {
      console.warn(`Could not read LOKALAKU_INPUT=${inputPath}; using sample data`, error);
    }
  }
  return sampleBusiness;
}

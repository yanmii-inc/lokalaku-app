/**
 * Business data shape — the single contract between the canonical DB profile
 * (TASK-BACK-001) and the generated site (TASK-WEB-001). The worker writes
 * this as business.input.json; the Astro build renders from it.
 * Source of truth: Rust `/api/v1/public/site/:slug` output, which is written
 * by the worker as `business.input.json`. The shape intentionally stays
 * public so the static template remains independently buildable.
 */
export interface OpeningHour {
  day: number; // 0=Sunday … 6=Saturday
  open: string; // "08:00"
  close: string; // "17:00"
}

export interface ServiceItem {
  name: string;
  price_text?: string; // free-form, never computed (§7 no invented prices)
  note?: string;
}

export interface LogoItem {
  src: string; // processed logo variant
  alt?: string;
  srcset?: string;
  webp?: string;
  width?: number;
  height?: number;
}

export interface PhotoItem {
  src: string; // 1200px variant
  srcset: string; // responsive variants (worker, TASK-WRK-002)
  webp: string;
  alt: string;
  width: number;
  height: number;
  is_hero?: boolean;
}

export interface QuickAnswer {
  q: string;
  a: string;
}

export interface ContactOptions {
  web_chat: boolean; // default on
  voice_call: boolean; // default on, gated by availability at runtime
  request_callback: boolean; // default on
  whatsapp_number?: string; // M002 wiring
  tel_number?: string; // M002 wiring
}

export interface WidgetEndpoints {
  /** Build-time config values the island reads (PRD §5.1 rule 3). */
  api_base: string; // owned Rust API base, e.g. http://127.0.0.1:8080/api/v1
  ws_url: string; // owned Rust Phoenix-compatible realtime endpoint
  business_id: string; // canonical uuid
  site_key: string; // tenant key for edge functions
  realtime_contract: string; // design/01 §10
  demo?: boolean; // opt-in local demo mode (TASK-WEB-006)
}

export interface BusinessData {
  slug: string;
  name: string;
  category: string;
  description: string; // short description
  about: string; // AI-generated + owner-reviewed (§6.4)
  address: string;
  lat: number;
  lng: number;
  timezone: string; // D-13: business timezone
  hours: OpeningHour[];
  holiday_note?: string; // temporary closure notes (§6.2)
  services: ServiceItem[];
  photos: PhotoItem[];
  logo?: LogoItem | null; // dedicated business logo; never derived from hero
  quick_answers: QuickAnswer[]; // §8.4, prefilled from profile
  contact: ContactOptions;
  seo: { title: string; meta_description: string };
  site_url: string; // canonical https://slug.lokalaku.example
  expected_reply_minutes?: number; // honest status line (§8.5)
  availability_on?: boolean;
  widget?: WidgetEndpoints; // absent → site builds with no island (§8.1 zero-JS)
  updates?: FeedUpdate[];
}

export interface FeedUpdate {
  id: string;
  author_name: string;
  author_handle: string;
  body: string;
  media_kind?: 'none' | 'photo' | 'video';
  media_url?: string | null;
  created_at: string;
}

/** Dedicated logo with the static bundled fallback; never derived from hero. */
export function resolveBusinessLogo(business: Pick<BusinessData, 'name' | 'logo'>): LogoItem {
  if (business.logo?.src) {
    return {
      ...business.logo,
      alt: business.logo.alt ?? `${business.name} logo`,
    };
  }
  return { src: '/images/logo.jpg', alt: `${business.name} logo` };
}

/** Build input fixture used by dev, tests, and the worker smoke build. */
export const sampleBusiness: BusinessData = {
  slug: 'warung-budi',
  name: 'Warung Budi',
  category: 'Makanan & Minuman',
  description: 'Masakan rumahan Betawi dengan harga bersahabat sejak 2015.',
  about:
    'Warung Budi menyajikan masakan rumahan Betawi yang dimasak fresh setiap hari. Semua bahan dipilih langsung dari pasar pagi, dan setiap menu dibuat tanpa MSG berlebih.',
  address: 'Jl. Melati No. 12, Depok, Jawa Barat',
  lat: -6.4,
  lng: 106.8,
  timezone: 'Asia/Jakarta',
  hours: [
    { day: 1, open: '08:00', close: '17:00' },
    { day: 2, open: '08:00', close: '17:00' },
    { day: 3, open: '08:00', close: '17:00' },
    { day: 4, open: '08:00', close: '17:00' },
    { day: 5, open: '08:00', close: '17:00' },
    { day: 6, open: '08:00', close: '15:00' },
  ],
  holiday_note: 'Tutup pada hari besar nasional.',
  services: [
    { name: 'Nasi Uduk Komplit', price_text: 'Rp 15.000', note: 'Included ayam goreng + tempe' },
    { name: 'Soto Betawi', price_text: 'Rp 20.000' },
    { name: 'Es Teh Manis', price_text: 'Rp 5.000' },
  ],
  photos: [
    {
      src: '/images/hero.jpg',
      srcset: '/images/hero-480.jpg 480w, /images/hero-800.jpg 800w, /images/hero-1200.jpg 1200w',
      webp: '/images/hero-1200.webp',
      alt: 'Nasi uduk komplit di piring dari Warung Budi',
      width: 1200,
      height: 800,
      is_hero: true,
    },
  ],
  logo: { src: '/images/logo.jpg', alt: 'Logo Warung Budi' },
  quick_answers: [
    { q: 'Buka jam berapa?', a: 'Setiap hari 08.00–17.00 (Sabtu sampai 15.00).' },
    { q: 'Di mana lokasinya?', a: 'Jl. Melati No. 12, Depok — lihat peta di bawah.' },
    { q: 'Bagaimana cara memesan?', a: 'Datang langsung atau kirim pesan lewat chat di halaman ini.' },
    { q: 'Apakah bisa dihubungi sekarang?', a: 'Cek tombol telepon di atas — aktif saat kami siap menerima panggilan.' },
  ],
  contact: {
    web_chat: true,
    voice_call: true,
    request_callback: true,
    tel_number: '+62 812-3456-7890',
  },
  seo: {
    title: 'Warung Budi — Masakan Rumahan Betawi di Depok',
    meta_description:
      'Warung makan Betawi di Depok. Nasi uduk, soto Betawi, buka setiap hari 08.00–17.00. Pesan lewat chat atau telepon.',
  },
  site_url: 'https://warung-budi.lokalaku.example',
  expected_reply_minutes: 10,
  updates: [
    {
      id: 'a0000000-0000-0000-0000-000000000101',
      author_name: 'Warung Budi',
      author_handle: 'warungbudi',
      body: 'Buka lebih awal mulai minggu depan — jam 08.00 WIB. Yuk mampir sebelum berangkat kerja!',
      media_kind: 'none',
      media_url: null,
      created_at: '2026-12-21T03:35:00Z',
    },
    {
      id: 'a0000000-0000-0000-0000-000000000102',
      author_name: 'Warung Budi',
      author_handle: 'warungbudi',
      body: 'Nasi uduk komplit pagi ini baru keluar dandang — masih hangat dan siap disantap.',
      media_kind: 'photo',
      media_url: '/images/hero.jpg',
      created_at: '2026-12-21T02:00:00Z',
    },
    {
      id: 'a0000000-0000-0000-0000-000000000103',
      author_name: 'Warung Budi',
      author_handle: 'warungbudi',
      body: 'Promo bundling soto Betawi + es teh manis sepanjang bulan ini. Tanya langsung di counter ya.',
      media_kind: 'none',
      media_url: null,
      created_at: '2026-12-21T00:00:00Z',
    },
    {
      id: 'a0000000-0000-0000-0000-000000000104',
      author_name: 'Warung Budi',
      author_handle: 'warungbudi',
      body: 'Suasana dapur sore ini — semua bahan dipilih segar dari pasar pagi.',
      media_kind: 'photo',
      media_url: '/images/hero.jpg',
      created_at: '2026-12-20T20:00:00Z',
    },
    {
      id: 'a0000000-0000-0000-0000-000000000105',
      author_name: 'Warung Budi',
      author_handle: 'warungbudi',
      body: 'Menu spesial akhir pekan: soto Betawi dengan daging pilihan.',
      media_kind: 'photo',
      media_url: '/images/hero.jpg',
      created_at: '2026-12-20T14:00:00Z',
    },
    {
      id: 'a0000000-0000-0000-0000-000000000106',
      author_name: 'Warung Budi',
      author_handle: 'warungbudi',
      body: 'Terima kasih untuk semua yang mampir hari ini! Sampai jumpa lagi besok.',
      media_kind: 'none',
      media_url: null,
      created_at: '2026-12-20T09:00:00Z',
    },
    {
      id: 'a0000000-0000-0000-0000-000000000107',
      author_name: 'Warung Budi',
      author_handle: 'warungbudi',
      body: 'Cara cepat kami menyiapkan sambal kacang untuk nasi uduk.',
      media_kind: 'video',
      media_url: '/media/sambal.mp4',
      created_at: '2026-12-19T09:00:00Z',
    },
  ],
  widget: {
    api_base: 'http://127.0.0.1:8080/api/v1',
    ws_url: 'ws://127.0.0.1:8080/api/v1/realtime',
    business_id: 'a0000000-0000-0000-0000-00000000000a',
    site_key: 'warung-budi',
    realtime_contract: '1',
  },
};

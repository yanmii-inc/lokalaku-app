/* ============================================================
   Shared helpers, state, validation
   ============================================================ */
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const eid = k => k.replace('.', '-');
const pad2 = n => String(n).padStart(2, '0');

const ICON = {
  inbox: '<path d="M3 13l2.5-7h13L21 13v6a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1v-6z"/><path d="M3 13h5l1.5 2.5h5L16 13h5"/>',
  chat: '<path d="M4 5h16v11H9l-5 4V5z"/>',
  callback: '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a1 1 0 0 1-1 1A15 15 0 0 1 4 5a1 1 0 0 1 1-1z"/>',
  clock: '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  'check-circle': '<circle cx="12" cy="12" r="9"/><path d="M8 12.5l3 3 5-6"/>',
  alert: '<path d="M12 3l10 18H2L12 3z"/><path d="M12 10v5M12 18h.01"/>',
  'wifi-off': '<path d="M2 8.5a15 15 0 0 1 20 0M5 12a10 10 0 0 1 14 0M8.5 15.5a5 5 0 0 1 7 0M3 3l18 18"/><path d="M12 19h.01"/>',
  back: '<path d="M15 5l-7 7 7 7"/>',
  send: '<path d="M3 11l18-8-8 18-2-8-8-2z"/>',
  mic: '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"/>',
  phone: '<path d="M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a1 1 0 0 1-1 1A15 15 0 0 1 4 5a1 1 0 0 1 1-1z"/>',
  x: '<path d="M6 6l12 12M18 6L6 18"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><path d="M16 4.5a3.5 3.5 0 0 1 0 7M18 14a6.5 6.5 0 0 1 3.5 6"/>',
  mail: '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>',
  moon: '<path d="M20 14.5A8 8 0 0 1 9.5 4 8 8 0 1 0 20 14.5z"/>',
  info: '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
  chev: '<path d="M6 9l6 6 6-6"/>',
  pin: '<path d="M12 21s7-6 7-11a7 7 0 0 0-14 0c0 5 7 11 7 11z"/><circle cx="12" cy="10" r="2.5"/>',
  dot: '<circle cx="12" cy="12" r="4"/>',
  leaf: '<path d="M5 19c0-8 5-13 14-14 0 9-5 14-13 14"/><path d="M5 19c3-5 6-8 10-10"/>',
  arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  play: '<path d="M8 5l11 7-11 7V5z"/>',
  pause: '<path d="M8 5h3v14H8zM14 5h3v14h-3z"/>',
  camera: '<path d="M3 8h4l2-3h6l2 3h4v11H3z"/><circle cx="12" cy="13" r="4"/>',
  video: '<rect x="2.5" y="6" width="13" height="12" rx="2"/><path d="M15.5 10l6-3v10l-6-3"/>',
  image: '<rect x="3" y="4" width="18" height="16" rx="2"/><circle cx="8.5" cy="9.5" r="1.6"/><path d="M3.5 17l5-5 4 4 3-3 5 5"/>',
  link: '<path d="M10.5 13.5a4 4 0 0 0 5.7 0l2.8-2.8a4 4 0 0 0-5.7-5.7l-1.5 1.5"/><path d="M13.5 10.5a4 4 0 0 0-5.7 0l-2.8 2.8a4 4 0 0 0 5.7 5.7l1.5-1.5"/>',
  expand: '<path d="M9 4H4v5M15 4h5v5M15 20h5v-5M9 20H4v-5"/>',
  collapse: '<path d="M4 9h5V4M20 9h-5V4M20 15h-5v5M4 15h5v5"/>',
  map: '<path d="M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2V6z"/><path d="M9 4v14M15 6v14"/>',
  navArrow: '<path d="M3 11l18-8-8 18-2-8-8-2z"/>'
};
const icon = (n, c = '') => `<svg class="od-icon ${c}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false">${ICON[n]}</svg>`;

const tenantOf = () => TENANTS[S.tenant];
const profileFrom = t => ({
  name: t.name,
  kind: t.type,
  desc: t.bio,
  location: t.address || t.location
});

/* ---------- seeded conversations, per tenant ---------- */
function seedItems(key) {
  const c = {
    cempaka: [
      { id: 'c1', type: 'chat', name: 'Dina', age: 38, status: 'unanswered', unread: true, msgs: [{ from: 'cust', text: 'Halo, Sabtu ini pojok baca buka?', ago: 38 }] },
      { id: 'b1', type: 'callback', name: 'Raka', age: 55, status: 'open', phone: '+62 000 0000 0001', reason: 'Mau tanya jadwal kelas menjahit untuk empat orang.', note: '' },
      { id: 'c3', type: 'chat', name: 'Salsa', age: 15, status: 'unanswered', unread: false, msgs: [{ from: 'cust', text: 'Kak, layanan pindai dokumen buka sampai jam berapa?', ago: 22 }, { from: 'cust', text: 'Rencananya mampir sore.', ago: 15 }] },
      { id: 'c2', type: 'chat', name: 'Bima', age: 120, status: 'answered', unread: false, msgs: [{ from: 'cust', text: 'Apakah ruang bisa dipakai untuk pertemuan kecil?', ago: 130 }, { from: 'team', text: 'Bisa, meja panjang dapat dipakai dengan pengaturan sebelumnya.', ago: 120 }] },
      { id: 'b2', type: 'callback', name: 'Maya', age: 300, status: 'handled', phone: '+62 000 0000 0002', reason: 'Menanyakan akses masuk untuk kursi roda.', note: '' }
    ],
    sela: [
      { id: 'c1', type: 'chat', name: 'Dina', age: 38, status: 'unanswered', unread: true, msgs: [{ from: 'cust', text: 'Halo, kelas roda Sabtu masih ada tempat?', ago: 38 }] },
      { id: 'b1', type: 'callback', name: 'Raka', age: 55, status: 'open', phone: '+62 000 0000 0003', reason: 'Mau tanya sewa roda untuk proyek pribadi.', note: '' },
      { id: 'c3', type: 'chat', name: 'Salsa', age: 15, status: 'unanswered', unread: false, msgs: [{ from: 'cust', text: 'Kak, karya yang dibakar kapan bisa diambil?', ago: 22 }, { from: 'cust', text: 'Rencananya mampir akhir bulan.', ago: 15 }] },
      { id: 'c2', type: 'chat', name: 'Bima', age: 120, status: 'answered', unread: false, msgs: [{ from: 'cust', text: 'Apakah pemula bisa ikut lokakarya tangan?', ago: 130 }, { from: 'team', text: 'Bisa, lokakarya tangan terbuka untuk pemula.', ago: 120 }] },
      { id: 'b2', type: 'callback', name: 'Maya', age: 300, status: 'handled', phone: '+62 000 0000 0004', reason: 'Menanyakan pakaian yang perlu dibawa ke kelas.', note: '' }
    ]
  };
  return c[key].map(x => JSON.parse(JSON.stringify(x)));
}

const fresh = () => ({
  role: 'owner', tab: 'inbox', view: 'list', sel: null, filter: 'all', data: 'normal',
  tenant: 'cempaka', contactOpen: true, onDuty: true, showLoc: true, showLinks: true, feedAll: false,
  siteScreen: 'home',
  seq: 0,
  items: seedItems('cempaka'),
  profile: profileFrom(TENANTS.cempaka),
  setup: { open: false, step: 0, publishing: false, published: false, done: false, media: false },
  draft: { reply: '', invite: '' }, draftFor: null,
  cb: { name: '', phone: '', note: '' }, chat: { open: false, focus: false, draft: '', msgs: [], scroll: false, greeted: false },
  errors: {}, summary: null
});
let S = Object.assign(fresh(), {
  surface: 'owner', demo: false, full: false, focus: null, headFocus: false, summaryFocus: false,
  lastKey: null, restoreScroll: null, listScroll: 0
});

const gp = k => {
  const [a, b] = k.split('.');
  return S[a][b];
};
const sp = (k, v) => {
  const [a, b] = k.split('.');
  S[a][b] = v;
};
const byId = id => S.items.find(i => i.id === id);
const profileName = () => esc((S.profile.name || '').trim() || 'Profil tenant');
const slugOf = s => String(s || '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 42) || 'profil-tenant';
const demoUrl = () => `lokalaku.id/${slugOf(S.profile.name || tenantOf().name)}`;
const isStaff = () => S.role === 'staff';

/* ---------- validation ---------- */
const PHONE = (m1, m2) => v => !v.trim() ? m1 : /^\+?[0-9][0-9 ()-]{6,17}$/.test(v.trim()) ? '' : m2;
const V = {
  'profile.name': v => v.trim() ? '' : 'Nama profil wajib diisi. Tulis nama yang dikenal pengunjung.',
  'profile.kind': v => v.trim() ? '' : 'Jenis tenant wajib diisi. Tulis singkat, misalnya ruang warga atau studio keramik.',
  'profile.desc': v => v.trim() ? '' : 'Deskripsi singkat wajib diisi. Satu atau dua kalimat sudah cukup.',
  'draft.reply': v => v.trim() ? '' : 'Tulis balasan sebelum mengirim.',
  'draft.invite': v => v.trim() ? '' : 'Isi nomor HP atau email staf yang ingin diundang.',
  'cb.name': v => v.trim() ? '' : 'Nama wajib diisi supaya pengelola tahu siapa yang dihubungi.',
  'cb.phone': PHONE('Nomor telepon wajib diisi supaya pengelola bisa menghubungi Anda.', 'Nomor telepon belum benar. Gunakan angka, spasi, tanda + atau -, minimal 8 digit.'),
  'chat.draft': v => v.trim() ? '' : 'Tulis pesan sebelum mengirim.'
};
const REQ = ['profile.name', 'profile.kind', 'profile.desc'];

function field({ key, label, type = 'text', required = false, hint = '', rows = 0, enter = '', mode = '' }) {
  const id = 'f-' + eid(key), err = S.errors[key] || '', v = gp(key);
  const d = `${hint ? id + '-h ' : ''}err-${eid(key)}`;
  const common = `id="${id}" data-bind="${key}" data-fid="${id}" ${V[key] ? 'data-validate="1"' : ''} ${enter ? `data-enter="${enter}"` : ''} aria-describedby="${d}" ${err ? 'aria-invalid="true"' : ''}`;
  const ctl = rows ? `<textarea ${common} rows="${rows}">${esc(v)}</textarea>` : `<input ${common} type="${type}" ${mode ? `inputmode="${mode}"` : ''} autocomplete="off" value="${esc(v)}">`;
  return `<div class="field"><label for="${id}">${label} ${required ? '<span class="req">(wajib)</span>' : '<span class="opt-t">(opsional)</span>'}</label>${hint ? `<p class="hint" id="${id}-h">${hint}</p>` : ''}${ctl}<p class="err" id="err-${eid(key)}" ${err ? '' : 'hidden'}>${icon('alert', 'ic-sm')}<span id="err-${eid(key)}-t">${esc(err)}</span></p></div>`;
}
function showErr(k, m) {
  if (m) S.errors[k] = m; else delete S.errors[k];
  const id = eid(k), e = document.getElementById('err-' + id), t = document.getElementById('err-' + id + '-t'), i = document.getElementById('f-' + id);
  if (t) t.textContent = m || '';
  if (e) e.hidden = !m;
  if (i) { if (m) i.setAttribute('aria-invalid', 'true'); else i.removeAttribute('aria-invalid'); }
}
function validate(keys) { return keys.filter(k => { const m = V[k](gp(k)); showErr(k, m); return !!m; }); }
function summaryInner(keys) {
  return `<strong>Periksa ${keys.length} isian:</strong><ul>${keys.map(k => `<li><a href="#f-${eid(k)}" data-act="goto-field" data-id="f-${eid(k)}">${esc(S.errors[k])}</a></li>`).join('')}</ul>`;
}
function summaryHtml() {
  return S.summary && S.summary.length ? `<div class="summary" id="summary" role="alert" tabindex="-1">${summaryInner(S.summary)}</div>` : '';
}

const chip = (ic, t, k) => `<span class="chip chip-${k}">${icon(ic, 'ic-sm')}<span>${t}</span></span>`;
const age = m => m < 1 ? '<1 mnt' : m < 60 ? `${m} mnt` : m < 1440 ? `${Math.floor(m / 60)} j${m % 60 ? ` ${m % 60} mnt` : ''}` : `${Math.floor(m / 1440)} hari`;
const ago = m => m < 1 ? 'baru saja' : `${age(m)} lalu`;
const needs = i => i.type === 'chat' ? i.status === 'unanswered' : i.status === 'open';

const skeleton = t => `<div role="status" aria-busy="true"><p class="sample-note">${t}</p>${[1, 2, 3, 4].map(() => `<div class="sk-row" aria-hidden="true"><span class="sk" style="width:40%"></span><span class="sk" style="width:70%"></span><span class="sk" style="width:55%"></span></div>`).join('')}</div>`;
const errorBlock = (t, p) => `<div class="state" role="alert">${icon('alert', 'ic-xl')}<h2>${t}</h2><p>${p}</p><button class="btn" data-act="retry" data-fid="retry">Coba lagi</button></div>`;
const offlineBanner = t => `<p class="banner" role="status">${icon('wifi-off', 'ic-sm')}<span>${t}</span></p>`;
const skeletonLines = () => `<div role="status" aria-busy="true"><p class="hint">Memuat…</p><span class="sk" style="width:80%;margin-top:8px"></span><span class="sk" style="width:60%;margin-top:8px"></span><span class="sk" style="width:70%;margin-top:8px"></span></div>`;

let tt;
function toast(m) {
  const el = S.surface === 'owner' ? $('#app-toast') : $('#site-toast');
  el.textContent = m;
  el.hidden = false;
  clearTimeout(tt);
  tt = setTimeout(() => { el.hidden = true; }, 7000);
}
let lt;
function live(m) {
  const el = $('#live');
  el.textContent = '';
  clearTimeout(lt);
  lt = setTimeout(() => { el.textContent = m; }, 60);
}

const reducedMotion = () => matchMedia('(prefers-reduced-motion: reduce)').matches;

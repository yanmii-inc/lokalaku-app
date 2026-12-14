/* ============================================================
   Owner / staff app (inbox, chat, callback, team, readiness)
   ============================================================ */
const FLAB = { all: 'Semua', chat: 'Chat', callback: 'Telepon balik' };

function chips(it) {
  if (it.type === 'chat') {
    let h = '';
    if (it.unread) h += chip('mail', 'Belum dibaca', 'ink');
    h += it.status === 'unanswered' ? chip('clock', 'Belum dibalas', 'warn') : chip('check', 'Sudah dibalas', 'ok');
    return h;
  }
  return it.status === 'open' ? chip('clock', 'Belum ditangani', 'warn') : chip('check', 'Selesai', 'ok');
}
function rowHtml(it) {
  const last = it.type === 'chat' ? (it.msgs[it.msgs.length - 1] || { text: '' }).text : it.reason;
  const st = it.type === 'chat' ? (it.status === 'unanswered' ? 'belum dibalas' : 'sudah dibalas') + (it.unread ? ', belum dibaca' : '') : (it.status === 'open' ? 'belum ditangani' : 'selesai');
  const call = it.type === 'callback', lbl = `${call ? 'Telepon balik' : 'Chat'} dari ${it.name}, ${st}, ${age(it.age)}`;
  return `<li><button class="q-row" data-need="${needs(it) ? 1 : 0}" data-act="open-item" data-id="${it.id}" data-fid="item-${it.id}" aria-label="${esc(lbl)}"><span class="tic ${call ? 'tic-call' : 'tic-chat'}">${icon(call ? 'callback' : 'chat')}</span><span class="q-main">
    <span class="od-row"><span class="ty od-fill">${call ? 'Telepon balik' : 'Chat'}</span><span class="age">${icon('clock', 'ic-sm')}<span>${age(it.age)}</span></span></span>
    <span class="nm od-truncate">${esc(it.name)}${it.fromSite ? ' (dari situs)' : ''}</span>
    <span class="pv od-truncate">${esc(last)}</span>
    <span class="od-cluster">${chips(it)}</span></span></button></li>`;
}
function dutySwitch(fid) {
  return `<button class="switch" role="switch" aria-checked="${S.onDuty}" aria-labelledby="duty-l duty-v" data-act="duty" data-fid="${fid}"><span class="track" aria-hidden="true"><span class="thumb"></span></span><span id="duty-v">${S.onDuty ? 'Bertugas' : 'Tidak bertugas'}</span></button>`;
}
function navHtml() {
  const tabs = [['inbox', 'inbox', 'Kotak masuk']];
  if (!isStaff()) tabs.push(['ready', 'list', 'Kesiapan']);
  tabs.push(['team', 'users', 'Tim']);
  return `<nav class="nav" aria-label="Navigasi utama">${tabs.map(([k, ic, l]) => `<button data-act="nav" data-tab="${k}" data-fid="nav-${k}" ${S.tab === k ? 'aria-current="page"' : ''}>${icon(ic)}<span>${l}</span></button>`).join('')}</nav>`;
}
const screen = (h, b, f) => `<div class="od-screen"><header>${h}</header><div class="od-scroll body">${b}</div><footer>${f || ''}</footer></div>`;
const allItems = () => S.data === 'empty' ? [] : S.items;
const countOpen = t => allItems().filter(i => needs(i) && (t === 'all' || i.type === t)).length;

function brandLine() {
  return `<div class="brandline">${tenantMark(S.tenant, 32, true)}<span class="brand-name">${profileName()} · data demo</span></div>`;
}

function viewInbox() {
  const head = `<div class="app-head">
    ${brandLine()}
    <h1 tabindex="-1">Kotak masuk</h1>
    <div class="status2">
      <div class="od-stat"><span class="lbl">Status kontak</span><span class="pill ${S.contactOpen ? '' : 'closed'}">${icon(S.contactOpen ? 'chat' : 'clock', 'ic-sm')}<span>${S.contactOpen ? 'Menerima pesan' : 'Pesan dijeda'}</span></span></div>
      <div class="od-stat"><span class="lbl" id="duty-l">Ketersediaan tim</span>${dutySwitch('duty')}</div>
    </div>
    <div class="seg" role="group" aria-label="Filter kotak masuk">${['all', 'chat', 'callback'].map(f => `<button data-act="filter" data-f="${f}" data-fid="flt-${f}" aria-pressed="${S.filter === f}">${S.filter === f ? icon('check', 'ic-sm') : ''}<span>${FLAB[f]}</span><span class="cnt">${countOpen(f)}</span></button>`).join('')}</div></div>`;
  let b = '';
  if (S.data === 'loading') b = skeleton('Memuat kotak masuk…');
  else if (S.data === 'error') b = errorBlock('Kotak masuk gagal dimuat', 'Coba lagi sebentar. Ini simulasi galat jaringan; tidak ada data yang hilang.');
  else {
    const items = allItems();
    if (S.data === 'offline') b += offlineBanner('Offline. Menampilkan data tersimpan yang mungkin sudah lama. Balas dan tandai selesai dimatikan sampai online.');
    if (!items.length) {
      b += `<div class="state">${emptyArt(S.tenant)}<h2>Belum ada pekerjaan masuk</h2><p>Chat dan permintaan telepon balik dari situs akan muncul di sini.</p>${isStaff() ? '<p>Tunggu pesan baru dari pengunjung.</p>' : '<button class="btn" data-act="nav" data-tab="ready" data-fid="go-ready">Lihat kesiapan profil</button>'}</div>`;
    } else {
      const f = items.filter(i => S.filter === 'all' || i.type === S.filter);
      const act = f.filter(needs).sort((a, c) => c.age - a.age), done = f.filter(i => !needs(i)).sort((a, c) => a.age - c.age);
      b += `<p class="sample-note">${icon('info', 'ic-sm')}<span>Data demo: percakapan fiktif untuk ${esc(tenantOf().shortName)}.</span></p>`;
      if (!f.length) b += `<div class="state">${emptyArt(S.tenant)}<h2>Tidak ada ${FLAB[S.filter].toLowerCase()}</h2><p>Belum ada item jenis ini.</p><button class="btn" data-act="filter" data-f="all" data-fid="flt-all2">Lihat semua</button></div>`;
      else {
        b += `<h2 class="sec">Perlu tindakan <span>(${act.length})</span></h2>`;
        b += act.length ? `<ul>${act.map(rowHtml).join('')}</ul>` : `<p class="sample-note">${icon('check-circle', 'ic-sm')}<span>Semua sudah ditangani.</span></p>`;
        if (done.length) b += `<h2 class="sec">Sudah ditangani <span>(${done.length})</span></h2><ul>${done.map(rowHtml).join('')}</ul>`;
      }
    }
  }
  return screen(head, b, navHtml());
}

const backBtn = () => `<button class="btn btn-quiet" data-act="back" data-fid="back" style="justify-self:start;padding-left:0">${icon('back', 'ic-lg')}<span>Kotak masuk</span></button>`;
function viewChat() {
  const it = byId(S.sel);
  const head = `<div class="app-head">${backBtn()}<div class="od-stat"><h1 tabindex="-1" class="od-truncate">${esc(it.name)}</h1><span class="od-cluster">${chip('chat', 'Chat', 'sky')}${chips(it)}</span></div></div>`;
  let b; const off = S.data === 'offline';
  if (S.data === 'loading') b = skeleton('Memuat percakapan…');
  else if (S.data === 'error') b = errorBlock('Percakapan gagal dimuat', 'Balasan yang sedang Anda tulis tetap tersimpan. Coba lagi.');
  else b = (off ? offlineBanner('Offline. Menampilkan percakapan tersimpan. Pengiriman balasan dimatikan.') : '') + `<ol class="thread" role="log" aria-label="Percakapan">${it.msgs.map(m => `<li class="msg ${m.from === 'team' ? 'team' : 'cust'}"><span class="who">${m.from === 'team' ? 'Tim' : esc(it.name)}</span><span>${esc(m.text)}</span><span class="when">${ago(m.ago)}</span></li>`).join('')}</ol>`;
  const blocked = off || S.data === 'loading' || S.data === 'error';
  const foot = `<div class="composer">${field({ key: 'draft.reply', label: 'Balasan', required: true, rows: 2 })}
    ${blocked ? `<p class="hint">${off ? 'Perlu koneksi untuk membalas. Isian Anda tetap tersimpan.' : 'Muat ulang percakapan sebelum membalas.'}</p>` : ''}
    <button class="btn btn-primary" data-act="send-reply" ${blocked ? 'disabled' : ''}>${icon('send', 'ic-sm')}<span>Kirim balasan (simulasi)</span></button>
    <p class="hint">Simulasi: balasan tidak dikirim ke pengunjung.</p></div>`;
  return screen(head, b, foot);
}
function viewCallback() {
  const it = byId(S.sel), off = S.data === 'offline', blocked = off || S.data === 'loading' || S.data === 'error';
  const head = `<div class="app-head">${backBtn()}<div class="od-stat"><h1 tabindex="-1" class="od-truncate">${esc(it.name)}</h1><span class="od-cluster">${chip('callback', 'Telepon balik', 'coral')}${chips(it)}</span></div></div>`;
  let b;
  if (S.data === 'loading') b = skeleton('Memuat permintaan…');
  else if (S.data === 'error') b = errorBlock('Permintaan gagal dimuat', 'Coba lagi. Tidak ada data yang hilang.');
  else b = (off ? offlineBanner('Offline. Menampilkan data tersimpan. Menandai selesai dimatikan.') : '') + `<dl class="dl">
    <div><dt>Nomor telepon</dt><dd>${esc(it.phone)}<p class="hint">Nomor demo, bukan nomor nyata. Tidak ada panggilan yang dilakukan.</p></dd></div>
    <div><dt>Diminta</dt><dd>${ago(it.age)}</dd></div>
    <div><dt>Keperluan</dt><dd>${esc(it.reason)}</dd></div>
    ${it.fromSite ? '<div><dt>Sumber</dt><dd>Simulasi dari situs profil</dd></div>' : ''}</dl>
    <div class="pad"><p class="hint">Membuka dialer tidak menandai permintaan selesai. Tandai selesai hanya setelah Anda benar-benar menghubungi pengunjung.</p></div>`;
  let foot;
  if (it.status === 'handled') foot = `<div class="actions"><p class="val">${icon('check-circle', 'ic-sm')}<span>Selesai (simulasi)</span></p><button class="btn" data-act="reopen" data-fid="reopen" ${blocked ? 'disabled' : ''}>Buka kembali</button></div>`;
  else foot = `<div class="actions"><button class="btn" data-act="dialer" data-fid="dialer" ${blocked ? 'disabled' : ''}>${icon('callback', 'ic-sm')}<span>Buka dialer (simulasi)</span></button><button class="btn btn-primary" data-act="ask-handled" data-fid="handled" ${blocked ? 'disabled' : ''}>${icon('check', 'ic-sm')}<span>Tandai selesai</span></button>${blocked ? '<p class="hint">Aksi dimatikan: perlu data yang termuat dan koneksi.</p>' : ''}</div>`;
  return screen(head, b, foot);
}

/* ---------- share link (simulated) ---------- */
function shareCardHtml() {
  return `<div class="share-card">
    <p class="share-eyebrow">Tautan profil · demo</p>
    <p class="share-url">${esc(demoUrl())}</p>
    <p class="hint">Alamat contoh. Tautan ini tidak mengarah ke situs nyata dan tidak dapat dibuka.</p>
    <div class="share-actions">
      <button class="btn" data-act="copy-link" data-fid="copy-link">${icon('link', 'ic-sm')}<span>Salin tautan</span></button>
      <button class="btn" data-act="share-open" data-fid="share-open">${icon('send', 'ic-sm')}<span>Bagikan</span></button>
    </div>
  </div>`;
}

/* ---------- readiness ---------- */
function photoPosts() { return tenantOf().posts.filter(p => p.type === 'photo'); }
function videoPosts() { return tenantOf().posts.filter(p => p.type === 'video'); }
function readiness() {
  const p = S.profile, t = tenantOf(), f = x => !!String(p[x] || '').trim();
  const photos = photoPosts().length;
  return [
    { id: 'id', step: 0, t: 'Identitas dan bio', s: 'Nama, jenis, dan deskripsi singkat', st: f('name') && f('kind') && f('desc') ? 'ready' : 'todo' },
    { id: 'md', step: 1, t: 'Foto dan teks alternatif', s: `Banner dan ${photos} foto catatan, semua berlabel ilustratif`, st: S.setup.media ? 'ready' : 'review' },
    { id: 'loc', step: 2, t: 'Lokasi dan tautan', s: 'Detail opsional yang bisa disembunyikan', st: (S.showLoc && f('location')) || (S.showLinks && t.links && t.links.length) ? 'ready' : 'optional' },
    { id: 'fd', step: 3, t: 'Catatan', s: 'Satu feed kronologis, eksplorasi prototipe', st: 'explore' }
  ];
}
const stChip = s => s === 'ready' ? chip('check', 'Siap', 'ok') : s === 'todo' ? chip('clock', 'Perlu diisi', 'warn') : s === 'review' ? chip('info', 'Perlu ditinjau', 'warn') : s === 'explore' ? chip('info', 'Eksplorasi', 'sky') : chip('info', 'Opsional', 'sky');
function viewReady() {
  const rs = readiness(), okN = rs.filter(r => r.st === 'ready').length, fin = firstTodo() === 4;
  const head = `<div class="app-head">${brandLine()}<h1 tabindex="-1">Kesiapan profil</h1>
    <div class="od-stat"><span class="val">${okN} dari ${rs.length} bagian siap</span><span class="bar" aria-hidden="true"><span style="width:${okN / rs.length * 100}%"></span></span></div></div>`;
  let b;
  if (S.data === 'loading') b = skeleton('Memuat kesiapan…');
  else if (S.data === 'error') b = errorBlock('Kesiapan gagal dimuat', 'Coba lagi. Isian Anda tersimpan di prototipe ini.');
  else {
    b = (S.data === 'offline' ? offlineBanner('Offline. Isian tersimpan lokal di prototipe; meninjau simulasi terbit memerlukan koneksi.') : '') +
      `<ul>${rs.map(r => {
        const act = r.st === 'explore' ? 'view-site' : r.st === 'review' ? 'review-media' : 'setup-go';
        return `<li class="rd-row"><div><strong>${r.t}</strong><p>${r.s}</p></div><button class="btn" data-act="${act}" ${act === 'setup-go' ? `data-step="${r.step}"` : ''} data-fid="rd-${r.id}">${r.st === 'ready' ? 'Ubah' : r.st === 'review' ? 'Tinjau' : r.st === 'explore' ? 'Lihat' : 'Isi'}</button><div class="st">${stChip(r.st)}</div></li>`;
      }).join('')}</ul>
      <div class="pad">${S.setup.published ? `<p class="val">${icon('check-circle', 'ic-sm')}<span>Siap terbit (simulasi)</span></p><p class="hint">Tidak ada situs yang benar-benar dipublikasikan.</p>${shareCardHtml()}` : ''}
      <button class="btn btn-primary" data-act="setup-continue" data-fid="rd-main">${fin ? 'Tinjau dan terbitkan (simulasi)' : 'Lanjutkan penyiapan'}</button></div>`;
  }
  return screen(head, b, navHtml());
}
function viewTeam() {
  const head = `<div class="app-head">${brandLine()}<h1 tabindex="-1">Tim</h1></div>`;
  const b = `<div class="pad">
    <div class="od-stat"><span class="lbl" id="duty-l">Ketersediaan tim</span>${dutySwitch('duty2')}<p class="hint">Menandai Anda bisa dihubungi. Tidak mengubah status kontak (saat ini: ${S.contactOpen ? 'menerima pesan' : 'pesan dijeda'}).</p></div>
    <div class="od-stat"><span class="lbl">Situs menampilkan</span><span class="pill team ${S.onDuty ? '' : 'off'}">${icon(S.onDuty ? 'check-circle' : 'clock', 'ic-sm')}<span>${S.onDuty ? 'Tim bertugas' : 'Tim tidak bertugas'}</span></span></div></div>
    <h2 class="sec">Anggota</h2>
    <ul><li class="rd-row"><div><strong>Anda</strong><p>${isStaff() ? 'Staf' : 'Pemilik'}</p></div><span class="chip chip-ok">${icon('check', 'ic-sm')}<span>Aktif</span></span></li></ul>
    <div class="pad">${isStaff()
      ? `<button class="btn" disabled>Undang staf</button><p class="hint">Hanya pemilik yang dapat mengundang staf.</p>`
      : `<button class="btn" data-act="invite-open" data-fid="invite">Undang staf (simulasi)</button>`}</div>`;
  return screen(head, b, navHtml());
}

/* ---------- setup ---------- */
const STEPS = [
  { t: 'Identitas profil', keys: ['profile.name', 'profile.kind', 'profile.desc'] },
  { t: 'Foto banner', keys: [] },
  { t: 'Lokasi & tautan', keys: [] },
  { t: 'Catatan', keys: [] },
  { t: 'Tinjau dan terbitkan', keys: [] }
];
function detailChecks() {
  return `<fieldset class="parts"><legend>Detail opsional di profil</legend>
    <label class="check part-check"><input type="checkbox" data-opt="loc" ${S.showLoc ? 'checked' : ''}><span><strong>Lokasi</strong><span class="part-desc">Kota atau daerah, dengan catatan bahwa alamat lengkap dibagikan lewat pesan.</span></span></label>
    <label class="check part-check"><input type="checkbox" data-opt="links" ${S.showLinks ? 'checked' : ''}><span><strong>Tautan</strong><span class="part-desc">Contoh tautan. Di prototipe, tautan tidak membuka halaman apa pun.</span></span></label>
  </fieldset>
  <div class="explore-note">${icon('info', 'ic-sm')}<span><strong>Cakupan prototipe.</strong> Profil memuat hero dengan detail tenant, panel pesan, galeri foto/video, pembaruan singkat, serta peta, jam layanan, dan kontak opsional.</span></div>`;
}
function bannerReviewHtml() {
  const t = tenantOf(), ph = PHOTOS[t.banner], n = photoPosts().length;
  return `<div class="brand-block">
    <div class="banner-prev"><img src="${ph.src}" alt="${esc(ph.alt)}" style="width:100%;height:auto;border-radius:12px" decoding="async"></div>
    <p class="hint">Foto banner adalah stok berlisensi: ${esc(ph.title)} oleh ${esc(ph.credit)} (${esc(ph.license)}). Di profil, foto diberi label ilustratif dan bukan foto tenant.</p>
    <button class="btn" data-act="review-media" data-fid="review-media-step">${icon('image', 'ic-sm')}<span>Tinjau ${n + 1} teks alternatif foto</span></button>
    <p class="hint">Dalam alur nyata, pemilik meninjau setiap deskripsi sebelum terbit. Ini simulasi; tidak ada media yang diunggah.</p>
  </div>`;
}
function postsSummaryHtml() {
  const t = tenantOf(), photos = photoPosts().length, videos = videoPosts().length;
  return `<div class="brand-block">
    <div class="od-stat"><span class="lbl">Isi feed</span><span class="val">${t.posts.length} catatan · ${photos} foto · ${videos} video</span></div>
    <ul class="dl" style="padding:0">${t.posts.map(p => `<li style="display:grid;gap:2px"><strong style="font-size:var(--fs-sm)">${fmtDate(p.date).long}</strong><span class="hint">${p.type === 'text' ? 'Catatan teks' : p.type === 'photo' ? 'Catatan foto' : 'Video eksplorasi'}${p.caption ? ` · ${esc(p.caption)}` : ''}</span></li>`).join('')}</ul>
  </div>
  <div class="explore-note">${icon('info', 'ic-sm')}<span><strong>Batas prototipe.</strong> Feed catatan dan video adalah eksplorasi desain, belum kemampuan MVP yang disetujui di PRD. Konten di sini tidak menunjukkan fitur yang sudah dikirim.</span></div>`;
}
function stepFields(n) {
  if (n === 0) return field({ key: 'profile.name', label: 'Nama profil', required: true, enter: 'setup-next' }) +
    field({ key: 'profile.kind', label: 'Jenis tenant', required: true, hint: 'Tulis singkat, misalnya ruang warga, studio keramik, atau koperasi.', enter: 'setup-next' }) +
    field({ key: 'profile.desc', label: 'Bio singkat', required: true, rows: 3, hint: 'Satu atau dua kalimat. Muncul langsung di bawah nama.' });
  if (n === 1) return bannerReviewHtml();
  if (n === 2) return field({ key: 'profile.location', label: 'Lokasi', hint: 'Opsional. Contoh: Cempaka, Bandung. Kosongkan jika lokasi tidak ingin ditampilkan.' }) +
    detailChecks() + `<p class="hint">Chat dan telepon balik tetap menjadi cara utama. Kontak dari profil masuk ke Kotak masuk aplikasi ini sebagai simulasi.</p>`;
  if (n === 3) return postsSummaryHtml();
  return '';
}
function reviewHtml() {
  const p = S.profile, t = tenantOf(), ph = PHOTOS[t.banner];
  const photos = photoPosts().length, videos = videoPosts().length;
  const g = [
    [0, 'Identitas', [['Nama', p.name, 'profile.name'], ['Jenis', p.kind, 'profile.kind'], ['Bio', p.desc, 'profile.desc']]],
    [1, 'Foto banner', [['Foto', `${ph.title} · ${ph.credit} · ${ph.license}`], ['Label di profil', 'Foto ilustratif, bukan foto tenant'], ['Teks alternatif', S.setup.media ? 'Sudah ditinjau' : 'Belum ditinjau']]],
    [2, 'Lokasi & tautan', [['Lokasi', S.showLoc ? p.location : 'Disembunyikan'], ['Tautan', S.showLinks && t.links.length ? t.links.map(l => l.label).join(', ') : 'Disembunyikan']]],
    [3, 'Catatan', [['Jumlah', `${t.posts.length} catatan`], ['Media', `${photos} foto · ${videos} video eksplorasi`]]]
  ];
  return g.map(([s, ttl, rows]) => `<section class="rev"><div class="od-row"><h2 class="od-fill">${ttl}</h2><button class="btn btn-quiet" data-act="setup-edit" data-step="${s}" data-fid="ed-${s}">Ubah</button></div><dl class="dl" style="padding:0">${rows.map(([l, v, k]) => `<div><dt>${l}</dt><dd style="white-space:pre-line">${String(v || '').trim() ? esc(v) : (k ? `<span class="val" style="color:var(--error)">${icon('alert', 'ic-sm')}<span>Belum diisi</span></span>` : '<span class="hint">Kosong</span>')}</dd></div>`).join('')}</dl></section>`).join('');
}
const missing = () => REQ.filter(k => V[k](gp(k)));
function viewSetup() {
  const st = S.setup;
  if (st.done) {
    return screen(`<div class="app-head"><h1 tabindex="-1">Simulasi selesai</h1></div>`,
      `<div class="pad"><div class="state">${emptyArt(S.tenant)}<h2>Simulasi terbit selesai</h2><p>Tidak ada situs yang dipublikasikan dan tidak ada data yang dikirim. Tampilan situs di prototipe ini kini memakai isian Anda.</p></div>${shareCardHtml()}</div>`,
      `<div class="actions"><button class="btn btn-primary" data-act="finish-setup" data-fid="finish">Buka kotak masuk</button><button class="btn" data-act="view-site">Lihat tampilan situs</button></div>`);
  }
  const n = st.step, last = n === 4;
  const head = `<div class="app-head"><div class="head-row"><p class="eyebrow od-fill">Langkah ${n + 1} dari 5</p><button class="btn btn-quiet" data-act="setup-close" data-fid="sclose">${icon('x', 'ic-sm')}<span>Tutup</span></button></div>
    <h1 tabindex="-1">${STEPS[n].t}</h1><span class="bar" aria-hidden="true"><span style="width:${(n + 1) / 5 * 100}%"></span></span></div>`;
  let b;
  if (last) {
    const miss = missing();
    const review = !st.media;
    b = `${reviewHtml()}<div class="pad"><p class="hint">Ini simulasi: menerbitkan tidak mempublikasikan apa pun dan tidak mengirim data.</p>${miss.length ? `<p class="err" role="status">${icon('alert', 'ic-sm')}<span>Belum bisa terbit: ${miss.length} isian wajib kosong atau salah. Pilih Ubah pada bagian terkait.</span></p>` : ''}${review ? `<div class="summary" role="status"><strong>Tinjau teks alternatif foto</strong><p>Banner dan foto catatan belum ditinjau pemilik. Ini langkah wajib sebelum simulasi terbit.</p><button class="btn" data-act="review-media" data-fid="review-from-setup">Tinjau foto</button></div>` : ''}${S.data === 'offline' ? `<p class="err" role="status">${icon('wifi-off', 'ic-sm')}<span>Offline: simulasi terbit perlu koneksi.</span></p>` : ''}</div>`;
  } else b = `<div class="pad">${summaryHtml()}<div class="form">${stepFields(n)}</div></div>`;
  const dis = last && (missing().length || S.data === 'offline' || st.publishing || !st.media);
  const foot = `<div class="actions">${last
    ? `<button class="btn btn-primary" data-act="publish-ask" data-fid="publish" ${dis ? 'disabled' : ''} ${st.publishing ? 'aria-busy="true"' : ''}>${st.publishing ? 'Memproses simulasi…' : 'Terbitkan (simulasi)'}</button><button class="btn" data-act="view-site">Lihat pratinjau situs</button>`
    : `<button class="btn btn-primary" data-act="setup-next" data-fid="snext">Lanjut</button>`}
    ${n > 0 ? `<button class="btn" data-act="setup-prev" data-fid="sprev">Kembali</button>` : ''}</div>`;
  return screen(head, b, foot);
}

/* ---------- owner render ---------- */
function appBody() {
  if (S.setup.open) return viewSetup();
  if (S.view === 'chat') return viewChat();
  if (S.view === 'callback') return viewCallback();
  if (S.tab === 'ready' && !isStaff()) return viewReady();
  if (S.tab === 'team') return viewTeam();
  return viewInbox();
}
const viewKey = () => S.setup.open ? 'setup' + S.setup.step + S.setup.done : S.view === 'list' ? S.tab : S.view + S.sel;
const curScroll = () => ($('#app .od-scroll') || {}).scrollTop || 0;
function renderApp() {
  const root = $('#app'), ae = document.activeElement, prev = ae && root.contains(ae) ? ae.dataset.fid : null;
  const key = viewKey(), ps = curScroll(), same = key === S.lastKey;
  root.innerHTML = appBody();
  const sc = $('.od-scroll', root);
  if (sc) sc.scrollTop = S.restoreScroll != null ? S.restoreScroll : same ? ps : 0;
  S.restoreScroll = null; S.lastKey = key;
  let el = null;
  if (S.focus) el = $(`[data-fid="${S.focus}"]`, root);
  if (!el && S.headFocus) el = $('h1', root);
  if (!el && prev) el = $(`[data-fid="${prev}"]`, root);
  S.focus = null; S.headFocus = false;
  if (el) el.focus({ preventScroll: true });
  if (S.summaryFocus) { const s = $('#summary', root); if (s) s.focus(); S.summaryFocus = false; }
}
function firstTodo() {
  const r = readiness().find(x => x.st === 'todo');
  return r ? r.step : 4;
}

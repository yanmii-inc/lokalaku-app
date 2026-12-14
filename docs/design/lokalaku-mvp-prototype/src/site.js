/* ============================================================
   Public tenant landing profile:
   - Desktop: sticky full-height left chat + wide right landing
   - Hero: parallax auto-collapsing banner with bottom-left logo & overlay details
   - Split (3:2): photo/video gallery grid left + compact text updates right
   - Dedicated sub-screens ("Lihat semua") + Map, hours, contacts & links below
   ============================================================ */
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const MONTHS_LONG = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
function fmtDate(iso) {
  const d = new Date(iso + 'T00:00:00');
  return { day: String(d.getDate()), month: MONTHS[d.getMonth()], year: String(d.getFullYear()), long: `${d.getDate()} ${MONTHS_LONG[d.getMonth()]} ${d.getFullYear()}`, dt: iso };
}
const photoOf = post => PHOTOS[post.photo];
const nameOf = t => (S.profile.name || t.name).trim() || t.name;
const kindOf = t => (S.profile.kind || t.type).trim() || t.type;
const bioOf = t => (S.profile.desc || t.bio).trim();
const addrOf = t => (S.showLoc ? (S.profile.location || t.address || t.location || '').trim() : '');

function mediaItems() {
  const t = tenantOf();
  return t.posts.filter(p => p.type === 'photo' || p.type === 'video').map(p => {
    if (p.type === 'photo') {
      const ph = PHOTOS[p.photo];
      return {
        id: p.id, type: 'photo', date: p.date,
        title: p.caption || 'Foto catatan', caption: p.caption || '',
        desc: p.body.join(' '), alt: ph.alt, src: ph.src, w: ph.w, h: ph.h,
        credit: ph.credit, license: ph.license, licenseUrl: ph.licenseUrl,
        source: ph.source, photoTitle: ph.title
      };
    }
    return {
      id: p.id, type: 'video', date: p.date,
      title: p.title || 'Studi gerak', caption: p.caption || '',
      desc: p.body.join(' ')
    };
  });
}

function postAsk(p) {
  const d = fmtDate(p.date).long;
  return p.type === 'video'
    ? `Halo, saya ingin bertanya soal video "${p.title}" (${d}).`
    : `Halo, saya ingin bertanya soal pembaruan ${d}.`;
}

function topBar() {
  return `<header class="site-top">
    <div class="site-top-in">
      <div class="site-brand">${lokalakuMark(24)}<span class="site-wordmark">Lokalaku</span><span class="site-brand-note">profil tenant</span></div>
    </div>
  </header>`;
}

function heroHtml(t, off) {
  const ph = PHOTOS[t.banner];
  const name = nameOf(t), kind = kindOf(t), bio = bioOf(t), addr = addrOf(t);
  const contactLine = off ? 'Perlu koneksi' : !S.contactOpen ? 'Pesan dijeda' : 'Menerima pesan';
  return `<header class="site-hero" aria-labelledby="site-name" style="--hero-p:0">
    <img class="site-hero-img" src="${ph.src}" alt="${esc(ph.alt)}" width="${ph.w}" height="${ph.h}" fetchpriority="high" decoding="async">
    <div class="site-hero-scrim" aria-hidden="true"></div>
    <span class="tag-illustrative hero-tag">Foto ilustratif</span>
    <div class="site-hero-content">
      <div class="hero-logo">${tenantMark(S.tenant, 76)}</div>
      <div class="hero-details">
        <div class="hero-meta-row">
          <span class="hero-kind">${esc(kind)}</span>
          <span class="hero-status" data-off="${!S.contactOpen || off}">${contactLine}</span>
        </div>
        <h1 class="hero-name" id="site-name" tabindex="-1">${esc(name)}</h1>
        <div class="hero-extra">
          ${bio ? `<p class="hero-bio">${esc(bio)}</p>` : ''}
          ${addr ? `<p class="hero-addr">${icon('pin', 'ic-sm')}<span>${esc(addr)}</span></p>` : ''}
        </div>
      </div>
    </div>
  </header>`;
}

function mediaTileHtml(p, full = false) {
  if (p.type === 'photo') {
    const ph = photoOf(p);
    return `<figure class="gal-item">
      <button class="media-tile" data-act="lb-open" data-id="${p.id}" data-fid="media-${p.id}" aria-label="Buka foto: ${esc(p.caption)}. Foto ilustratif, bukan foto tenant.">
        <img src="${ph.src}" alt="${esc(ph.alt)}" width="${ph.w}" height="${ph.h}" loading="lazy" decoding="async">
        <span class="media-badge">Foto ilustratif</span>
        <span class="media-zoom" aria-hidden="true">${icon('image', 'ic-sm')}</span>
      </button>
      ${full ? `<figcaption class="media-cap"><span class="media-cap-text">${esc(p.caption)}</span><span class="fig-credit">${esc(ph.credit)} · ${esc(ph.license)}</span></figcaption>` : ''}
    </figure>`;
  }
  return `<figure class="gal-item">
    <button class="media-tile media-tile-video" data-act="lb-open" data-id="${p.id}" data-fid="media-${p.id}" aria-label="Buka video: ${esc(p.title)}. Studi gerak eksplorasi.">
      <span class="motion-poster">${motionPoster()}</span>
      <span class="play-badge" aria-hidden="true">${icon('play', 'ic-sm')}</span>
      <span class="media-badge media-badge-dark">Video</span>
    </button>
    ${full ? `<figcaption class="media-cap"><span class="media-cap-text">${esc(p.caption)}</span></figcaption>` : ''}
  </figure>`;
}

function galleryPreviewHtml(t) {
  const items = S.data === 'empty' ? [] : t.posts.filter(p => p.type === 'photo' || p.type === 'video');
  const preview = items.slice(0, 4);
  if (!preview.length) {
    return `<section class="gallery-panel" aria-label="Galeri foto dan video">
      <div class="panel-empty">
        <span class="panel-empty-icon" aria-hidden="true">${icon('image', 'ic-md')}</span>
        <p>Belum ada foto atau video di galeri.</p>
      </div>
    </section>`;
  }
  return `<section class="gallery-panel" aria-label="Galeri foto dan video">
    <div class="gal-grid">${preview.map(p => mediaTileHtml(p, false)).join('')}</div>
    <div class="panel-foot">
      <button class="btn-link-more" data-act="site-screen" data-screen="gallery" data-fid="gal-all">
        <span>Lihat semua</span>${icon('arrow', 'ic-sm')}
      </button>
    </div>
  </section>`;
}

function updateRowHtml(p, canContact) {
  const d = fmtDate(p.date);
  return `<article class="update-item">
    <div class="update-head">
      <time class="update-date" datetime="${d.dt}">${d.long}</time>
      <button class="post-ask" data-act="ask" data-ask="${esc(postAsk(p))}" data-fid="ask-${p.id}" aria-label="Tanya soal pembaruan ${d.long} lewat pesan" title="Tanya lewat pesan" ${canContact ? '' : 'disabled'}>${icon('chat', 'ic-sm')}</button>
    </div>
    <div class="update-body">${p.body.map(x => `<p>${esc(x)}</p>`).join('')}</div>
  </article>`;
}

function updatesPreviewHtml(t, canContact) {
  const items = S.data === 'empty' ? [] : t.posts.filter(p => p.type === 'text');
  const preview = items.slice(0, 3);
  if (!preview.length) {
    return `<section class="updates-panel" aria-label="Pembaruan singkat">
      <div class="panel-empty">
        <span class="panel-empty-icon" aria-hidden="true">${icon('leaf', 'ic-md')}</span>
        <p>Belum ada pembaruan teks dari pengelola.</p>
      </div>
    </section>`;
  }
  return `<section class="updates-panel" aria-label="Pembaruan singkat">
    <div class="updates-list">${preview.map(p => updateRowHtml(p, canContact)).join('')}</div>
    <div class="panel-foot">
      <button class="btn-link-more" data-act="site-screen" data-screen="updates" data-fid="upd-all">
        <span>Lihat semua</span>${icon('arrow', 'ic-sm')}
      </button>
    </div>
  </section>`;
}

function schematicMapSvg(areaLabel) {
  return `<svg class="map-art" viewBox="0 0 420 180" role="img" aria-label="Ilustrasi peta area ${esc(areaLabel)}" focusable="false">
    <rect width="420" height="180" fill="var(--surface-wash)"/>
    <path d="M0 44h420M0 118h420M86 0v180M250 0v180M355 0v180" stroke="var(--surface-card)" stroke-width="10"/>
    <path d="M-10 156c120-26 240-18 440-62" stroke="var(--accent-sage-border)" stroke-width="14" fill="none" opacity=".65"/>
    <rect x="104" y="56" width="130" height="50" rx="8" fill="var(--accent-sage-wash)" opacity=".8"/>
    <circle cx="210" cy="84" r="18" fill="var(--accent-sage)" opacity=".18"/>
    <path d="M210 62a14 14 0 0 0-14 14c0 10.5 14 24 14 24s14-13.5 14-24a14 14 0 0 0-14-14z" fill="var(--accent-sage)"/>
    <circle cx="210" cy="76" r="5" fill="var(--surface-card)"/>
  </svg>`;
}

function placeInfoHtml(t, canContact) {
  const addr = addrOf(t);
  const hours = Array.isArray(t.hours) ? t.hours : [];
  const c = t.contacts || {};
  const hasContacts = Boolean(c.phone || c.whatsapp || c.email);
  const links = S.showLinks && Array.isArray(t.links) ? t.links : [];

  const mapCard = addr ? `<article class="info-card map-card">
    <div class="map-frame">${schematicMapSvg(addr)}</div>
    <div class="info-card-body">
      <p class="info-title">${icon('pin', 'ic-sm')}<span>${esc(addr)}</span></p>
      ${t.locationNote ? `<p class="info-sub">${esc(t.locationNote)}</p>` : ''}
      <div class="info-actions">
        <button class="btn-soft-pill" data-act="dir-demo" data-fid="dir-demo">${icon('navArrow', 'ic-sm')}<span>Petunjuk arah</span></button>
      </div>
    </div>
  </article>` : '';

  const hoursHtml = hours.length ? `<div class="info-group">
    <h3 class="info-label">Jam layanan</h3>
    <dl class="hours-list">${hours.map(h => `<div><dt>${esc(h.days)}</dt><dd>${esc(h.time)}</dd></div>`).join('')}</dl>
  </div>` : '';

  const contactItems = [];
  if (c.whatsapp) contactItems.push(`<button class="contact-row" data-act="contact-demo" data-msg="Simulasi: WhatsApp ${esc(c.whatsapp)} tidak membuka pesan nyata." data-fid="c-wa">${icon('chat', 'ic-sm')}<span><strong>WhatsApp</strong><span>${esc(c.whatsapp)}</span></span></button>`);
  if (c.phone) contactItems.push(`<button class="contact-row" data-act="contact-demo" data-msg="Simulasi: nomor ${esc(c.phone)} adalah contoh, bukan nomor nyata." data-fid="c-tel">${icon('phone', 'ic-sm')}<span><strong>Telepon</strong><span>${esc(c.phone)}</span></span></button>`);
  if (c.email) contactItems.push(`<button class="contact-row" data-act="contact-demo" data-msg="Simulasi: email ${esc(c.email)} adalah alamat contoh." data-fid="c-mail">${icon('mail', 'ic-sm')}<span><strong>Email</strong><span>${esc(c.email)}</span></span></button>`);

  const contactsHtml = hasContacts ? `<div class="info-group">
    <div class="info-group-head">
      <h3 class="info-label">Kontak</h3>
      <button class="link-quiet" data-act="cb-open" data-fid="site-cb" ${canContact ? '' : 'disabled'}>Minta dihubungi</button>
    </div>
    <div class="contact-rows">${contactItems.join('')}</div>
  </div>` : '';

  const linksBlock = links.length ? `<div class="info-group">
    <h3 class="info-label">Media sosial &amp; tautan</h3>
    <div class="identity-links">${links.map((l, i) => `<button class="link-chip" data-act="link-demo" data-fid="link-${i}">${icon('link', 'ic-sm')}<span>${esc(l.label)}</span>${l.note ? `<span class="link-note">${esc(l.note)}</span>` : ''}</button>`).join('')}</div>
  </div>` : '';

  if (!mapCard && !hoursHtml && !contactsHtml && !linksBlock) return '';

  return `<section class="place-info" aria-label="Lokasi, jam layanan, dan kontak">
    ${mapCard}
    ${(hoursHtml || contactsHtml || linksBlock) ? `<article class="info-card details-card">${hoursHtml}${contactsHtml}${linksBlock}</article>` : ''}
  </section>`;
}

function galleryScreenHtml(t) {
  const items = S.data === 'empty' ? [] : t.posts.filter(p => p.type === 'photo' || p.type === 'video');
  return `<div class="sub-screen">
    <div class="sub-head">
      <button class="btn-soft-pill" data-act="site-screen" data-screen="home" data-fid="sub-back">${icon('back', 'ic-sm')}<span>Kembali</span></button>
      <h1 tabindex="-1">Galeri</h1>
    </div>
    ${items.length
      ? `<div class="gal-grid-full">${items.map(p => mediaTileHtml(p, true)).join('')}</div>`
      : `<div class="panel-empty"><span class="panel-empty-icon" aria-hidden="true">${icon('image', 'ic-md')}</span><p>Belum ada foto atau video di galeri.</p></div>`}
  </div>`;
}

function updatesScreenHtml(t, canContact) {
  const items = S.data === 'empty' ? [] : t.posts.filter(p => p.type === 'text');
  return `<div class="sub-screen">
    <div class="sub-head">
      <button class="btn-soft-pill" data-act="site-screen" data-screen="home" data-fid="sub-back">${icon('back', 'ic-sm')}<span>Kembali</span></button>
      <h1 tabindex="-1">Pembaruan</h1>
    </div>
    ${items.length
      ? `<div class="updates-list-full">${items.map(p => updateRowHtml(p, canContact)).join('')}</div>`
      : `<div class="panel-empty"><span class="panel-empty-icon" aria-hidden="true">${icon('leaf', 'ic-md')}</span><p>Belum ada pembaruan teks.</p></div>`}
  </div>`;
}

function creditsHtml() {
  const rows = Object.entries(PHOTOS).map(([, ph]) => `<li>
    <span class="credit-title">${esc(ph.title)}</span>
    <span class="credit-meta">${esc(ph.credit)} · <a href="${ph.licenseUrl}" target="_blank" rel="noopener noreferrer">${esc(ph.license)}</a> · <a href="${ph.source}" target="_blank" rel="noopener noreferrer">Wikimedia Commons</a></span>
  </li>`).join('');
  return `<details class="credits">
    <summary>Kredit foto</summary>
    <p class="credits-intro">Kredit dan lisensi setiap foto di halaman ini.</p>
    <ul class="credit-list">${rows}</ul>
  </details>`;
}

function footerHtml(t) {
  return `<footer class="site-footer">
    <div class="footer-grid">
      <div class="footer-brand">${lokalakuMark(26)}<div><p>Lokalaku</p><span>Profil tenant</span></div></div>
      <div class="footer-main">
        <p class="footer-note">${esc(t.footerNote)}</p>
        ${creditsHtml()}
      </div>
    </div>
  </footer>`;
}

function renderSite() {
  const root = $('#site');
  const t = tenantOf();
  const off = S.data === 'offline', ld = S.data === 'loading', er = S.data === 'error';
  const canContact = S.contactOpen && !off && !ld;

  if (ld) {
    root.innerHTML = `<div class="site-landing">
      <aside class="profile-aside" aria-label="Percakapan"><div class="aside-skel" aria-hidden="true"><span class="sk" style="width:70%"></span><span class="sk" style="width:90%"></span><span class="sk" style="width:55%"></span></div></aside>
      <div class="landing-main">
        ${topBar()}
        <main class="landing-body site-skel" role="status" aria-busy="true">
          <p class="sample-note">Memuat profil tenant…</p>
          <span class="sk banner-sk"></span>
          <div class="updates-split"><span class="sk post-sk"></span><span class="sk post-sk"></span></div>
        </main>
      </div>
    </div>`;
    return;
  }

  const banners = [];
  if (off) banners.push(offlineBanner('Anda offline. Menampilkan isi tersimpan. Chat dan permintaan dihubungi tersedia lagi saat online.'));
  if (!S.contactOpen) banners.push(`<p class="banner" role="status">${icon('clock', 'ic-sm')}<span>Pengelola sedang menjeda pesan. Chat dan permintaan dihubungi dimatikan sementara.</span></p>`);
  if (er) banners.push(`<div class="site-alert" role="alert">${icon('alert', 'ic-sm')}<span><strong>Sebagian isi gagal dimuat.</strong> Menampilkan versi tersimpan.</span><button class="btn" data-act="site-retry" data-fid="site-retry">Coba lagi</button></div>`);

  /* chat satu layar (desktop expand): profil disembunyikan */
  if (S.chat.focus && matchMedia('(min-width: 981px)').matches) {
    root.innerHTML = `${topBar()}
      <div class="site-shell site-body">
        ${banners.length ? `<div class="site-banners">${banners.join('')}</div>` : ''}
        <div class="chat-screen" id="chat-screen"></div>
      </div>`;
    if (typeof mountChat === 'function') mountChat();
    return;
  }

  let bodyHtml;
  if (S.siteScreen === 'gallery') {
    bodyHtml = `<div class="landing-body">${galleryScreenHtml(t)}</div>`;
  } else if (S.siteScreen === 'updates') {
    bodyHtml = `<div class="landing-body">${updatesScreenHtml(t, canContact)}</div>`;
  } else {
    bodyHtml = `${heroHtml(t, off)}
      <div class="mobile-chat-slot" id="chat-mobile-dock"></div>
      <div class="landing-body">
        <div class="updates-split">
          ${galleryPreviewHtml(t)}
          ${updatesPreviewHtml(t, canContact)}
        </div>
        ${placeInfoHtml(t, canContact)}
      </div>`;
  }

  root.innerHTML = `<div class="site-landing">
    <aside class="profile-aside" aria-label="Percakapan"><div id="chat-dock"></div></aside>
    <div class="landing-main" id="site-main">
      ${topBar()}
      ${banners.length ? `<div class="site-banners">${banners.join('')}</div>` : ''}
      <main>${bodyHtml}</main>
      ${footerHtml(t)}
    </div>
  </div>`;

  if (typeof mountChat === 'function') mountChat();
  if (typeof updateHeroParallax === 'function') updateHeroParallax();
}

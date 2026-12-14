/* ============================================================
   Chat card, callback, media viewer, controls, events, boot
   ============================================================ */
let CHAT_CARD = document.getElementById('chat-card');
let CHAT_MOVING = false;
const chatDesktop = () => matchMedia('(min-width: 981px)').matches;
const chatQuery = sel => CHAT_CARD ? CHAT_CARD.querySelector(sel) : null;

function legacyCopy(txt) {
  const ta = document.createElement('textarea');
  ta.value = txt;
  ta.setAttribute('readonly', '');
  ta.style.cssText = 'position:fixed;top:-1000px;left:0;opacity:0';
  document.body.appendChild(ta);
  ta.select();
  let ok = false;
  try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
  document.body.removeChild(ta);
  return ok;
}
function copyText(txt) {
  if (navigator.clipboard && navigator.clipboard.writeText) {
    return navigator.clipboard.writeText(txt).then(() => true, () => legacyCopy(txt));
  }
  return Promise.resolve(legacyCopy(txt));
}

function syncControls() {
  $$('[data-ctl="tenant"]').forEach(r => { r.checked = r.value === S.tenant; });
  $$('[data-ctl="role"]').forEach(r => { r.checked = r.value === S.role; });
  $$('[data-ctl="data"]').forEach(r => { r.checked = r.value === S.data; });
  $$('[data-ctl="contact"]').forEach(r => { r.checked = (r.value === 'open') === S.contactOpen; });
  $$('[data-opt]').forEach(c => { c.checked = c.dataset.opt === 'loc' ? S.showLoc : S.showLinks; });
  $('#demo-panel').hidden = !S.demo;
  $('#demo-toggle').setAttribute('aria-expanded', String(S.demo));
  $('#full-toggle').setAttribute('aria-pressed', String(S.full));
}

/* ---------- tanpa bingkai pratinjau ---------- */
/* Hanya presentasi: bingkai ponsel dan chrome prototipe disembunyikan.
   Mode layar penuh peramban tidak diminta. */
let GREET_TIMER = null;
let HERO_RAF = 0;
function scheduleGreeting() {
  if (GREET_TIMER) { clearTimeout(GREET_TIMER); GREET_TIMER = null; }
  if (S.surface !== 'site' || S.chat.greeted || S.chat.msgs.length) return;
  GREET_TIMER = setTimeout(() => {
    GREET_TIMER = null;
    S.chat.greeted = true;
    if (S.surface === 'site') syncChat();
  }, 2000);
}
function updateHeroParallax() {
  HERO_RAF = 0;
  const hero = $('.site-hero');
  if (!hero) return;
  if (!chatDesktop() || matchMedia('(prefers-reduced-motion: reduce)').matches) {
    hero.style.setProperty('--hero-p', '0');
    return;
  }
  const p = Math.min(1, Math.max(0, window.scrollY / 260));
  hero.style.setProperty('--hero-p', p.toFixed(3));
}
function queueHeroParallax() {
  if (!HERO_RAF && S.surface === 'site') HERO_RAF = requestAnimationFrame(updateHeroParallax);
}

function setFull(on) {
  S.full = on;
  document.body.classList.toggle('is-full', on);
  document.documentElement.style.setProperty('--chrome-h', ($('#topbar').offsetHeight || 0) + 'px');
  syncControls();
  if (S.chat.focus) mountChat();
  queueHeroParallax();
  if (on) {
    live('Bingkai pratinjau disembunyikan. Konten memakai lebar jendela.');
  } else {
    const b = $('#full-toggle');
    if (b) b.focus({ preventScroll: true });
    live('Bingkai pratinjau kembali.');
  }
}

function render() { renderApp(); renderSite(); syncChat(); }
function setData(v) {
  S.data = v;
  if (v === 'empty' && S.view !== 'list') S.view = 'list';
  syncControls(); render();
}
function setSurface(s) {
  if (s === 'owner' && (S.chat.open || S.chat.focus)) closeChat(true);
  S.surface = s;
  document.body.classList.toggle('surface-site', s === 'site');
  $('#owner-view').hidden = s !== 'owner';
  $('#site-view').hidden = s !== 'site';
  $$('.tab').forEach(b => { const on = b.dataset.surface === s; b.setAttribute('aria-selected', String(on)); b.tabIndex = on ? 0 : -1; });
  $('#app-toast').hidden = true;
  $('#site-toast').hidden = true;
  if (s === 'site') {
    renderSite();
    scheduleGreeting();
    updateHeroParallax();
  }
  window.scrollTo({ top: 0, behavior: 'auto' });
}

/* ---------- chat card ---------- */
function mountChat() {
  if (!CHAT_CARD) return;
  const dlg = $('#chat-panel');
  if (chatDesktop()) {
    const target = (S.chat.focus && $('#chat-screen')) || $('#chat-dock');
    if (dlg.open) { CHAT_MOVING = true; dlg.close(); }
    if (target && CHAT_CARD.parentElement !== target) target.appendChild(CHAT_CARD);
    if (target && target.id === 'chat-screen') {
      const top = Math.round(target.getBoundingClientRect().top);
      target.style.setProperty('--chat-fit', Math.max(220, top + 16) + 'px');
    }
  } else if (S.chat.focus) {
    if (CHAT_CARD.parentElement !== dlg) dlg.appendChild(CHAT_CARD);
    dlg.classList.add('chat-focus');
    if (!dlg.open) dlg.show();
  } else {
    const dock = $('#chat-mobile-dock') || $('#chat-dock');
    if (dlg.open) { CHAT_MOVING = true; dlg.close(); }
    dlg.classList.remove('chat-focus');
    if (dock && CHAT_CARD.parentElement !== dock) dock.appendChild(CHAT_CARD);
  }
}

/* ---------- chat helpers ---------- */
const keeperOf = () => {
  const t = tenantOf();
  return t.keeper || { name: nameOf(t), role: 'Pengelola' };
};
const clockDur = s => `${Math.floor(s / 60)}:${pad2(s % 60)}`;
const WAVE = [8, 14, 20, 11, 17, 9, 15, 22, 12, 18, 10, 16, 13, 7];
const sysLine = text => `<li class="chat-sys">${esc(text)}</li>`;

function bubbleHtml(m) {
  const voice = typeof m.voice === 'number';
  const body = voice
    ? `<span class="voice-bubble"><span class="voice-play">${icon('play', 'ic-sm')}</span><span class="voice-wave" aria-hidden="true">${WAVE.map(h => `<i style="height:${h}px"></i>`).join('')}</span><span class="voice-dur">${clockDur(m.voice)}</span></span><span class="msg-when">Pesan suara</span>`
    : `<span class="msg-text">${esc(m.text)}</span><span class="msg-when">Terkirim</span>`;
  return `<li class="chat-msg me"><div class="bubble">${body}</div></li>`;
}

function threadHtml(t, off, paused) {
  const k = keeperOf();
  let h = `<li class="chat-day">Hari ini</li>`;
  if (S.chat.greeted || S.chat.msgs.length) {
    h += `<li class="chat-msg team"><span class="msg-avatar">${tenantMark(S.tenant, 28, true)}</span><div class="bubble"><span class="msg-who">${esc(k.name)}<span class="msg-role"> · ${esc(k.role)}</span></span><span class="msg-text">${esc(t.greeting)}</span><span class="msg-when">Baru saja</span></div></li>`;
  } else {
    h += `<li class="chat-msg team chat-typing-ind"><span class="msg-avatar">${tenantMark(S.tenant, 28, true)}</span><div class="bubble"><span class="msg-who">${esc(k.name)}</span><span class="typing-dots" role="status" aria-label="${esc(k.name)} sedang menyiapkan sapaan"><i></i><i></i><i></i></span></div></li>`;
  }
  if (!S.onDuty) h += sysLine('Tim sedang tidak bertugas. Pesan dibalas saat tim kembali bertugas.');
  if (paused) h += sysLine('Pengelola sedang tidak menerima pesan.');
  if (off) h += sysLine('Anda sedang offline.');
  return h + S.chat.msgs.map(bubbleHtml).join('');
}
function initCbFields() {
  $('#cb-fields').innerHTML = field({ key: 'cb.name', label: 'Nama', required: true, enter: 'cb-send' }) +
    field({ key: 'cb.phone', label: 'Nomor telepon', type: 'tel', mode: 'tel', required: true, hint: 'Pengelola akan menghubungi nomor ini.', enter: 'cb-send' }) +
    field({ key: 'cb.note', label: 'Keperluan', rows: 2 });
}
function syncChat() {
  if (!CHAT_CARD) return;
  const t = tenantOf(), k = keeperOf(), name = nameOf(t);
  const off = S.data === 'offline', ld = S.data === 'loading', paused = !S.contactOpen;
  const blocked = off || ld || paused;
  CHAT_CARD.dataset.typing = String(Boolean(S.chat.draft.trim()));
  CHAT_CARD.dataset.screen = String(Boolean(S.chat.focus));
  const logo = chatQuery('#chat-logo'); if (logo) logo.innerHTML = tenantMark(S.tenant, 34, true);
  const title = chatQuery('#chat-title'); if (title) title.textContent = k.name;
  const sub = chatQuery('#chat-sub');
  if (sub) sub.textContent = name;
  const log = chatQuery('#chat-log');
  if (log) {
    log.innerHTML = threadHtml(t, off, paused);
    const body = chatQuery('#chat-body');
    if (body) body.scrollTop = body.scrollHeight;
  }
  const ta = chatQuery('#f-chat-draft');
  if (ta) {
    ta.disabled = blocked;
    if (document.activeElement !== ta && ta.value !== S.chat.draft) ta.value = S.chat.draft;
  }
  const send = chatQuery('#chat-send'); if (send) send.disabled = blocked;
  const mic = chatQuery('#chat-voice-btn'); if (mic) mic.disabled = blocked;
  const call = chatQuery('[data-act="chat-call"]'); if (call) call.disabled = blocked;
  const note = chatQuery('#chat-note');
  if (note) note.textContent = off ? 'Offline: pesan tidak bisa dikirim sampai online.' : ld ? 'Profil masih dimuat. Tunggu sebentar.' : paused ? 'Pengelola sedang tidak menerima pesan.' : '';
  const promptsEl = chatQuery('#chat-prompts');
  if (promptsEl) {
    const list = !blocked && (S.chat.greeted || S.chat.msgs.length) && !S.chat.msgs.length && Array.isArray(t.prompts) ? t.prompts : [];
    promptsEl.hidden = !list.length;
    promptsEl.innerHTML = list.map(q => `<button type="button" class="chat-prompt" data-act="chat-prompt" data-prompt="${esc(q)}">${esc(q)}</button>`).join('');
  }
  const fb = chatQuery('[data-act="chat-focus"]');
  if (fb) {
    fb.setAttribute('aria-pressed', String(S.chat.focus));
    fb.setAttribute('aria-label', S.chat.focus ? 'Kembali ke profil' : 'Buka chat satu layar');
    fb.setAttribute('title', S.chat.focus ? 'Kembali ke profil' : 'Buka chat satu layar');
    fb.innerHTML = icon(S.chat.focus ? 'collapse' : 'expand', 'ic-lg');
  }
}
function openChat(prefill, trigger) {
  if (typeof prefill === 'string' && prefill) { S.chat.draft = prefill; delete S.errors['chat.draft']; }
  if (trigger) S.chat.trigger = trigger;
  S.chat.open = true;
  mountChat();
  syncChat();
  if (!S.chat.focus && !chatDesktop() && CHAT_CARD) CHAT_CARD.scrollIntoView({ behavior: 'smooth', block: 'nearest' });
  const ta = chatQuery('#f-chat-draft');
  if (ta && !ta.disabled) { ta.focus(); ta.setSelectionRange(ta.value.length, ta.value.length); }
  else { const ttl = chatQuery('#chat-title'); if (ttl) ttl.focus(); }
}
function closeChat(noFocus) {
  const wasScreen = S.chat.focus;
  S.chat.open = false;
  S.chat.focus = false;
  recStop();
  const dlg = $('#chat-panel');
  if (dlg.open) dlg.close();
  dlg.classList.remove('chat-focus');
  if (chatDesktop()) {
    if (wasScreen) renderSite();
    mountChat();
  }
  syncChat();
  if (noFocus) return;
  const b = S.chat.trigger && $(`[data-fid="${S.chat.trigger}"]`);
  if (b) b.focus();
  else {
    const fallback = $('[data-fid="top-chat"]') || $('#f-chat-draft');
    if (fallback) fallback.focus();
  }
}
function chatSend() {
  if (S.data === 'offline') { toast('Offline: pesan tidak bisa dikirim.'); return; }
  if (S.data === 'loading') { toast('Profil masih dimuat. Coba lagi sebentar.'); return; }
  if (!S.contactOpen) { toast('Pengelola sedang tidak menerima pesan.'); return; }
  const text = S.chat.draft.trim();
  if (!text) return;
  S.chat.draft = '';
  delete S.errors['chat.draft'];
  const ta = chatQuery('#f-chat-draft'); if (ta) ta.value = '';
  pushSiteMessage({ text });
  if (ta && !ta.disabled) ta.focus();
}
function pushSiteMessage(m) {
  if (GREET_TIMER) { clearTimeout(GREET_TIMER); GREET_TIMER = null; }
  S.chat.greeted = true;
  S.chat.msgs.push(m);
  let it = byId('site-chat');
  if (!it) {
    it = { id: 'site-chat', type: 'chat', name: 'Pengunjung situs', age: 0, status: 'unanswered', unread: true, msgs: [], fromSite: true };
    S.items.push(it);
  }
  if (it.status === 'answered') it.age = 0;
  it.msgs.push({ from: 'cust', text: typeof m.voice === 'number' ? `Pesan suara · ${clockDur(m.voice)}` : m.text, ago: 0 });
  it.status = 'unanswered'; it.unread = true;
  syncChat(); renderApp();
  toast('Pesan terkirim.');
  live('Pesan terkirim. Buka tampilan pemilik untuk melihatnya di Kotak masuk.');
}

/* ---------- voice note (simulation) ---------- */
const REC = { secs: 0, timer: null };
function recPaint() {
  const el = chatQuery('#chat-rec-time');
  if (el) el.textContent = clockDur(REC.secs);
}
function recStart() {
  if (REC.timer) return;
  if (S.data === 'offline') { toast('Offline: pesan suara tidak bisa direkam.'); return; }
  if (!S.contactOpen) { toast('Pengelola sedang tidak menerima pesan.'); return; }
  REC.secs = 0; recPaint();
  const bar = chatQuery('#chat-voice-bar'), row = chatQuery('.chat-compose-row');
  if (bar) bar.hidden = false;
  if (row) row.hidden = true;
  REC.timer = setInterval(() => { REC.secs++; recPaint(); }, 1000);
  live('Merekam pesan suara. Tekan kirim atau batal.');
}
function recStop() {
  if (REC.timer) clearInterval(REC.timer);
  REC.timer = null;
  const bar = chatQuery('#chat-voice-bar'), row = chatQuery('.chat-compose-row');
  if (bar) bar.hidden = true;
  if (row) row.hidden = false;
}
function recSend() {
  const secs = Math.max(1, REC.secs);
  recStop();
  pushSiteMessage({ voice: secs });
  const ta = chatQuery('#f-chat-draft'); if (ta && !ta.disabled) ta.focus();
}

/* ---------- chat satu layar (bukan modal) ---------- */
function setChatScreen(on) {
  S.chat.focus = on;
  S.chat.open = true;
  const dlg = $('#chat-panel');
  if (chatDesktop()) {
    renderSite();
    mountChat();
    syncChat();
    window.scrollTo({ top: 0, behavior: 'auto' });
  } else {
    dlg.classList.toggle('chat-focus', on);
    if (!on && dlg.open) { CHAT_MOVING = true; dlg.close(); }
    mountChat();
    syncChat();
  }
  if (on) {
    const ta = chatQuery('#f-chat-draft');
    if (ta && !ta.disabled) ta.focus({ preventScroll: true });
    else { const ttl = chatQuery('#chat-title'); if (ttl) ttl.focus({ preventScroll: true }); }
    live('Chat dibuka satu layar. Profil disembunyikan. Tekan Escape untuk kembali.');
  } else {
    const b = $('[data-fid="chat-focus"]') || $('[data-fid="top-chat"]');
    if (b) b.focus({ preventScroll: true });
    live('Kembali ke profil.');
  }
}

/* ---------- callback ---------- */
function cbOpen() {
  if (S.data === 'offline') { toast('Offline: permintaan tidak bisa dikirim.'); return; }
  if (!S.contactOpen) { toast('Pengelola sedang tidak menerima pesan.'); return; }
  ['cb.name', 'cb.phone', 'cb.note'].forEach(k => delete S.errors[k]);
  initCbFields();
  $('#cb-summary').hidden = true; $('#cb-fail').hidden = true; $('#cb-form').hidden = false; $('#cb-success').hidden = true;
  $('#cb-dialog').showModal();
  $('#f-cb-name').focus();
}
function cbSend() {
  const bad = validate(['cb.name', 'cb.phone']), sm = $('#cb-summary');
  if (bad.length) { sm.innerHTML = summaryInner(bad); sm.hidden = false; sm.focus(); return; }
  sm.hidden = true;
  const fl = $('#cb-fail'); fl.hidden = true;
  const fail = m => { fl.innerHTML = `<strong>Permintaan belum terkirim</strong><p>${m}</p>`; fl.hidden = false; fl.focus(); };
  if (S.data === 'offline') { fail('Anda sedang offline. Isian Anda tetap tersimpan. Coba lagi saat online.'); return; }
  if (!S.contactOpen) { fail('Pengelola sedang tidak menerima pesan. Isian Anda tetap tersimpan.'); return; }
  const btn = $('#cb-send');
  btn.disabled = true; btn.setAttribute('aria-busy', 'true'); btn.textContent = 'Memproses…';
  setTimeout(() => {
    btn.disabled = false; btn.removeAttribute('aria-busy'); btn.textContent = 'Kirim permintaan';
    if (S.data === 'error') { fail('Permintaan belum terkirim. Isian Anda tetap tersimpan. Coba lagi.'); return; }
    S.items.push({ id: 'site-cb-' + (++S.seq), type: 'callback', name: S.cb.name.trim(), age: 0, status: 'open', phone: S.cb.phone.trim(), reason: S.cb.note.trim() || '(Tanpa keterangan keperluan)', note: '', fromSite: true });
    $('#cb-form').hidden = true; $('#cb-success').hidden = false; $('#cb-ok-title').focus();
    S.cb = { name: '', phone: '', note: '' };
    renderApp();
    live('Permintaan terkirim. Buka tampilan pemilik untuk melihatnya.');
  }, 900);
}

/* ---------- app dialog ---------- */
const D = { fid: null };
function openAppDialog(title, body, actions, fid) {
  D.fid = fid;
  const dlg = $('#app-dialog');
  dlg.innerHTML = `<h2 id="ad-title" tabindex="-1">${title}</h2>${body}<div class="dlg-actions">${actions.map(a => `<button class="btn ${a.p ? 'btn-primary' : ''}" data-act="${a.act}" ${a.af ? 'data-autofocus' : ''}>${a.l}</button>`).join('')}</div>`;
  $('#app-scrim').hidden = false;
  dlg.show();
  $('.phone-content').inert = true;
  ($('[data-autofocus]', dlg) || $('#ad-title')).focus();
}
function closeAppDialog() {
  const dlg = $('#app-dialog');
  if (dlg.open) dlg.close();
  $('#app-scrim').hidden = true;
  $('.phone-content').inert = false;
}
function cancelDialog() {
  closeAppDialog(); delete S.errors['draft.invite'];
  const el = D.fid && $(`[data-fid="${D.fid}"]`);
  if (el) el.focus();
}

/* ---------- media viewer ---------- */
const LB = { list: [], i: 0, trigger: null, playing: false };
function buildLbThumbs() {
  $('#lb-thumbs').innerHTML = LB.list.map((m, i) => {
    const thumb = m.type === 'photo' ? `<img src="${m.src}" alt="">` : motionPoster();
    return `<button class="lb-thumb" data-act="lb-goto" data-i="${i}" data-fid="lb-thumb-${i}" aria-label="Pilih media ${i + 1}: ${esc(m.title)}" aria-current="${i === LB.i}">${thumb}</button>`;
  }).join('');
}
function syncLbThumbs() {
  $$('#lb-thumbs .lb-thumb').forEach((b, i) => b.setAttribute('aria-current', String(i === LB.i)));
}
function renderLb() {
  const it = LB.list[LB.i]; if (!it) return;
  const video = it.type === 'video';
  $('#lb-stage-inner').innerHTML = video
    ? `<div class="motion-stage" id="motion-stage">${motionScene()}</div>`
    : `<div class="lb-photo"><img src="${it.src}" alt="${esc(it.alt)}" width="${it.w}" height="${it.h}"></div>`;
  $('#lb-kind').textContent = video ? 'Video · eksplorasi' : 'Foto · ilustratif';
  $('#lb-counter').textContent = `${LB.i + 1} / ${LB.list.length}`;
  $('#lb-title').textContent = it.title;
  $('#lb-caption').textContent = it.caption;
  $('#lb-desc').textContent = video ? it.desc : `Teks alternatif: ${it.alt}`;
  if (video) {
    $('#lb-extra').innerHTML = `<div class="lb-video-controls"><button class="btn" id="lb-play" data-act="lb-play" data-fid="lb-play" aria-pressed="false">${icon('play', 'ic-sm')}<span>Putar studi gerak</span></button><span class="video-state" id="lb-video-state" role="status">Dijeda</span></div>
      <div class="lb-note"><strong>Studi gerak.</strong> Ini animasi, bukan rekaman video studio.</div>`;
  } else {
    $('#lb-extra').innerHTML = `<div class="lb-credit"><span class="eyebrow">Kredit foto</span><strong>${esc(it.photoTitle)}</strong><span>${esc(it.credit)} · <a href="${it.licenseUrl}" target="_blank" rel="noopener noreferrer">${esc(it.license)}</a></span><a href="${it.source}" target="_blank" rel="noopener noreferrer">Sumber di Wikimedia Commons</a></div>
      <div class="lb-note"><strong>Foto ilustratif.</strong> Foto stok berlisensi ini bukan foto tenant.</div>`;
  }
  syncLbThumbs();
}
function openLightbox(id, trigger) {
  LB.list = mediaItems();
  const idx = LB.list.findIndex(m => m.id === id);
  if (idx < 0) return;
  LB.i = idx; LB.trigger = trigger ? trigger.dataset.fid : null; LB.playing = false;
  buildLbThumbs();
  renderLb();
  const dlg = $('#lightbox');
  if (!dlg.open) dlg.showModal();
  $('#lb-title').focus();
}
function closeLightbox(noFocus) {
  const dlg = $('#lightbox');
  if (!dlg.open) return;
  if (noFocus) LB.trigger = null;
  dlg.close();
}
function lbGoto(i) {
  const len = LB.list.length; if (!len) return;
  LB.i = (i + len) % len; LB.playing = false;
  renderLb();
  const it = LB.list[LB.i];
  live(`${LB.i + 1} dari ${len}: ${it.title}`);
}
function lbTogglePlay() {
  const it = LB.list[LB.i];
  if (!it || it.type !== 'video') return;
  LB.playing = !LB.playing;
  const stage = $('#motion-stage');
  if (stage) stage.classList.toggle('is-playing', LB.playing);
  const btn = $('#lb-play');
  if (btn) {
    btn.setAttribute('aria-pressed', String(LB.playing));
    btn.innerHTML = `${icon(LB.playing ? 'pause' : 'play', 'ic-sm')}<span>${LB.playing ? 'Jeda studi gerak' : 'Putar studi gerak'}</span>`;
  }
  const st = $('#lb-video-state'); if (st) st.textContent = LB.playing ? 'Berjalan' : 'Dijeda';
}

/* ---------- review photo alt text ---------- */
function altListHtml() {
  const t = tenantOf(), banner = PHOTOS[t.banner];
  const photos = photoPosts();
  return `<ul class="alt-list">
    <li><strong>Banner · ${esc(banner.title)}</strong><span>${esc(banner.alt)}</span></li>
    ${photos.map(p => { const ph = PHOTOS[p.photo]; return `<li><strong>${esc(p.caption)}</strong><span>${esc(ph.alt)}</span></li>`; }).join('')}
  </ul>`;
}

/* ---------- actions ---------- */
const A = {
  nav(t) { S.tab = t.dataset.tab; S.view = 'list'; S.headFocus = true; render(); },
  filter(t) { S.filter = t.dataset.f; S.focus = 'flt-' + S.filter; render(); },
  'open-item'(t) {
    const it = byId(t.dataset.id); if (!it) return;
    S.listScroll = curScroll(); S.sel = it.id; S.view = it.type;
    if (it.type === 'chat') it.unread = false;
    if (S.draftFor !== it.id) { S.draft.reply = ''; S.draftFor = it.id; }
    delete S.errors['draft.reply']; S.headFocus = true; render();
  },
  back() { S.view = 'list'; S.restoreScroll = S.listScroll; S.focus = 'item-' + S.sel; delete S.errors['draft.reply']; render(); },
  duty() { S.onDuty = !S.onDuty; toast(`Simulasi: Anda ditandai ${S.onDuty ? 'bertugas' : 'tidak bertugas'}. Status kontak tidak berubah.`); render(); },
  'send-reply'() {
    const bad = validate(['draft.reply']); if (bad.length) { $('#f-draft-reply').focus(); return; }
    const it = byId(S.sel);
    it.msgs.push({ from: 'team', text: S.draft.reply.trim(), ago: 0 });
    it.status = 'answered'; it.unread = false; it.age = 0; S.draft.reply = '';
    toast('Simulasi: balasan dicatat di prototipe. Tidak ada pesan dikirim.'); S.focus = 'f-draft-reply'; render();
    const th = $('#app .od-scroll'); if (th) th.scrollTop = th.scrollHeight;
  },
  dialer() { toast('Simulasi: dialer tidak dibuka dan tidak ada panggilan dilakukan. Permintaan tetap belum selesai.'); },
  'ask-handled'() { openAppDialog('Tandai telepon balik selesai?', '<p>Pilih ini hanya setelah Anda benar-benar menghubungi pengunjung. Ini simulasi; tidak ada data yang dikirim.</p>', [{ l: 'Ya, tandai selesai', act: 'confirm-handled', p: 1 }, { l: 'Batal', act: 'dlg-cancel', af: 1 }], 'handled'); },
  'confirm-handled'() {
    const it = byId(S.sel); it.status = 'handled'; closeAppDialog();
    S.view = 'list'; S.restoreScroll = S.listScroll; S.focus = 'item-' + it.id;
    toast('Simulasi: ditandai selesai.'); render();
  },
  reopen() { const it = byId(S.sel); it.status = 'open'; S.focus = 'dialer'; toast('Simulasi: dibuka kembali.'); render(); },
  'dlg-cancel'() { cancelDialog(); },
  retry() { S.data = 'loading'; syncControls(); render(); setTimeout(() => { S.data = 'normal'; syncControls(); render(); }, 900); },
  'site-retry'() { A.retry(); },
  'setup-go'(t) { S.setup.open = true; S.setup.step = +t.dataset.step; S.setup.done = false; S.summary = null; S.headFocus = true; render(); },
  'setup-continue'() { S.setup.open = true; S.setup.step = firstTodo(); S.setup.done = false; S.summary = null; S.headFocus = true; render(); },
  'setup-edit'(t) { A['setup-go'](t); },
  'setup-close'() { S.setup.open = false; S.summary = null; S.errors = {}; S.focus = 'rd-main'; render(); },
  'setup-prev'() { S.setup.step = Math.max(0, S.setup.step - 1); S.summary = null; S.headFocus = true; render(); },
  'setup-next'() {
    const keys = STEPS[S.setup.step].keys.filter(k => V[k]); const bad = validate(keys);
    if (bad.length) { S.summary = bad; S.summaryFocus = true; render(); return; }
    S.summary = null; S.setup.step++; S.headFocus = true; render();
  },
  'publish-ask'() { openAppDialog('Terbitkan (simulasi)?', '<p>Ini hanya simulasi. Tidak ada situs yang dipublikasikan dan tidak ada data yang dikirim.</p>', [{ l: 'Ya, simulasikan terbit', act: 'publish-go', p: 1 }, { l: 'Batal', act: 'dlg-cancel', af: 1 }], 'publish'); },
  'publish-go'() {
    closeAppDialog(); S.setup.publishing = true; S.focus = 'publish'; render();
    setTimeout(() => { S.setup.publishing = false; S.setup.published = true; S.setup.done = true; S.headFocus = true; render(); }, 1000);
  },
  'finish-setup'() { S.setup.open = false; S.setup.done = false; S.tab = 'inbox'; S.view = 'list'; S.headFocus = true; render(); },
  'view-site'() { setSurface('site'); $('#tab-site').focus(); },
  'invite-open'() {
    S.draft.invite = ''; delete S.errors['draft.invite'];
    openAppDialog('Undang staf (simulasi)', field({ key: 'draft.invite', label: 'Nomor HP atau email staf', required: true, enter: 'invite-send' }), [{ l: 'Kirim undangan (simulasi)', act: 'invite-send', p: 1 }, { l: 'Batal', act: 'dlg-cancel' }], 'invite');
    $('#f-draft-invite').focus();
  },
  'invite-send'() {
    if (validate(['draft.invite']).length) { $('#f-draft-invite').focus(); return; }
    closeAppDialog(); toast('Simulasi: tidak ada undangan yang dikirim.'); S.focus = 'invite'; render();
  },
  'goto-field'(t, e) { e.preventDefault(); const el = document.getElementById(t.dataset.id); if (el) el.focus(); },
  ask(t) {
    if (S.data === 'offline') { toast('Offline: chat tidak tersedia.'); return; }
    if (!S.contactOpen) { toast('Pengelola sedang tidak menerima pesan.'); return; }
    openChat(t.dataset.ask || '', t.dataset.fid);
  },
  'chat-open'(t) {
    if (S.data === 'offline') { toast('Offline: chat tidak tersedia.'); return; }
    if (S.data === 'loading') { toast('Profil masih dimuat.'); return; }
    if (!S.contactOpen) { toast('Pengelola sedang tidak menerima pesan.'); return; }
    openChat('', t.dataset.fid);
  },
  'chat-close'() { closeChat(); },
  'feed-toggle'() {
    S.feedAll = !S.feedAll;
    renderSite();
    const b = $('[data-fid="feed-more"]');
    if (b) b.focus();
  },
  'site-screen'(t) {
    S.siteScreen = t.dataset.screen || 'home';
    renderSite();
    window.scrollTo({ top: 0, behavior: 'auto' });
    updateHeroParallax();
    const h = $('#site-main h1, #site-main h2');
    if (h) { h.setAttribute('tabindex', '-1'); h.focus({ preventScroll: true }); }
  },
  'dir-demo'() { toast('Simulasi: petunjuk arah tidak membuka aplikasi peta luar.'); },
  'contact-demo'(t) { toast(t.dataset.msg || 'Simulasi: kontak ini tidak memanggil atau mengirim pesan nyata.'); },
  'chat-prompt'(t) {
    const q = t.dataset.prompt || '';
    if (!q) return;
    S.chat.draft = q;
    delete S.errors['chat.draft'];
    const ta = chatQuery('#f-chat-draft');
    if (ta && !ta.disabled) {
      ta.value = q;
      if (CHAT_CARD) CHAT_CARD.dataset.typing = 'true';
      ta.focus();
      ta.setSelectionRange(ta.value.length, ta.value.length);
    }
  },
  'chat-focus'() { if (CHAT_CARD) setChatScreen(!S.chat.focus); },
  'chat-back'() { setChatScreen(false); },
  'chat-call'() {
    if (S.data === 'offline') { toast('Offline: panggilan tidak bisa dimulai.'); return; }
    if (!S.contactOpen) { toast('Pengelola sedang tidak menerima panggilan.'); return; }
    toast('Panggilan suara belum tersedia.');
    live('Panggilan suara belum tersedia.');
  },
  'chat-voice'() { recStart(); },
  'chat-rec-cancel'() { recStop(); live('Pesan suara dibatalkan. Tidak ada rekaman disimpan.'); },
  'chat-rec-send'() { recSend(); },
  'chat-send'() { chatSend(); },
  'cb-open'() { cbOpen(); },
  'cb-cancel'() { $('#cb-dialog').close(); },
  'cb-send'() { cbSend(); },
  'cb-view-owner'() {
    $('#cb-dialog').close();
    setSurface('owner'); S.tab = 'inbox'; S.view = 'list'; S.headFocus = true; render();
    $('#tab-owner').focus();
  },
  'full-toggle'() { setFull(!S.full); },
  'full-exit'() { setFull(false); },
  'demo-toggle'(t) {
    S.demo = !S.demo;
    $('#demo-panel').hidden = !S.demo;
    t.setAttribute('aria-expanded', String(S.demo));
  },
  reset() {
    const keep = { surface: S.surface, demo: S.demo, full: S.full };
    closeAppDialog(); closeChat(true);
    if ($('#lightbox').open) closeLightbox(true);
    if ($('#cb-dialog').open) $('#cb-dialog').close();
    S = Object.assign(fresh(), keep, { focus: null, headFocus: false, summaryFocus: false, lastKey: null, restoreScroll: null, listScroll: 0 });
    recStop(); syncControls(); render();
    if (S.surface === 'site') { scheduleGreeting(); updateHeroParallax(); }
    toast('Data contoh diatur ulang.');
  },
  'link-demo'() { toast('Tautan belum tersedia.'); },
  'copy-link'() {
    copyText(demoUrl()).then(ok => {
      if (ok) {
        toast('Tautan demo disalin. Tautan ini tidak membuka situs nyata.');
        live('Tautan profil demo disalin.');
      } else {
        toast(`Peramban menolak menyalin. Tautan demo: ${demoUrl()}`);
      }
    });
  },
  'share-open'() {
    openAppDialog('Bagikan tautan (simulasi)',
      `<p>Alamat contoh untuk profil <strong>${esc(nameOf(tenantOf()))}</strong>. Tautan ini tidak mengarah ke situs mana pun.</p>
      <p class="share-url">${esc(demoUrl())}</p>
      <p class="hint">Di versi nyata, pengunjung dapat membuka tautan ini tanpa akun. Di prototipe, ini hanya contoh tampilan.</p>`,
      [{ l: 'Salin tautan', act: 'copy-link' }, { l: 'Tutup', act: 'dlg-cancel' }], 'share-open');
  },
  'lb-open'(t) { openLightbox(t.dataset.id, t); },
  'lb-close'() { closeLightbox(); },
  'lb-prev'() { lbGoto(LB.i - 1); },
  'lb-next'() { lbGoto(LB.i + 1); },
  'lb-goto'(t) { lbGoto(+t.dataset.i); },
  'lb-play'() { lbTogglePlay(); },
  skip(t, e) {
    e.preventDefault();
    const target = S.surface === 'owner' ? $('#app h1') : $('#site h1');
    if (target) { target.setAttribute('tabindex', '-1'); target.focus(); }
  },
  'review-media'() {
    const t = tenantOf(), photos = photoPosts().length, video = videoPosts().length;
    openAppDialog('Tinjau teks alternatif foto', `<p>Profil memakai ${photos + 1} foto stok berlisensi: satu banner dan ${photos} foto catatan.${video ? ' Ada juga satu video eksplorasi.' : ''} Semua foto diberi label ilustratif agar tidak dikira foto tenant.</p>${altListHtml()}<p>Dalam alur nyata, pemilik meninjau setiap teks alternatif sebelum terbit. Ini simulasi; tidak ada media yang diunggah.</p>`, [{ l: S.setup.media ? 'Sudah ditinjau' : 'Tandai sudah ditinjau (simulasi)', act: 'mark-media', p: 1 }, { l: 'Batal', act: 'dlg-cancel', af: 1 }], 'rd-md');
  },
  'mark-media'() {
    S.setup.media = true; closeAppDialog();
    toast('Simulasi: teks alternatif foto ditandai sudah ditinjau.');
    S.focus = S.setup.open ? 'publish' : 'rd-md'; render();
  }
};

/* ---------- tenant switch ---------- */
function switchTenant(key) {
  if (!TENANTS[key] || key === S.tenant) return;
  const keep = { surface: S.surface, demo: S.demo, full: S.full, role: S.role, data: S.data, contactOpen: S.contactOpen, onDuty: S.onDuty, showLoc: S.showLoc, showLinks: S.showLinks };
  closeAppDialog(); closeChat(true);
  if ($('#lightbox').open) closeLightbox(true);
  if ($('#cb-dialog').open) $('#cb-dialog').close();
  S = Object.assign(fresh(), keep, {
    tenant: key, profile: profileFrom(TENANTS[key]), items: seedItems(key),
    focus: null, headFocus: true, summaryFocus: false, lastKey: null, restoreScroll: null, listScroll: 0
  });
  recStop(); syncControls(); render();
  if (S.surface === 'site') { scheduleGreeting(); updateHeroParallax(); }
  window.scrollTo({ top: 0, behavior: 'auto' });
  toast(`Profil demo diganti ke ${TENANTS[key].shortName}.`);
  live(`Profil demo ${TENANTS[key].name}.`);
}

/* ---------- events ---------- */
document.addEventListener('click', e => {
  const t = e.target.closest('[data-act]');
  if (!t || t.disabled) return;
  const f = A[t.dataset.act];
  if (f) f(t, e);
});
document.addEventListener('input', e => {
  const t = e.target, k = t.dataset && t.dataset.bind;
  if (!k) return;
  sp(k, t.value);
  t.dataset.dirty = '1';
  if (k === 'chat.draft' && CHAT_CARD) CHAT_CARD.dataset.typing = String(Boolean(t.value.trim()));
  if (S.errors[k] && !V[k](t.value)) showErr(k, '');
});
document.addEventListener('change', e => {
  const t = e.target;
  if (t.dataset.check) { sp(t.dataset.check, t.checked); renderSite(); return; }
  if (t.dataset.opt) {
    if (t.dataset.opt === 'loc') S.showLoc = t.checked;
    else S.showLinks = t.checked;
    renderSite();
    live(`${t.dataset.opt === 'loc' ? 'Lokasi' : 'Tautan'} ${t.checked ? 'ditampilkan' : 'disembunyikan'} di profil.`);
    return;
  }
  const c = t.dataset.ctl; if (!c) return;
  if (c === 'tenant') switchTenant(t.value);
  else if (c === 'role') {
    S.role = t.value;
    if (isStaff()) { S.setup.open = false; if (S.tab === 'ready') S.tab = 'inbox'; }
    S.view = 'list'; render();
  }
  else if (c === 'data') setData(t.value);
  else if (c === 'contact') { S.contactOpen = t.value === 'open'; syncChat(); render(); }
});
document.addEventListener('focusout', e => {
  const t = e.target;
  if (!t.dataset || !t.dataset.validate || t.dataset.dirty !== '1') return;
  const k = t.dataset.bind;
  showErr(k, V[k](gp(k)));
});
document.addEventListener('keydown', e => {
  const ad = $('#app-dialog');
  if (ad.open) {
    if (e.key === 'Escape') { e.preventDefault(); cancelDialog(); return; }
    if (e.key === 'Tab') {
      const f = $$('button,input,textarea,[tabindex="0"]', ad).filter(x => !x.disabled);
      if (!f.length) return;
      const a = f[0], z = f[f.length - 1];
      if (e.shiftKey && (document.activeElement === a || document.activeElement === ad || !ad.contains(document.activeElement))) { e.preventDefault(); z.focus(); }
      else if (!e.shiftKey && document.activeElement === z) { e.preventDefault(); a.focus(); }
    }
  } else if (e.key === 'Escape' && S.chat.focus) {
    e.preventDefault(); setChatScreen(false);
  } else if (e.key === 'Escape' && S.chat.open && $('#chat-panel').open && $('#chat-panel').contains(e.target)) {
    closeChat();
  }
  if (e.key === 'Escape' && S.full && !$('#lightbox').open && !$('#cb-dialog').open && !$('#chat-panel').open) {
    e.preventDefault(); setFull(false); return;
  }
  const lb = $('#lightbox');
  if (lb.open && !/^(INPUT|TEXTAREA|SELECT)$/.test(e.target.tagName)) {
    if (e.key === 'ArrowLeft') { e.preventDefault(); lbGoto(LB.i - 1); return; }
    if (e.key === 'ArrowRight') { e.preventDefault(); lbGoto(LB.i + 1); return; }
    if (e.key === 'Home') { e.preventDefault(); lbGoto(0); return; }
    if (e.key === 'End') { e.preventDefault(); lbGoto(LB.list.length - 1); return; }
  }
  if (e.key === 'Enter' && !e.shiftKey && e.target.id === 'f-chat-draft' && chatDesktop()) {
    e.preventDefault(); chatSend(); return;
  }
  if (e.key === 'Enter' && e.target.matches && e.target.matches('input[data-enter]')) {
    e.preventDefault();
    const f = A[e.target.dataset.enter]; if (f) f(e.target, e);
  }
  const tab = e.target.closest && e.target.closest('[role="tab"]');
  if (tab && (e.key === 'ArrowRight' || e.key === 'ArrowLeft')) {
    const n = tab.dataset.surface === 'owner' ? 'site' : 'owner';
    setSurface(n); $('#tab-' + n).focus(); e.preventDefault();
  }
});
$$('.tab').forEach(b => b.addEventListener('click', () => setSurface(b.dataset.surface)));
$('#cb-dialog').addEventListener('close', () => {
  ['cb.name', 'cb.phone', 'cb.note'].forEach(k => delete S.errors[k]);
  if (S.surface === 'site') {
    const b = $('[data-fid="site-cb"]');
    if (b) b.focus();
  }
});
$('#lightbox').addEventListener('close', () => {
  const b = LB.trigger && $(`[data-fid="${LB.trigger}"]`);
  LB.trigger = null;
  if (b) b.focus();
  else {
    const g = $('[data-fid^="media-"]');
    if (g) g.focus();
  }
});
$('#chat-panel').addEventListener('close', () => {
  if (CHAT_MOVING) { CHAT_MOVING = false; return; }
  S.chat.open = false;
  S.chat.focus = false;
  recStop();
  $('#chat-panel').classList.remove('chat-focus');
  syncChat();
  const b = S.chat.trigger && $(`[data-fid="${S.chat.trigger}"]`);
  if (b) b.focus();
});
matchMedia('(min-width: 981px)').addEventListener('change', () => { mountChat(); syncChat(); queueHeroParallax(); });
addEventListener('resize', () => { if (S.chat.focus) mountChat(); queueHeroParallax(); });
addEventListener('scroll', queueHeroParallax, { passive: true });
new ResizeObserver(() => document.documentElement.style.setProperty('--chrome-h', $('#topbar').offsetHeight + 'px')).observe($('#topbar'));

syncControls();
render();
if (S.surface === 'site') { scheduleGreeting(); updateHeroParallax(); }

# Owner/Staff Demo — UX/UI Design & Review

> **Task:** `TASK-MOB-041` — Design and review owner-app demo UI slices  
> **Status:** Design complete — ready for incremental slicing (`TASK-MOB-042`)  
> **Design target:** `apps/owner-app/` demo mode (owner and staff roles)  
> **Inputs:** PRD v0.6 §§5.1, 5.2, 5.7, 5.9, 5.10; `docs/product/product-design.md`;
> `docs/product/information-architecture.md`; `docs/product/domain-model.md`;
> `TASK-MOB-015` fixtures; canonical private schema as a read-only reference.

---

## 1. Purpose and scope

The owner/staff demo walkthrough should make the core Lokalaku loop easy to
understand in a local build, without owned Rust backend credentials, FCM, a VPS, or a
real published site. It reuses the fixtures and fake repositories from
`TASK-MOB-015` and changes only presentation and navigation.

The demo must show two truths clearly:

- The **owner** can establish presence, understand publish readiness, and run
  the operational queue.
- The **staff** member sees and handles the same work, controls their own
  on-duty state, and never sees owner-only setup, publishing, team, or
  insights controls.

### Selected demo journey

| Step | Owner | Staff |
|:---|:---|:---|
| 1 | Enter demo as owner | Enter demo as staff |
| 2 | Inbox with chats and callbacks | Inbox with chats and callbacks |
| 3 | Reply to a conversation | Reply to a conversation |
| 4 | Handle a callback request | Handle a callback request |
| 5 | Review business setup/readiness and profile | — (owner-only) |
| 6 | Review content and open the tenant-site preview | — (owner-only) |
| 7 | See team/on-duty context and return to inbox | See own availability and return to inbox |

### In scope

- Demo entry, session affordances, and role-aware application shell.
- Owner/staff queue, conversation reply, and callback handling.
- Owner business setup/readiness, profile summary, content review, and publish
  preview.
- Team and on-duty context, including the staff availability path.
- Loading, empty, error, offline/stale, success, and permission-denied states
  for the screens above.
- Accessibility review for mobile layout, text scaling, contrast, touch
  targets, and status language.

### Explicit non-goals

- No production auth bypass, backend contract change, schema change, or real
  credentials.
- No live FCM, WebRTC calling, GBP, discovery, or virtual queue.
- No full visual rebrand or retrofit of every production screen.
- No replacement of the existing demo fixtures/repositories beyond what the
  UI needs to render honest states.

---

## 2. Demo principles

1. **Demo mode is visibly separate.** A persistent demo banner names the role
   and offers reset/exit. No user can enter demo mode implicitly in release.
2. **The queue is the front door.** Both roles land on actionable work, not on
   a setup checklist or metrics page.
3. **Owner versus staff is visible in navigation and actions.** Permissions are
   still enforced by the service in production; demo gating is presentation.
4. **Open business hours and team reachability stay distinct.** “Buka sekarang”
   is not “ada tim yang siap membalas.”
5. **Failure stays recoverable.** Failed sends keep the draft; failed publishes
   explain whether a live version remains; external dialer/WhatsApp actions
   never pretend a callback is finished.
6. **Demo data is honest.** Fixture-only values are labelled as demo and never
   presented as real business analytics.

---

## 3. Entry points and session shell

### 3.1 Entry points

| Entry | Visible when | Behaviour |
|:---|:---|:---|
| `Demo: Owner` button on sign-in | Debug build or `--dart-define=LOKALAKU_DEMO_MODE=true` | Creates a fresh `DemoFixtureStore`, owner session, owner membership, opens the role shell at Inbox |
| `Demo: Staff` button on sign-in | Same gate | Creates a fresh store, staff session, staff membership, opens the role shell at Inbox |
| `Demo: Owner` / `Demo: Staff` on boot-retry screen | Config fetch failed in a demo-enabled build | Same as above, so a no-network device can still run the walkthrough |

The existing `DemoModeEntryButtons` and `DemoSessionController` in
`apps/owner-app/lib/demo/` are the source of truth. Do not add a demo entry to
release builds or to the authenticated production flow.

### 3.2 Session banner

The banner sits directly below the app bar on every demo screen:

```text
┌──────────────────────────────────────────┐
│  Mode demo · Pemilik                     │
│  [Reset demo]                  [Keluar]  │
└──────────────────────────────────────────┘
```

- **Reset demo** rebuilds the fixture store and returns to the role's Inbox.
  Edits, replies, callback changes, and on-duty changes are discarded.
- **Keluar demo** clears the session and returns to sign-in.
- The banner uses a quiet `mist` surface, not an error colour. It is a mode
  reminder, not a warning.

### 3.3 Walkthrough flow

```text
Owner demo
Sign-in / boot retry
  → Demo: Owner
  → Inbox (Semua)
      → Conversation detail → reply → back to Inbox
      → Callback detail → Call / WhatsApp / Tandai selesai → back to Inbox
      → Bisnis
          → Ringkasan kesiapan → Profil → Konten → Pratinjau & terbitkan
      → Tim
          → status bertugas + anggota + undangan
      → Lainnya
          → Kesehatan notifikasi / Wawasan / Pengaturan / Akun
  → Reset demo / Keluar demo

Staff demo
Sign-in / boot retry
  → Demo: Staff
  → Inbox (Semua)
      → Conversation detail → reply → back to Inbox
      → Callback detail → Call / WhatsApp / Tandai selesai → back to Inbox
      → Ketersediaan
          → toggle “Saya siap menerima pesan” + team reachability
      → Lainnya
          → Kesehatan notifikasi / Akun
  → Reset demo / Keluar demo
```

The walkthrough should fit inside one review session. No step may require a
network request or a real credential.

---

## 4. Information architecture and navigation

### 4.1 Role-aware bottom navigation

| Owner destination | Staff destination | Contents |
|:---|:---|:---|
| **Inbox** | **Inbox** | Unified queue: `Semua`, `Chat`, `Callback`; conversation detail; callback detail |
| **Bisnis** | — (absent) | Readiness, profile, services/photos, content review, publish/preview |
| **Tim** | — (absent) | Members, roles, on-duty, invites |
| **Lainnya** | **Lainnya** | Notification health, insights (owner only), response settings (owner only), account, language |

A separate **Ketersediaan** destination replaces `Bisnis`/`Tim` for staff.
Owner/staff share the inbox exactly; the difference is only what else they can
reach.

### 4.2 Route map

```text
AppRoot
├── Demo / auth gate
│   ├── Login (demo entry)
│   ├── Business setup (owner, real auth only)
│   └── Role shell
│       ├── Inbox
│       │   ├── Conversation detail
│       │   └── Callback detail
│       ├── Bisnis (owner)
│       │   ├── Profile editor
│       │   ├── Services and photos
│       │   ├── Content review (generate / edit)
│       │   └── Publish and preview
│       ├── Tim (owner)
│       │   ├── Invite create / share
│       │   └── Member remove / leave
│       ├── Ketersediaan (staff)
│       └── Lainnya
│           ├── Notification health
│           ├── Insights (owner)
│           ├── Response settings (owner)
│           └── Account and language
```

### 4.3 Role-sensitive actions (PRD §5.10)

| Action | Owner | Staff | Demo treatment |
|:---|:---:|:---:|:---|
| View/reply chats, handle callbacks, toggle own duty | ✅ | ✅ | Shared screens with the same affordances |
| Edit profile/photos/content | ✅ | ❌ | Owner-only route; staff never sees entry |
| Publish/unpublish/delete site | ✅ | ❌ | Owner-only route |
| View insights/team activity | ✅ | ❌ | Owner-only route |
| Invite/remove staff, manage GBP | ✅ | ❌ | Owner-only route / out of demo scope |
| Block visitor, report spam, resolve chat | ✅ | ✅ | Both roles, with confirmations |

If a staff session reaches an owner-only route through a stale link or direct
navigation, render a **permission-denied** state: explain that only the owner
can open this area, offer “Kembali ke Inbox”, and do not render the form.
Production authorization remains server-side.

---

## 5. Foundation baseline (ratified by `TASK-MOB-043`)

`TASK-MOB-043` is complete: the values below are implemented in
`apps/owner-app/lib/design_system/` (`AppTheme.light()`, `AppColors`,
`AppSpacing`, `AppRadii`, `AppElevation`, `AppPrimaryButton`,
`AppSecondaryButton`, `AppTextField`, `AppSurface`, `AppStatusBadge`,
`AppEmptyState`) and documented in
`docs/design/demo-ui/owner-app-foundations.md`. That document is the
authoritative token/primitive reference; this section records the design
intent. If a token value changes there, the semantic names here stay stable.

### 5.1 Semantic colour and contrast

| Semantic role | Provisional value | Typical pair | Ratio | Use |
|:---|:---|:---|:---:|:---|
| Text / ink | `#202C2A` | `paper` `#F4F7F2` | 13.35:1 | Primary text, headings |
| Text on surface | `#202C2A` | `surface` `#FFFFFF` | 14.43:1 | Body, list titles |
| Primary action | `#146B5B` | `surface` / white | 6.39:1 | Filled buttons, selected nav |
| Primary on quiet surface | `#146B5B` | `mist` `#DDECE7` | 5.25:1 | Selected chip, soft-claim line |
| Attention / pending | `#E5A92E` | `ink` `#202C2A` | 6.90:1 | Pending cue with dark text; never colour alone |
| Destructive / error | `#B42318` | `surface` / white | 6.57:1 | Errors, removal, failed publish |
| Page background | `#F4F7F2` | — | — | App background |
| Surface | `#FFFFFF` | — | — | Forms, list cards, sheets |
| Quiet selected surface | `#DDECE7` | — | — | Selected filter/segment, demo banner |

Status is always text + icon: `Buka sekarang`, `Tutup`, `Siap menerima pesan`,
`Belum ada yang bertugas`, `Baru`, `Selesai`, `Gagal`, `Kedaluwarsa`.

### 5.2 Typography and spacing

- One system sans-serif family; no downloaded font dependency in the app.
- Roles: display/headline (screen title), title (section), body (content),
  label (buttons/status), caption (timestamps/metadata).
- Sentence case, Indonesian-first copy, short labels, no raw enum names or
  database identifiers.
- 4/8 dp spacing rhythm; 16 dp page margin; 16 dp gap between major sections.
- Rows and actions target **≥ 48 dp** height. Icon-only actions need tooltips
  and semantic labels.
- Shape: `RoundedRectangleBorder` 12 dp for cards/sheets, 8 dp for fields and
  buttons, 999 dp for status pills/avatars. Elevation is reserved for floating
  surfaces; separate sections with spacing and hairline dividers, not cards
  around everything.
- Motion: 150–200 ms state changes, no auto-opening panels, honour reduced
  motion; list rows do not animate individually.
- Light theme is the reviewed baseline. Dark theme follows `TASK-MOB-043`; any
  dark palette must pass the same contrast and state-language review.

---

## 6. Screen inventory and suggested implementation slices

| Slice | Screen / surface | Role | Purpose |
|:---|:---|:---|:---|
| **S1** | Demo entry, banner, role shell, bottom nav | Both | Enter role, keep mode visible, navigate only allowed destinations |
| **S2** | Inbox: filters, chat queue, callback queue | Both | Scan and open actionable work |
| **S3** | Conversation detail: thread, reply, quick replies, soft claim, resolve/block/report | Both | Reply safely and return to queue |
| **S4** | Callback detail: new/handled/expired, Call/WhatsApp/Tandai selesai | Both | Handle callback without implying success |
| **S5** | Business hub + readiness/profile summary | Owner | Understand what is live or blocking publish |
| **S6** | Content review + local tenant-site preview + publish status | Owner | Review, preview, and publish with honest build states |
| **S7** | Team + on-duty context; staff availability | Owner / Staff | Understand coverage and own duty state |

Each slice is reviewable on its own. S1 lands first because every later slice
needs the shell and demo banner. Do not start `TASK-MOB-042` until the
`TASK-MOB-043` token/primitive baseline is reconciled with this document.

---

## 7. Detailed screen layouts and states

### 7.1 Demo entry and role shell

```text
┌──────────────────────────────────────────┐
│  Masuk                                   │
│  Email [                              ]  │
│  [ Kirim tautan masuk ]                  │
│  ──────────────────────────────────────  │
│  Mode demo lokal (tanpa owned Rust backend)        │
│  [ Demo: Pemilik ]  [ Demo: Staf ]       │
└──────────────────────────────────────────┘
```

Shell anatomy:

```text
┌──────────────────────────────────────────┐
│  Inbox                         [⋮]       │  App bar + overflow (settings/account)
├──────────────────────────────────────────┤
│  Mode demo · Pemilik    Reset · Keluar   │  Persistent demo banner
├──────────────────────────────────────────┤
│  Toko Kopi Contoh (Demo)                 │  Business identity
│  Buka sekarang · Tim siap menerima pesan │  Two separate signals
├──────────────────────────────────────────┤
│  [ Semua ]  Chat  Callback               │  Segmented filter
│  ...                                     │
├──────────────────────────────────────────┤
│  Inbox        Bisnis        Tim   Lainnya│  Owner bottom nav
└──────────────────────────────────────────┘

Staff: Inbox · Ketersediaan · Lainnya
```

States:

| State | Treatment |
|:---|:---|
| Demo entry unavailable | Hide demo buttons entirely; do not show a disabled debug control |
| Session load | Show the shell skeleton and banner immediately; no auth spinner |
| Reset | Rebuild fixtures, return to Inbox, show snackbar “Data demo direset” |
| Exit | Return to sign-in; no confirmation needed because demo state is disposable |
| Narrow width | Banner wraps actions to a second line; nav labels remain readable |
| Large text | App bar title ellipsizes; banner actions wrap; identity row grows vertically |

### 7.2 Inbox / operational work queue

```text
┌──────────────────────────────────────────┐
│  Inbox                                   │
│  Toko Kopi Contoh (Demo)                 │
│  Buka sekarang · Tim siap menerima pesan │
├──────────────────────────────────────────┤
│  [ Semua ]  Chat  Callback               │
│                                          │
│  CHAT                                    │
│  ┌────────────────────────────────────┐  │
│  │ (P) Pengunjung Contoh 1   10:00  •│  │  • unread / perlu dibalas
│  │     +62 800-5555-0001              │  │
│  │     Belum dibalas · 4 menit        │  │
│  └────────────────────────────────────┘  │
│  ┌────────────────────────────────────┐  │
│  │ (P) Pengunjung Contoh 2   09:30    │  │
│  │     Ditangani oleh Budi            │  │
│  └────────────────────────────────────┘  │
│                                          │
│  CALLBACK                                │
│  ┌────────────────────────────────────┐  │
│  │ (☎) Rina (Demo) · Baru  10:05      │  │
│  │     +62 800-1111-2222              │  │
│  │     [Telepon] [WhatsApp] [Selesai] │  │
│  └────────────────────────────────────┘  │
├──────────────────────────────────────────┤
│  Inbox        Bisnis        Tim   Lainnya│
└──────────────────────────────────────────┘
```

Queue item anatomy:

- Type icon/label (`Chat` / `Callback`) so type is never inferred from colour.
- Visitor or requester name, falling back to “Pengunjung” when unknown.
- Last activity time; unresolved age in words for scanning (`4 menit`).
- `Belum dibalas` marker when `unanswered_flag` is true; `Baru` for a new
  callback.
- Unread badge for `unread_owner`; handler hint “Ditangani oleh {nama}” when
  `handled_by_user_id` resolves to a member; typing presence may replace the
  contact line for chats while it is active.
- Callback actions sit on the item in `Semua`/`Callback` views; chats open the
  thread. The design may make callback rows open a detail screen instead of
  inline buttons if inline actions cause accidental dials; one action model
  must be chosen before slicing.

States:

| State | Treatment |
|:---|:---|
| Loading | Skeleton rows; callback section may appear after chats load independently |
| Empty (all) | “Tidak ada pekerjaan baru.” + “Bagikan tautan situs” secondary action; keep business/team status visible |
| Empty chat filter | “Tidak ada chat baru.”; filter tabs remain usable |
| Empty callback filter | “Tidak ada permintaan callback.” |
| Offline / stale | Keep cached rows with “Terakhir diperbarui {jam}”; disable destructive actions; pull-to-refresh and retry |
| Error | Explain the queue could not be loaded; retry button; callback section failure must not take down chat list |
| Permission denied | Staff never sees owner-only filters; a direct owner route shows the permission state |
| Unanswered | Marker and age always visible; colour is secondary |
| Handled callback | Visible with check icon and “Selesai”; no call/WhatsApp/done actions remain |

### 7.3 Conversation detail

```text
┌──────────────────────────────────────────┐
│  ← Pengunjung Contoh 1                   │
│    +62 800-5555-0001 · Ditangani oleh Budi│
│                                  [⋮]     │
├──────────────────────────────────────────┤
│  ┌────────────────────────────────────┐  │
│  │ Halo, apakah Kopi Susu Contoh       │  │  visitor, left
│  │ tersedia hari ini?        10:00     │  │
│  └────────────────────────────────────┘  │
│                                          │
│  ┌ Otomatis ──────────────────────────┐  │  system, distinct/centered
│  │ [Demo] Terima kasih! Pesan Anda     │  │
│  │ sudah kami terima.        10:00     │  │
│  └────────────────────────────────────┘  │
│                                          │
│                 ┌──────────────────────┐ │
│                 │ Halo! Tersedia.      │ │  team, right
│                 │ Budi · 10:01 ✓✓      │ │  sender name for teammates
│                 └──────────────────────┘ │
├──────────────────────────────────────────┤
│  Sedang dibalas oleh Sari                │  advisory soft claim
│  [ Jam buka ] [ Lokasi ]                 │  quick replies
│  [ Tulis balasan...              ] [➤]  │  composer
└──────────────────────────────────────────┘
```

Rules:

- Messages are chronological, oldest at top; own/team messages right, visitor
  left, system auto-replies centred and labelled “Otomatis”.
- Team messages show the teammate’s display name; visitor-facing identity is
  the business name (default per PRD §8 #7).
- Soft claim is advisory: it never disables sending. The hint clears when the
  other viewer leaves or the conversation is refreshed.
- Quick replies fill the composer; they do not send immediately.
- Overflow actions: `Tandai selesai`, `Blokir pengunjung`, `Laporkan spam`.
  Block and report require confirmation; resolve may use a confirmation or an
  undo snackbar, but the result must name the consequence.
- A resolved thread shows a closed notice and no composer. New visitor activity
  may reopen according to the server behaviour; the UI must not assume it.

States:

| State | Treatment |
|:---|:---|
| Loading thread | Skeleton messages, composer disabled |
| Empty thread | “Belum ada pesan.” with composer still available if open |
| Sending | Send button shows progress; duplicate taps blocked; draft stays visible until acknowledged |
| Sent / delivered | Single/double check; never show “Terkirim” before acknowledgement |
| Send failed | Keep draft, show “Pesan belum terkirim” with `Coba lagi`; do not clear the composer |
| Closed | Closed banner, no composer; actions limited to back |
| Offline / stale | Banner with last update time; send disabled or retryable |
| Permission denied | Read-only or permission state if the member lost access |
| Blocked visitor | Blocked notice; composer disabled; no send path |

### 7.4 Callback detail

```text
┌──────────────────────────────────────────┐
│  ← Callback                              │
├──────────────────────────────────────────┤
│  Rina (Demo)                    [Baru]   │
│  +62 800-1111-2222                       │
│  Masuk 10:05 · 4 menit lalu              │
│  “Minta info paket kopi kantor”          │
│                                          │
│  [ Telepon balik ]  [ WhatsApp ]         │
│  [ Tandai selesai ]                      │
└──────────────────────────────────────────┘
```

Rules:

- `Telepon balik` opens the dialer via `tel:`; `WhatsApp` opens `wa.me` with the
  stored prefill. Neither action marks the callback handled.
- `Tandai selesai` is the intentional completion action. The row flips to
  handled only after the write succeeds; on failure, keep it new and show an
  error with retry.
- Handled view: check icon, `Selesai`, handled time and handler name if known.
  No actions remain.
- Expired view (schema supports `expired`): `Kedaluwarsa`, read-only, explain
  that the visitor should submit a new request. The demo may omit this fixture
  until a realistic expired sample is added.
- External app unavailable (no dialer/WhatsApp): show a clear error and leave
  the callback new.

States: loading, new, handled, expired, action error, offline/stale,
permission denied. Success is a snackbar and a visible status change, not a
silent dismissal.

### 7.5 Business hub and readiness (owner only)

```text
┌──────────────────────────────────────────┐
│  Bisnis                                  │
├──────────────────────────────────────────┤
│  Toko Kopi Contoh (Demo)                 │
│  Buka sekarang · 08.00–21.00             │
│  Tim siap menerima pesan                 │
├──────────────────────────────────────────┤
│  Kesiapan terbit                         │
│  ✓ Profil lengkap                        │
│  ✓ Jam dan lokasi                        │
│  ✓ Konten sudah ditinjau                 │
│  → Situs belum diterbitkan   [ Terbitkan]│
├──────────────────────────────────────────┤
│  Profil usaha                        →   │
│  Layanan & foto (2 layanan · 0 foto) →   │
│  Konten situs                        →   │
│  Pratinjau & terbitkan               →   │
└──────────────────────────────────────────┘
```

Rules:

- Readiness uses only blocking items for first publish; optional enrichment
  (photos, extra services) is not presented as a blocker.
- `Buka sekarang` is derived from hours/timezone; team reachability comes from
  `availability_on`. Show them as separate facts, not one “available” state.
- No services or photos: explain the public effect and offer an optional add
  action; do not fabricate content.
- Profile editor groups identity, location/hours, services, contact options;
  validation stays next to the affected field and preserves input on failure.
- Business/site status language:
  - `Draf` — not published; blockers shown.
  - `Sedang dibangun` — build queued/building.
  - `Terbit` — published and live URL available.
  - `Gagal diterbitkan` — first publish failed, nothing live yet.
  - `Gagal diperbarui` — republish failed; last live version remains.
  - `Ditangguhkan` — suspended by operator; owner cannot republish.
- The build failure card names whether a prior live version still exists and
  offers a safe retry without discarding edits.

### 7.6 Content review and publish preview (owner only)

Content review:

- Header explains “Periksa konten sebelum terbit.”
- Generated/manual fields are editable and grouped: headline, about, services,
  SEO title/description, quick answers.
- Missing facts stay empty; no AI-guessed hours, prices, address, phone, or
  services.
- Regeneration asks before overwriting edited fields.
- The review checkbox is required before publish; publish is disabled while
  edits are unsaved.
- AI unavailable/cap reached: show the reason and allow manual editing or a
  retry; never block the walkthrough on a provider.

Publish preview:

```text
┌──────────────────────────────────────────┐
│  ← Pratinjau & terbitkan                 │
├──────────────────────────────────────────┤
│  [ Sedang dibangun… ]                    │
│  [ Terbitkan situs ]                     │
│  https://demo.lokalaku.example  [Salin]  │
│  ┌────────────────────────────────────┐  │
│  │  Pratinjau situs (demo lokal)      │  │
│  │  Toko Kopi Contoh (Demo)           │  │
│  │  Buka sekarang                     │  │
│  │  [Chat] [Minta callback]           │  │
│  │  Pertanyaan cepat                  │  │
│  │  Tentang                           │  │
│  │  Layanan                           │  │
│  │  Galeri                            │  │
│  │  Jam & lokasi                      │  │
│  │  Kontak                            │  │
│  │  Dibuat dengan Lokalaku            │  │
│  └────────────────────────────────────┘  │
│  Panduan menambahkan tautan ke GBP  ⌄    │
└──────────────────────────────────────────┘
```

- The demo preview is rendered locally from fixtures, not a WebView pointed at
  a real host. `https://demo.lokalaku.example` is a fixture-only string.
- The preview follows PRD §5.2 order exactly: hero (name, category, hero photo,
  open status, primary actions) → quick answers → about → services/products →
  gallery → hours/location → contact options → non-removable footer.
- It is a single-column mobile reading flow at 360–430 dp; missing sections are
  omitted gracefully, not rendered as empty headings.
- The copy-link action and the GBP guide remain available without network.
- Preview states: draft preview, stale preview after edits, building, build
  failed, published, unpublish confirmation, network-independent demo.
- Unpublish shows a confirmation naming the consequence (“Situs akan tidak
  dapat diakses publik; konten tetap disimpan”). Republish recovers.

### 7.7 Team, on-duty, and staff availability

```text
┌──────────────────────────────────────────┐
│  Tim                                     │
├──────────────────────────────────────────┤
│  [ Tambah staf ]                         │
│  Undangan tertunda (1)                   │
│  Andi (Calon Staff) · kedaluwarsa 17 Des │
│  [Cabut]                                 │
│                                          │
│  Anggota                                 │
│  (B) Budi · Pemilik · Siap bertugas      │
│      Notifikasi beres · 12 balasan       │
│  (S) Sari · Staf · Tidak bertugas        │
│      Notifikasi beres · 7 balasan        │
│      [Keluarkan]                         │
└──────────────────────────────────────────┘

Staff Ketersediaan
┌──────────────────────────────────────────┐
│  Ketersediaan                            │
│  Saya siap menerima pesan        [ on ]  │
│  Tim siap menerima pesan                 │
│  Notifikasi beres                        │
│  [Buka pemeriksaan notifikasi]           │
└──────────────────────────────────────────┘
```

Rules:

- The on-duty control is prominent for both roles; staff get a dedicated
  destination, owners can use the context row in Team or the inbox header.
- Toggle optimistically, then reconcile with the server; on failure roll back
  and explain.
- Team reachability means “at least one active member is on duty”, not
  “business is open”.
- Owner can invite (single-use 48 h link + QR, share sheet) and remove a member
  with a confirmation that names immediate access loss. Staff can leave the
  business with the same explicit consequence.
- Max members is a server-side limit; show the limit message, not a dead end.
- Staff never sees Team, invites, activities, or owner-only buttons.
- States: loading, empty member list, no pending invites, invite creation
  success/copy/share, expired/revoked invite recovery, remove success/error,
  toggle saving/error, notification health unknown/problem.

### 7.8 Lainnya, notification health, and insights

- `Lainnya` is a simple grouped list, not a settings dump:
  - Owner: Wawasan, Kesehatan notifikasi, Kontak & balasan, Akun & bahasa.
  - Staff: Kesehatan notifikasi, Akun & bahasa.
- Notification health shows permission, battery optimization, alarm/full-screen
  state, token registration, last successful push, test push, and OEM guidance.
  Unknown states render as unknown, never as false alarms.
- Insights stay secondary: one plain-language digest sentence and a small set
  of time-labelled numbers; label “7 hari terakhir” and explain the measure.
  Never place insights above actionable work.
- Account & bahasa: ID/EN selection, sign out, and the account-deletion entry
  point where production provides it.

---

## 8. Cross-screen state matrix

| State | Queue | Thread | Callback | Business / publish | Team / availability |
|:---|:---|:---|:---|:---|:---|
| Loading | Row skeletons | Message skeletons | Detail skeleton | Readiness/status skeleton | Member/invite skeleton |
| Empty | “Tidak ada pekerjaan baru.” | “Belum ada pesan.” | “Tidak ada permintaan callback.” | “Profil belum lengkap” / no site | “Belum ada anggota lain” |
| Error | Retry queue; callbacks fail independently | Retry thread | Retry detail | Retry load; keep last known | Retry roster |
| Offline / stale | Cached rows + timestamp; mutations disabled | Cached messages + retry send | Cached detail + disabled actions | Cached status; no false publish result | Cached roster; toggle disabled/rollback |
| Success | Row removes/flips | Delivered marker; draft clears | Handled status + snackbar | Published URL / build result | Toggle or invite confirmation |
| Permission denied | No owner-only content | Read-only/closed | Actions unavailable | Owner-only route blocked with explanation | Owner-only route blocked with explanation |

No screen may show a success state before the write is acknowledged. Demo
actions are local and immediate, but the UI must be honest about what a real
service would confirm.

---

## 9. Canonical data mapping (read-only reference)

The mapping below uses the private service schema only as a field reference.
The public repo must not copy or redefine the schema.

### 9.1 Entities and fields

| Surface / displayed value | Canonical source | Notes |
|:---|:---|:---|
| Business identity, address, hours, timezone, category, description | `businesses.name`, `category`, `description`, `address`, `lat`, `lng`, `timezone`, `hours_json` | `hours_json.days` drives weekly hours; holiday note lives with the same JSON |
| Business open status | Derived from `businesses.hours_json` + `timezone` | UI derivation; not a stored “open” column. Fixture clock must be controlled in demo |
| Team reachability | `businesses.availability_on` (derived from active on-duty members) | Never conflate with open hours |
| Business lifecycle | `businesses.status` (`draft`, `published`, `suspended`) | Separate from site build state |
| Site version, build, publication, URL | `sites.version`, `build_status`, `published_at`, `url` | Build state: `queued`, `building`, `done`, `failed` |
| Approved public content | `sites.content_json` | Client review flag is UI state, not a canonical field |
| Service offerings | `services.name`, `price_text`, `note`, `sort` | Existing app model also mirrors services in `settings_json.profile.services`; flag the duplication for `TASK-MOB-043`/implementation, do not treat the mirror as the schema |
| Photos and hero | `photos.storage_key`, `alt_text`, `sort`, `is_hero`, `variants` | Demo has no photo fixtures; render the empty state |
| Member role / duty / status | `business_members.role`, `on_duty`, `off_duty_alerts`, `status`, `joined_at` | Reachability is derived from active + on-duty members |
| Member identity | `profiles.display_name`, `locale` | Team screens use team-visible names; visitors see business name by default |
| Invites | `invites.token_hash`, `role`, `invited_name`, `status`, `expires_at`, `used_at`, `revoked_at` | Status: `pending`, `accepted`, `revoked`, `expired` |
| Visitor identity / block state | `visitors.name`, `contact`, `blocked`, `last_seen_at` | Visitor does not need an account |
| Conversation state | `conversations.status`, `handled_by_user_id`, `unread_owner`, `unanswered_flag`, `last_message_at`, `first_message_at`, `first_reply_at` | `open`/`closed`; unread and unanswered are distinct |
| Entry context | `conversations.entry_source`, `page_context` | Source is `tenant_site`, `discovery`, or `direct_link`; display only if useful to the team |
| Messages | `messages.sender`, `sender_user_id`, `sender_name_snapshot`, `body`, `client_msg_id`, `created_at`, `delivered_at`, `read_at` | Sender: `visitor`, `team`, `system`; system rows are auto-replies |
| Callback | `callbacks.name`, `phone`, `note`, `status`, `created_at`, `handled_at`, `handled_by_user_id`, `visitor_id` | Status: `new`, `handled`, `expired`; expiry is read-only in UI |
| Callback alert state | `callbacks.escalation_stage`, `alerted_at` | Not displayed as raw values; use for “new”/age only |
| Quick replies | `quick_replies.label`, `body`, `sort` | Demo fixtures provide two templates |
| Response settings | `businesses.settings_json.chat` (`expected_reply_minutes`, `whatsapp_enabled`, `tel_enabled`, prefill), `settings_json.profile` (`autoreply_text`, etc.) | Keep namespaces intact when saving |
| Contact numbers | `businesses.whatsapp`, `businesses.contact_phone` | Stored as entered; validate only in UI |
| Insights | Derived from events / activity RPCs; `team_member_activity` for member telemetry | Demo values are synthetic; label period and meaning |
| Notification health | `devices.last_push_ok_at`, probe state, token registration | Unknown must stay unknown |

### 9.2 Key relationships

- One business owns sites, services, photos, memberships, invites, visitors,
  conversations, messages, callbacks, quick replies, and events.
- A conversation belongs to one business and one visitor; it contains messages
  and may have a handler.
- A callback belongs to one business and may link to a visitor; it is a
  separate interaction type even when shown in the same queue.
- Readiness depends on the business profile; publishing depends on the owner
  role, completed profile, and review confirmation.
- Staff role excludes profile, content, publish, team, and insights actions in
  the UI; the service remains authoritative.

### 9.3 Fixture-only values and demo boundaries

| Value | Why it is fixture-only |
|:---|:---|
| `demo-biz-1`, `demo-owner-1`, `demo-staff-1`, `demo-conv-*`, `demo-cb-*` | Synthetic IDs; never sent to production |
| “Toko Kopi Contoh (Demo)”, “Budi (Demo Owner)”, “Sari (Demo Staff)”, visitor names | Clearly labelled synthetic identities |
| `https://demo.lokalaku.example` | Display-only URL; no request is made to it |
| Synthetic phone numbers (`+62 800-…`) | Never dial or message a real person in review |
| Weekly insights numbers and member activity | Static plausible values, not measured data |
| Empty photo list and generated demo content | Simplifies the walkthrough; photo states remain designed |
| Demo banner, Reset/Keluar actions | Demo shell only; never present in authenticated production |
| Controlled clock / relative ages | Fixtures use fixed timestamps; the UI must not imply live freshness |
| Client-side reviewed checkbox | A UI gate; no canonical “reviewed” column is assumed |
| Local tenant-site preview | Composed from fixtures for offline demo; no build worker required |

---

## 10. Mobile, accessibility, and content review

### 10.1 Layout review

- Reviewed at 360, 390, and 430 dp widths. One-handed use keeps primary actions
  at the bottom of the screen or within thumb reach.
- Queue rows remain scannable with large text: title, status, and timestamp
  wrap without horizontal scrolling.
- Bottom navigation is always visible on top-level screens; detail screens use
  a back arrow and preserve the previous scroll position.
- Cards are not nested inside cards. Section separation uses spacing and
  dividers; the tenant-site preview is its own scrollable surface.
- Long business names, visitor names, URLs, and phone numbers ellipsize or wrap
  intentionally; full values remain available through detail/URL display.

### 10.2 Text scaling and touch

- Verify at 130%, 150%, and 200% system text size. No text is clipped, no button
  label truncates to an unusable fragment, and no row action overlaps another.
- Minimum 48 dp targets; icon buttons at least 48×48 dp including padding.
- Spinners replace labels without collapsing the button width.
- Keyboard opening does not hide the composer or the active field; the thread
  scrolls to the newest message.

### 10.3 Contrast and status language

- The provisional pairs in §5.1 meet WCAG AA for normal text (lowest reviewed:
  5.25:1 for forest on mist). Re-verify after `TASK-MOB-043` finalises tokens.
- Pending/attention states use dark text on marigold, never white text.
- Every state has a word and an icon; colour is never the only signal.
- Focus/selected states use both surface and border/indicator changes.

### 10.4 Screen reader and semantics

- Icon-only actions have tooltips and semantic labels (call, WhatsApp, done,
  back, overflow).
- Queue items announce type, name, unanswered/new state, unread state, and age
  in a single useful sentence.
- Live regions are limited to message arrival and send status; avoid announcing
  every list refresh.
- The demo banner is read as a status region, not as an error.

### 10.5 Motion and interaction

- Respect reduced motion; do not auto-open chat, sheets, or full-screen panels.
- Use short fades/expands for state changes; no decorative looping animation.
- Pressed/loading/disabled feedback is immediate to prevent duplicate sends and
  duplicate callback actions.

### 10.6 Copy review

- Bahasa Indonesia is the primary language; English is secondary.
- Use “Pemilik”/“Staf”, not “tenant” or schema terms.
- Distinguish `Buka sekarang` from `Siap menerima pesan`.
- `Terkirim` only after acknowledgement; `Selesai` only after an intentional
  callback completion.
- Dates/times include a relative age where scanning matters; use the user’s
  locale for display without changing stored values.
- Demo labels include “(Demo)” or the banner; never imply synthetic insights
  are real business performance.

### 10.7 Review checklist

| Check | Result | Notes |
|:---|:---:|:---|
| Owner/staff navigation differs by role | ✅ | Owner: Inbox/Bisnis/Tim/Lainnya; staff: Inbox/Ketersediaan/Lainnya |
| Owner-only publish/setup/team actions are separated | ✅ | Hidden from staff navigation; permission state for direct routes |
| Selected demo journey is covered | ✅ | Inbox, thread, callback, business/publish, team/on-duty |
| Tenant-site preview follows PRD §5.2 order | ✅ | Single column, ordered sections, non-removable footer |
| Loading/empty/error/success states defined | ✅ | See §7 and §8 |
| Permission denied, build failure, unanswered, callback new/handled covered | ✅ | Explicit states in §7.2–§7.7 |
| Data mapping uses canonical entities without redefining schema | ✅ | §9; fixture-only values flagged |
| Mobile layout and text scaling reviewed | ✅ | 360/390/430 dp; 200% text target |
| Contrast reviewed | ✅ | Provisional pairs ≥ 5.25:1 for normal text |
| Touch targets and accessibility reviewed | ✅ | ≥ 48 dp; labels, semantics, reduced motion |
| Open questions recorded | ✅ | §11 |

---

## 11. Decisions and open questions

### 11.1 Decision log

| ID | Decision | Alternatives considered | Rationale |
|:---|:---|:---|:---|
| D-01 | Demo entry stays behind debug/`LOKALAKU_DEMO_MODE` and reuses `TASK-MOB-015` | Separate demo app; seeded backend | No credentials, no release risk, smallest surface |
| D-02 | Role-aware bottom navigation: owner Inbox/Bisnis/Tim/Lainnya; staff Inbox/Ketersediaan/Lainnya | Stacked home buttons; separate owner/staff apps | Role clarity, one-handed operation, room for later screens |
| D-03 | Inbox uses `Semua / Chat / Callback` with callbacks as a distinct, actionable item type | Separate top-level callback inbox; one blended list without filters | PRD allows one queue; filters preserve the distinction |
| D-04 | Callback handling gets a detail screen (inline actions may remain on queue rows) | Inline-only actions | Prevents accidental dials; leaves room for note/phone/handled context |
| D-05 | Demo tenant-site preview is rendered locally from fixtures | WebView against `demo.lokalaku.example`; real build worker | Offline walkthrough, no fake network failure |
| D-06 | On-duty toggle lives on Inbox context for both roles, with a staff Ketersediaan destination | Owner-only toggle; settings-only control | Duty is daily operational state, not setup |
| D-07 | `Buka sekarang` and team reachability are always separate labels | Single “available” indicator | PRD/product principles require distinct truths |
| D-08 | Handled callback flips immediately on acknowledged write; no success before acknowledgement | Mark handled on dialer open | Opening the dialer is not proof of completion |
| D-09 | Provisional product-design tokens are used until `TASK-MOB-043` ratifies them | Wait for 043 before designing | User chose to proceed with design; 043 follows and reconciles |
| D-10 | Slices S1–S7 define implementation order for `TASK-MOB-042` | One large implementation change | Keeps review small and testable |

### 11.2 Open questions for `TASK-MOB-043` / implementation

1. Should the demo clock be fixed or should relative ages be computed from
   `DateTime.now()`? Fixed values make screenshots stable but ages will drift.
2. Should the demo include portrait photo fixtures, or keep the empty-photo
   state as the primary walkthrough?
3. The app model stores services in `settings_json.profile.services` while the
   canonical schema has a `services` table. Which representation should the
   demo preview read, and how should `TASK-MOB-043`/`TASK-MOB-042` avoid
   presenting the mirror as canonical?
4. Does the demo need a published site fixture with a local preview, or is the
   draft/publish flow enough? The current fixture is already published
   (`published_at` set) and uses a non-resolving demo URL.
5. Should an expired callback fixture be added so the read-only expired state
   is visible, or keep `new` + `handled` for the first walkthrough?
6. Should the staff demo include the invite-accept path, or only the
   already-joined staff experience?
7. ~~Does the app support dark mode in this milestone?~~ Answered by
   `TASK-MOB-043`: no. The foundation is light-only, and a dark theme is
   deferred with the same semantic token names and a fresh contrast review.
8. Should the callback row actions remain inline in the queue or move entirely
   to the detail screen after S4?
9. What is the exact in-app manual content path when AI generation is
   unavailable? The demo fixtures already contain content; the fallback screen
   still needs a reviewed layout.
10. Should the demo banner be dismissible? Proposed: no, because a hidden demo
    mode risks confusing review notes and screenshots.

### 11.3 Sign-off

Design review is complete, the implementation scope is sliced, and
`TASK-MOB-043` has reconciled the token/primitive baseline with this document.
`TASK-MOB-042` may now start with slice S1.

The remaining open questions in §11.2 are answered or deferred inside the
implementation slice notes as each slice lands. Slices must not introduce a
second design system or a production auth bypass.

---

## 12. Implementation status (`TASK-MOB-042`)

### 12.1 What shipped

| Slice | Delivered | Where |
|:---|:---|:---|
| **S1** | Demo role shell, persistent banner with reset/exit, owner `Inbox/Bisnis/Tim/Lainnya`, staff `Inbox/Ketersediaan/Lainnya`, owner-only guard | `lib/demo/demo_shell.dart`, `lib/app.dart` |
| **S2** | Inbox with `Semua / Chat / Callback` filters, error + empty states, embedded mode for the shell | `lib/screens/inbox_screen.dart` |
| **S3** | Conversation thread, reply, quick replies, claim hint, resolve/block/report (existing screen, unchanged behaviour) | `lib/screens/conversation_screen.dart` |
| **S4** | Callback detail with new/handled/expired states; call/WhatsApp never mark done; inline queue actions retained | `lib/screens/callback_detail_screen.dart` |
| **S5** | Business hub: identity, open status, team reachability, readiness checklist, rows to profile/photos/content/publish | `lib/demo/demo_tabs.dart` |
| **S6** | Local `DemoSitePreview` in PRD §5.2 order, wired into publish preview instead of the WebView; production WebView retained | `lib/demo/demo_site_preview.dart`, `lib/features/publish/publish_screen.dart` |
| **S7** | Team tab (members, coverage, pending invites, manage), staff availability with on-duty toggle, health entry, self-leave | `lib/demo/demo_tabs.dart` |

Strings live in `app_id.arb` / `app_en.arb`; the new screens use the
`TASK-MOB-043` tokens and primitives only (no local colours).

### 12.2 Scope decisions taken during implementation

1. **The shell is demo-scoped.** Production memberships still land on the
   existing `HomeScreen`; `DemoShell` renders only while a `DemoSession` is
   active. This keeps the demo honest without a live auth/bypass change, and
   leaves the production navigation redesign to its own task.
2. **D-04 is implemented.** Callback rows open a detail screen; inline
   Call/WhatsApp/Done remain on the row for speed (open question 8 answered:
   both surfaces, one action model).
3. **The demo clock is the device clock** for `Buka sekarang`/`Tutup`, while
   fixture timestamps stay fixed. Ages are shown as clock times rather than
   "4 menit" so screenshots stay stable (open question 1 answered).
4. **Publish preview is local in demo only.** `PublishScreen` swaps the
   WebView for `DemoSitePreview` when `demoSessionProvider != null`; the
   production WebView path is untouched (D-05 confirmed).
5. **Staff reaching an owner-only surface** (only possible through direct
   construction in tests, since the tabs are absent) render
   `OwnerOnlyNotice` instead of a form that cannot save.
6. **Readiness is non-blocking.** Optional enrichment (photos, extra
   services) is shown as an empty state, never as a publish blocker.

### 12.3 Still deferred

- Expired-callback fixture and photo fixtures (open questions 2 and 5).
- Staff invite-accept walkthrough from inside the demo (open question 6).
- Manual content path when generation is unavailable (open question 9).
- Dark theme and its contrast review (§7 of the foundations doc).
- Production navigation refresh; this task only changed demo presentation.


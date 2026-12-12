# Lokalaku: Product & Technical Requirements

> **Requirement ID Index (traceability):** Tasks and commits reference PRD requirements via `REQ-<DOMAIN>-NNN` IDs defined here. Sub-indexes per domain live in [docs/PROJECT-MAP.md](docs/PROJECT-MAP.md).

| Domain | REQ range | Covers PRD sections |
|---|---|---|
| BACK (Supabase backend) | REQ-BACK-001…021 | §4, §5.1, §5.6–5.11, §5.13, §6.3, §6.9, Appendix A |
| MOB (Flutter app) | REQ-MOB-001…030 | §5.1, §5.7–5.11, §5.13, Appendix A |
| WEB (Astro site + widget) | REQ-WEB-001…005 | §5.2–5.3, §5.7–5.9 |
| WRK (VPS worker) | REQ-WRK-001…002 | §5.1, §5.2 |
| INFRA (VPS, Caddy, coturn, CI, releases) | REQ-INFRA-001…007 | §4, §5.1, §6.2–6.4, §7.2 |
| ADMIN (dashboard) | REQ-ADMIN-001 | §5.13 |
| OPS (requester actions) | REQ-OPS-001…010 | §4.2, §7.5, §8, Appendix A |

- **Document Version:** v0.6 (Reframed around the unified Virtual Walk-in product model; aligned with `ADR-001` through `ADR-006`).
- **Audience:** Product owners, engineers, and coding agents building the system.
- **Primary Market:** Indonesia (Bahasa Indonesia first, English secondary).
- **Normative Language:** **MUST** denotes a mandatory requirement; **SHOULD** denotes a strong default that requires written justification to override; **MAY** denotes an optional capability.

---

## 1. Product Definition

### 1.1 Product Vision

**Lokalaku** is a **Virtual Walk-in platform** for local businesses and service providers.

The core idea is to let consumers virtually access and interact with businesses without physically visiting them. A consumer can discover a business, enter its virtual front door, and interact with its staff through digital channels—messaging, callback requests, voice calls, and eventually virtual queues.

### 1.2 Problem Statement

- **Consumer-side pain:** Consumers searching on Google Search, Google Maps, or for nearby services frequently encounter businesses with no website, a dead website link, an unanswered phone number, or a WhatsApp number that requires copying, saving a contact, and messaging a stranger. Rather than struggling to make contact, consumers give up and choose another business.
- **Business-side pain:** Local SMEs and service providers often lack a proper website, have no reliable way to receive and manage online inquiries across their team, and never see the customers who gave up trying to reach them. When owners or staff are busy on-site, inquiries go unanswered and business listings (hours, contact details) become stale.

### 1.3 Target Users

| User Group | Description | Primary Surface |
|---|---|---|
| **Local Business Owners** | Owners of Indonesian micro, small, and medium enterprises (and later public service units) who need an online presence and reliable customer reachability. | Flutter mobile app (Android first) |
| **Business Staff** | Employees or family members invited by the owner to handle incoming customer inquiries and calls. | Flutter mobile app (Android first) |
| **Consumers (Direct Entry)** | People who find a business via Google Search, Google Maps, or a direct link and want to check info or contact the business without installing an app. | Tenant static website (mobile/desktop browser) |
| **Consumers (Discovery Entry)** *(Planned)* | People looking for nearby businesses or services by location, category, or service type on the Lokalaku platform. | Lokalaku Consumer Platform (future) |
| **Platform Operator (Admin)** | Team operating Lokalaku, monitoring funnel/reliability metrics, managing feature flags, and handling abuse/takedowns. | Admin web dashboard |

### 1.4 Product Positioning

- **Positioning statement:** *"Lokalaku is a Virtual Walk-in platform that helps consumers discover and access local businesses and services online."*
- **Supporting explanation:** *"Businesses get a fast, discoverable website and a reliable way to serve customers online. Consumers can reach businesses directly through their websites or discover nearby services through Lokalaku."*
- **Practical framing:** Lokalaku's primary identity is making businesses reachable and enabling them to serve customers online—not AI hype. AI-assisted text generation is an implementation capability that helps owners draft site content quickly, not the product's core identity.

### 1.5 Core Value Proposition & What Lokalaku Is Not

Lokalaku combines **business presence**, **customer communication**, and **virtual service access** in one shared domain.

Lokalaku is **not** merely:
- An AI website generator or generic small-business website builder.
- A static business directory.
- A conventional marketplace whose primary purpose is buyer-seller checkout transactions.

### 1.6 One Core Domain, Multiple Entry Points

Lokalaku supports **two consumer entry points** that converge on the **same underlying Virtual Walk-in service experience**. Both interfaces read from and write to the same canonical tenant, service, staff, availability, and communication infrastructure—there MUST NOT be duplicate backend domains.

```
Consumer
  │
  ├── Google Search / Google Maps
  │       │
  │       └── Tenant Website (Direct Entry — MVP)
  │
  ├── Lokalaku Discovery Platform (Discovery Entry — Planned)
  │       │
  │       └── Nearby Search / Map / Categories ──► Business Profile
  │
  └── Shared Virtual Walk-in Experience
          │
          ├── Messaging (real-time chat + auto-reply + lead capture)
          ├── Callback Requests (always-available fallback)
          ├── Voice Calls (WebRTC audio — M003)
          └── Virtual Queue (future capability)
                  │
                  ▼
          Tenant Owner / Staff Application (Flutter)
```

### 1.7 Business-First Go-to-Market Strategy

- Initial commercial adoption is **business-first**. Local SMEs gain immediate, standalone value from their Tenant Website (discoverable on Google Search/Maps and shareable directly) without requiring an existing consumer network on Lokalaku.
- The **Lokalaku Consumer Discovery Platform** is NOT a dependency for initial SaaS adoption or monetization. It can be developed incrementally as a second product surface and engineering showcase, initially populated with real pilot tenants rather than requiring a large business network first.

### 1.8 Core Principles

1. **Reachability only counts if someone answers:** Owner alert reliability and honest fallbacks matter more than any visitor-side feature.
2. **Consumers install nothing:** Accessing a tenant website and initiating contact MUST work 100% in the browser without app installation or consumer account creation.
3. **Tenant websites are independently useful:** A business's website MUST deliver full value even if a consumer never visits the Lokalaku discovery platform.
4. **Free tier works without AI:** Any paid AI auto-responder is a post-MVP add-on; core reachability works without AI.
5. **Self-host everything we can:** Avoid managed communication vendors (Twilio, Agora, tawk.to). Allowed managed exceptions are listed in §4.2.
6. **Fast on cheap phones and slow networks:** Generated sites MUST be tiny, static, and mobile-first.

---

## 2. Personas

### 2.1 Business Owner
- **Context:** Runs a local SME (e.g., repair shop, clinic, salon, laundry, catering, local service). Uses an Android phone (often Xiaomi, Oppo, Vivo, or Samsung) with aggressive battery management.
- **Goals:** Publish a credible online presence quickly (<5 minutes), link it to Google Business Profile, never miss a customer inquiry, and delegate inquiries to staff without sharing a personal phone number.
- **Pain:** Doesn't have time or budget for custom web development; misses calls/messages when busy; doesn't know which staff member replied to a customer.

### 2.2 Business Staff
- **Context:** Employee or family member assisting with daily customer inquiries on their own Android phone.
- **Goals:** See incoming chats, callbacks, and calls clearly; know whether a teammate is already handling a conversation; toggle availability on/off when on duty.
- **Constraints:** Should not accidentally modify business profile details, site content, or team membership.

### 2.3 Consumer — Direct Entry (via Search / Maps)
- **Context:** Searching for a specific business or local service on Google Search or Google Maps on a mobile phone.
- **Goals:** Quickly verify if the business is open, see services/prices/location, and ask a question or request a callback/call immediately—without installing an app, creating an account, or saving a WhatsApp number.
- **Expectation:** Fast page load and an honest response or fallback if staff cannot answer immediately.

### 2.4 Consumer — Discovery Entry (via Lokalaku Platform) *(Planned)*
- **Context:** Looking for a nearby service provider by location, category, or need without already knowing a specific business name.
- **Goals:** Browse nearby businesses on a map or list, filter by category/service/availability, inspect a business profile, and immediately message, request a callback, call, or join a virtual queue.

### 2.5 Platform Admin
- **Context:** Lokalaku operator monitoring system health, adoption funnel, push/call reliability, and abuse reports.
- **Goals:** Track funnel conversion and reliability metrics per device brand, manage feature flags, and suspend/takedown abusive tenants.

---

## 3. User Journeys

### 3.1 Journey A: Direct Entry via Tenant Website (MVP Core Loop)

1. **Entry point:** Consumer searches on Google Search or Google Maps (or taps a shared link) and clicks the business's Lokalaku static website URL (`https://{slug}.lokalaku.example`).
2. **Discovery:** The static Astro page loads (<2.5s LCP on 4G). Consumer sees the business name, hero photo, live client-side open/closed status (`"Buka sekarang"` / `"Tutup"`), quick answers, services, hours, and map location.
3. **Business information:** Consumer reads service descriptions, pricing notes, and quick answers; many routine questions are answered without needing to message.
4. **Interaction initiation:** Consumer taps the chat bubble (appears after 3–5s, never auto-opens full screen), submits a **Request callback** form, or (when M003 is enabled and staff are on duty) taps **Call** for a browser-to-store WebRTC audio call. Optional WhatsApp (`wa.me`) or `tel:` links are shown if enabled by the owner.
5. **Staff notification:** Backend creates the conversation/callback/call record and dispatches high-priority data-only FCM pushes to all **on-duty** team members (or falls back to the owner if nobody is on duty). Active app sessions also receive Realtime updates.
6. **Staff handling:**
   - *Chat:* A team member opens the shared inbox; teammates see `"Sedang dibalas oleh {nama}"` (soft claim). First reply sets `handled_by` and dismisses teammates' pending notifications.
   - *Callback:* Appears in the callback inbox; staff taps **Call back**, **WhatsApp**, or **Mark done**.
   - *Voice Call (M003):* Rings all on-duty devices simultaneously; first to answer wins atomically and cancels ringing on other devices (`"Dijawab oleh {nama}"`).
7. **Conversation or service completion:** Team member answers the consumer's question or confirms the service arrangement and marks the conversation/callback resolved.
8. **Failure and fallback behavior:**
   - *No chat reply within N minutes (default 3):* Widget prompts for optional name and WhatsApp/phone number so the owner can follow up; consumer may decline and keep chatting.
   - *No staff on duty or call unanswered after 25s / declined / mic denied:* Widget automatically offers **Request callback** and chat—never silence.
   - *Staff misses alert:* Escalation re-alerts on-duty members at 2 minutes, escalates to owner/opt-in off-duty members at 10 minutes, and includes unhandled items in the daily digest.

### 3.2 Journey B: Discovery Entry via Lokalaku Consumer Platform *(Planned / Post-MVP)*

1. **Entry point:** Consumer opens the Lokalaku Consumer Platform (web/mobile surface).
2. **Discovery:** Consumer searches by keyword, service, or category and views nearby businesses via map and list views, with location/radius and availability filters.
3. **Business information:** Consumer opens a business profile populated from the **same canonical business record** (`businesses`, `services`, `photos`, `availability_on`) that powers the tenant website.
4. **Interaction initiation:** Consumer initiates messaging, a callback request, a voice call, or (when available) joins a virtual queue—using the **same backend endpoints and communication channels** as Journey A.
5. **Staff notification:** Identical to Journey A—high-priority FCM push and Realtime update to the tenant's owner/staff app, carrying context indicating the consumer entered via Lokalaku Discovery.
6. **Staff handling:** Identical to Journey A—handled in the same shared team inbox, callback inbox, or incoming-call UI.
7. **Conversation or service completion:** Identical to Journey A, with future support for virtual queue progression and service completion states.
8. **Failure and fallback behavior:** Identical to Journey A—honest availability indicators, lead capture on unanswered chat, callback fallback when staff are offline or busy, and escalation alerts.

---

## 4. Architecture & Technology Stack

### 4.1 Chosen Stack (Aligned with ADR-001 – ADR-006)

> Note: `ADR-001` superseded the original single-VPS Node/Fastify monolith proposal with hosted **Supabase** + a thin **VPS Worker**.

| Layer | Choice | Notes & ADR |
|---|---|---|
| **Owner/Staff App** | **Flutter** (Dart, Android 8.0+ / API 26+ first), Riverpod | Shared inbox, on-duty toggle, notifications, site builder, WebRTC calls (M003). |
| **Tenant Websites** | **Astro** (static output) + vanilla-JS widget island | One shared template, data-driven per business. Widget speaks Supabase Realtime Phoenix protocol directly within ≤30 KB gz budget ([ADR-002](docs/decisions/ADR-002-widget-island.md)). |
| **Backend Platform** | **Supabase** (`ap-southeast-1` Singapore) | Postgres + PostgREST + RLS, Auth (email magic link, [ADR-003](docs/decisions/ADR-003-auth-magic-link.md)), Realtime, Storage, Edge Functions (Deno/TS), `pg_cron`/`pg_net` ([ADR-001](docs/decisions/ADR-001-supabase-backend.md)). |
| **Chat Transport** | Sync acks + cursor history poll + Realtime presence | `visitor-message` sync ack + `visitor-history` 3s poll while open; team inbox via `postgres_changes` ([ADR-006](docs/decisions/ADR-006-chat-realtime-mechanism.md)). |
| **Site Build & Image Worker** | **VPS Worker** (Node.js/TypeScript, `sharp`) | Polls build jobs, runs Astro static builds, processes responsive WebP images, deploys atomically via symlink swap. |
| **Web Server / TLS** | **Caddy** on VPS | Serves `/srv/sites/{slug}/current`, automatic wildcard/on-demand HTTPS. |
| **Voice Calls *(M003)*** | **WebRTC** (audio-only, Opus) + self-hosted **coturn** | Signaling over Realtime; time-limited HMAC TURN credentials. |
| **Push Notifications** | **Firebase Cloud Messaging (FCM)** HTTP v1 | Data-only high-priority wake-up payload; content fetched from backend. |
| **Backups & Monitoring** | Automated nightly encrypted backups + uptime checks | Off-server copy with verified restore; structured logs and admin metrics. |

### 4.2 Allowed Exceptions to "Self-Host Everything"

- **Supabase** (hosted `ap-southeast-1` per [ADR-001](docs/decisions/ADR-001-supabase-backend.md)).
- **FCM** (and APNs if iOS is added later): required for reliable background wake-up delivery.
- **LLM API** for AI text generation (§5.1): MUST sit behind a provider-agnostic interface with per-owner rate limits.
- App store accounts, DNS, and domain registrar.

Any additional managed service requires a written ADR in `docs/decisions/`.

### 4.3 Domain & Hosting

- Placeholder domain: `lokalaku.example` (final domain is an open ops decision).
- Tenant site URLs: `https://{slug}.lokalaku.example`.
- TURN server: `turn.lokalaku.example` (UDP 3478, TCP 3478, TLS 5349/443).
- Clients MUST fetch endpoints, feature flags, and TURN addresses from a config endpoint (`GET /public/config?site=...` or app config), never hardcode them.

### 4.4 Architectural Rules (Cheap Now, Painful to Retrofit)

1. **`business_id` on every tenant table and event**—enforced via PostgreSQL RLS and verified with `pgTAP` isolation tests.
2. **Database-backed chat state:** Server/function restarts MUST NOT lose conversations; cursor-based history ensures lossless reconnects.
3. **CDN-ready static sites:** Sites are plain static files with build-time config URLs.
4. **Canonical record in DB:** The structured business profile in Postgres is the single source of truth; both Tenant Websites and future Discovery Profiles render from it.

---

## 5. Functional Requirements

### 5.1 Tenant and Business Management (`REQ-BACK-*`, `REQ-MOB-*`, `REQ-WRK-*`)

- **Onboarding & Auth:** Sign-up/login via Supabase Auth email magic link ([ADR-003](docs/decisions/ADR-003-auth-magic-link.md)). A user account can belong to one or more businesses via `business_members` (MVP UI supports one active business; data model supports many). Staff join via invite and skip business setup. First-run flow MUST allow an owner to reach a published site in **under 5 minutes** unaided.
- **Structured Business Profile:** Editable at any time:
  - Business name, category (fixed list + "other"), short description.
  - Address and map pin (`lat`/`lng` set by owner on a map, no paid geocoding required).
  - Opening hours per day + holiday/temporary closure notes + timezone.
  - Services/products list (name, optional price text, optional short note).
  - Individually toggleable contact options: Web chat (default on), Voice call button (default on, active only when available), Request callback (default on), WhatsApp (`wa.me` with pre-filled message), and `tel:` link.
  - Quick answers (pre-filled from profile, editable), auto-reply text, and expected reply time.
- **Photo Capture & Processing:** In-app camera/gallery picker; up to **12 photos** per site in MVP. Client-side compression before upload (max long edge 1600px, JPEG/WebP quality ~80). Worker strips EXIF and generates responsive sizes (e.g., 480/800/1200 px) in WebP. Owner can reorder, delete, set hero image, and edit alt text.
- **AI-Assisted Content Generation:**
  - Provider-agnostic interface returning schema-validated JSON (headline, about, service descriptions, SEO title/meta description, quick-answer suggestions, photo alt text).
  - **Strict grounding rules:** MUST NOT invent hours, prices, addresses, phone numbers, certifications, awards, or services not present in owner input or photos. Leave missing fields empty. Tone: friendly, plain Bahasa Indonesia.
  - **Mandatory owner review:** Publish is blocked until the owner reviews and confirms generated fields. Regeneration MUST NOT overwrite manual edits without confirmation.
  - Cost controls: per-owner daily generation limits, result caching, token usage logging.

### 5.2 Static Website Generation and Publishing (`REQ-WEB-*`, `REQ-WRK-*`, `REQ-BACK-*`)

- **Astro Static Template:** Single-page mobile-first layout in MVP with anchored sections: Hero (name, category, hero photo, client-side `"Buka sekarang / Tutup"` status, primary CTAs) → Quick answers → About → Services/products → Gallery → Hours and location → Contact options → Footer (`"Dibuat dengan Lokalaku"`, non-removable in MVP).
- **Quick Answers:** Expandable FAQ items (e.g., *"Buka jam berapa?"*, *"Di mana lokasinya?"*) so routine questions are answered without chatting.
- **Build & Publish Pipeline:**
  - In-app WebView preview before publishing.
  - Publish enqueues a build job; VPS worker builds the Astro site from canonical DB data, writes atomically to `/srv/sites/{slug}/{version}`, and swaps the `current` symlink.
  - Failed builds MUST NOT take down the live site (previous version remains active).
  - Target: publish/republish live within **60 seconds**.
  - Owner can **unpublish** or delete the site at any time.
  - Slugs MUST be unique, lowercase, validated, and checked against a reserved-word blocklist.

### 5.3 SEO and Business Discoverability (`REQ-WEB-*`, `REQ-BACK-*`, `REQ-MOB-*`, `REQ-OPS-*`)

- **On-Page SEO:** `<title>`, meta description, canonical URL, Open Graph and Twitter tags, semantic headings, `lang="id"`, per-site `sitemap.xml` and `robots.txt`.
- **Structured Data:** JSON-LD `LocalBusiness` (`openingHoursSpecification`, `geo`, `address`, `image`, `sameAs` when available). Site MUST regenerate when hours or contact data change.
- **Google Business Profile (GBP) Integration *(M004 / Slice G, behind approval-gated flag)*:**
  - **Permanent fallback:** Copy-link button + illustrated Bahasa Indonesia guide (*"How to add this link to your Google Business Profile"*) MUST always work independently.
  - **Connected flow (when approved & consented):** Owner-only Google OAuth PKCE connect, location selection, preview-confirmed website link push, hours/phone drift check, daily insights in digest, and review list/reply via `pg_cron` polling ([ADR-004](docs/decisions/ADR-004-gbp-polling.md)). See **Appendix A** for full GBP requirements.

### 5.4 Consumer Discovery *(Post-MVP / Future)*

- Provide a consumer-facing discovery surface where consumers can browse and discover local businesses by category, service type, and availability without needing to know the business name beforehand.
- Discovery MUST read from the same canonical `businesses` and `services` domain and MUST NOT require businesses to opt into a separate catalog.
- Discovery MUST remain optional for business SaaS value: tenant websites operate independently.

### 5.5 Geospatial Search and Map Experience *(Post-MVP / Future)*

- Support location-based search using each business's canonical `lat`/`lng` coordinates and service radius/city.
- Provide synchronized **map and list views** with filters for location, category, service, and live availability (`availability_on`).

### 5.6 Business Profiles (`REQ-BACK-*`)

- Maintain a single canonical business profile in PostgreSQL (`businesses`, `services`, `photos`, `availability_on`) that serves as the source of truth for:
  1. Generating the static Tenant Website.
  2. Rendering the Business Profile in the future Consumer Discovery Platform.
- Real-time operational state (open/closed hours, `availability_on` derived from on-duty staff, expected reply time) is exposed consistently across both entry points.

### 5.7 Messaging (`REQ-BACK-*`, `REQ-MOB-*`, `REQ-WEB-*`)

- **Visitor Chat Widget:**
  - Bubble appears after ~3–5 seconds (configurable); never auto-opens full screen.
  - Anonymous visitor UUID stored in `localStorage` (with cookie fallback); session and history restore on return.
  - First message triggers an instant auto-reply from the owner's template and a high-priority push to the team.
  - Honest status indicator: `"Biasanya membalas dalam ~X menit"` or offline message.
  - **Unanswered lead capture:** If no team reply within N minutes (default 3), prompt for optional name and WhatsApp/phone number; visitor may decline and continue chatting.
  - Works on flaky mobile networks (sync acks + 3s cursor history polling + Realtime presence per [ADR-006](docs/decisions/ADR-006-chat-realtime-mechanism.md)).
- **Shared Team Inbox (Flutter App):**
  - Conversations sorted by latest activity with unread badges and `"unanswered"` marker.
  - **Soft claim:** When a team member opens a conversation and types, teammates see `"Sedang dibalas oleh {nama}"` (presence hint, not a hard lock). First reply sets `handled_by_user_id`.
  - Messages record `sender_user_id` and `sender_name_snapshot` (visible to team; visitors see business name unless configured otherwise).
  - Quick-reply templates, mark resolved, block visitor, report spam.
- **Abuse Controls:** Per-IP and per-visitor rate limits, message length limits, honeypot field, flag-driven proof-of-work (PoW) challenge on suspicious sessions, owner blocklist, and admin blocklist. No third-party CAPTCHA.

### 5.8 Voice Calls *(M003 — Behind Feature Flag & Real-Device Gate)*

- **Browser-to-Store Audio Calls:** WebRTC audio-only (Opus, echo cancellation, noise suppression, auto gain).
- **Visitor UI:** Call button shown only when `availability_on` is true. Displays one-line explanation before `getUserMedia({audio: true})` prompt (*"Ini akan menelepon toko lewat mikrofon HP Anda. Gratis dan nomor Anda tidak dibagikan."*). Shows calling/ringing/connected, mute, hang up, timer.
- **Owner/Staff Multi-Ring:** Incoming call triggers high-priority FCM push + full-screen incoming-call UI over lock screen on **all on-duty devices**. First `call.accept` wins atomically; server sends `call.claimed` to cancel ringing on other devices (`"Dijawab oleh {nama}"`).
- **TURN & Signaling:** Self-hosted `coturn` with short-lived (~10 min) HMAC credentials issued per call; signaling over Supabase Realtime.
- **Fallbacks:** If unanswered after 25s, declined by all ringing members, all members busy, or mic denied, automatically offer **Request callback** and chat.
- **Gate:** MUST remain behind a server-side feature flag (OFF by default) until the §6.2 real-device test matrix passes.

### 5.9 Callback Requests (`REQ-BACK-*`, `REQ-MOB-*`, `REQ-WEB-*`)

- Always available on the widget (even when live calling is disabled or staff are offline) and as an automatic fallback for missed/busy calls.
- Collects visitor name, phone number, and optional note.
- Listed in the app inbox as a distinct item type with actions: **Call back** (opens dialer), **WhatsApp** (opens `wa.me`), **Mark done**.
- Unhandled callbacks follow the same escalation alert ladder as chats.

### 5.10 Staff Management and Availability (`REQ-BACK-*`, `REQ-MOB-*`)

- **Roles:** Fixed `owner` and `staff` roles in MVP (`role` enum allows future `manager` role). Permissions MUST be enforced **server-side** via RLS/RPCs:
  - *Owner + Staff:* View/reply chats & callbacks, answer calls, toggle own on-duty status, use quick replies, mark resolved, block visitors.
  - *Owner only:* Edit profile/photos/content, publish/unpublish/delete site, edit settings/templates, view insights/team activity, invite/remove staff, delete business, manage GBP connection.
- **Inviting & Removing Staff:** Single-use invite link and QR code (48h expiry, revocable, hashed token, rate-limited redemption). Removal takes effect **immediately** (revoke access, unregister device tokens for business, close sessions). Staff can also leave voluntarily. Default max members per business: 5 (configurable server-side).
- **Per-Person On-Duty Toggle:** Prominent `"Saya siap menerima panggilan"` toggle per member. Business `availability_on` is derived server-side (`true` if any active member is on duty).

### 5.11 Notifications (`REQ-BACK-*`, `REQ-MOB-*`)

- **High-Priority FCM Push:** Data-only payload (type, conversation/call ID) so the app builds its own notification/ring and fetches content from the backend.
- **Team Fan-Out & Dismissal:** Alerts all on-duty members (or falls back to owner if none are on duty). When any member opens or replies, teammates' notifications are dismissed via silent push.
- **Escalation Ladder:** Unopened chat/callback re-alerts on-duty members at 2 minutes, escalates to owner and opt-in off-duty members at 10 minutes, then stops and enters the daily digest.
- **Intent Nudges & Digest:** Optional nudge when a visitor opens the chat bubble or taps Call/Callback (never per page view). Daily summary digest push.
- **Notification Health Check:** In-app screen checking notification permission, battery optimization state, exact-alarm/full-screen-intent permission, FCM token freshness, and last successful push. Includes OEM-specific guidance (Xiaomi, Oppo/Realme, Vivo, Samsung) and an on-demand **test push**. Persistent home warning when health check fails.

### 5.12 Virtual Queue and Service Orchestration *(Future Capabilities — Post-MVP)*

- Allow consumers to join a **virtual queue** for a business or service from either the Tenant Website or the Lokalaku Discovery Platform.
- Provide queue position/wait-time visibility to consumers and queue management actions (call next, mark served, no-show) in the Owner/Staff app.
- Explicitly **post-MVP**; design business and availability models so queue state can attach cleanly to `business_id` later.

### 5.13 Administration and Analytics (`REQ-BACK-*`, `REQ-ADMIN-*`, `REQ-MOB-*`)

- **Day-One Event Pipeline:** Log structured `events` with `business_id`, timestamp, and properties covering owner funnel, site interactions, owner response times, call outcomes, team actions, and notification health.
- **Owner Insights:** Weekly summary (visitors, chats opened, median first-reply time, unanswered chats, calls, callbacks) and digest sentence.
- **Admin Dashboard (`admin/`):** Funnel metrics, push/call reliability by device brand, business list, block/suspend/takedown actions, abuse reports, and feature flags (live calls, visitor web push, intent nudges, escalation intervals, PoW/caps).

---

## 6. Non-Functional Requirements

### 6.1 Performance

- **Static Sites:** Total transfer < ~150 KB excluding images on first load; **LCP < 2.5s** on mid-range Android over throttled 4G; no render-blocking JS; widget island **≤ 30 KB gzipped**, loaded `defer` after idle.
- **API & Realtime:** Visitor write Edge Functions p95 < 300ms (watch cold starts); team inbox updates < 2s via `postgres_changes`; visitor message polling at 3s interval while panel is open ([ADR-006](docs/decisions/ADR-006-chat-realtime-mechanism.md)).

### 6.2 Reliability & Real-Device Gate

- **Backups:** Automated nightly encrypted Postgres + storage backups copied off-server, with verified restore.
- **Push Delivery Bar:** Chat push alert arrives within **10 seconds** in ≥ 9/10 attempts on test devices when backgrounded.
- **Live Voice Call Gate (M003):** Real-device matrix across Xiaomi, Oppo/Realme, Samsung, and Vivo (screen locked, app killed, battery saver on, Wi-Fi/4G):
  - Incoming call UI appears within **5 seconds** in ≥ 9/10 attempts per device, AND
  - Two-way audio succeeds in ≥ 9/10 answered calls.

### 6.3 Tenant Isolation, Security, and Privacy

- **Tenant Isolation:** Every business-owned query scoped by `business_id` and enforced via PostgreSQL RLS; mandatory `pgTAP` isolation and role-enforcement tests in every schema task.
- **Transport & Auth:** HTTPS/WSS everywhere (HSTS via Caddy); short-lived JWTs with secure storage in Flutter.
- **Privacy & Compliance:** No call recording, no camera access for visitors (stated in site trust text). Minimal personal data collection; Bahasa Indonesia privacy policy and terms; default 12-month chat retention; owner account/business deletion. Operator MUST verify Indonesia **UU PDP** (including cross-border transfer to `ap-southeast-1` per [ADR-001](docs/decisions/ADR-001-supabase-backend.md)) and **PSE** registration obligations before public launch.
- **Secrets:** Never committed to the repo; stored in environment variables / Supabase Vault.

### 6.4 SEO

- Clean semantic HTML (`lang="id"`), canonical URLs, Open Graph tags, `sitemap.xml`, `robots.txt`, and valid JSON-LD `LocalBusiness` markup verified in CI.

### 6.5 Mobile Compatibility

- Generated sites MUST be mobile-first and usable on low-end Android devices and flaky 3G/4G networks.
- Owner/staff Flutter app targets **Android 8.0+ (API 26+)** first, handling app-killed wake-ups, network switches, and OEM battery restrictions.

### 6.6 Accessibility

- Semantic HTML, sufficient color contrast, editable image alt text, keyboard navigation on web, and **≥ 44px** tap targets.

### 6.7 Availability

- Single-VPS + hosted Supabase MVP targeting **99%+** availability with uptime monitoring and documented deploy/recovery runbooks. Failed site builds or disconnected optional integrations (e.g., GBP) MUST NOT degrade core site serving or messaging.

### 6.8 Notification Reliability

- Handle stale/invalid FCM tokens automatically, provide OEM-specific battery whitelist guidance, and surface a persistent warning when device health checks fail.

### 6.9 Scalability

- Multi-tenant `business_id` partitioning across all tables/events, stateless Edge Functions, CDN-ready static site output, and a shared core domain capable of serving both Tenant Websites and the future Consumer Discovery Platform without schema rewrites.

---

## 7. Scope and Roadmap

### 7.1 Existing Implementation (Verified in Repository)

- **M001 (Core Loop):** 13/13 tasks implemented across `supabase/`, `mobile/`, `site-template/`, `backend/worker/`, and `admin/` (core schema + RLS + `pgTAP`, photo upload/WebP processing, grounded AI generation + review, Astro template + chat widget, owner app inbox/profile/publish/health check, event pipeline, admin dashboard).
- **M002 (Team, Callbacks & Hardening):** 8/8 tasks implemented (staff invites + immediate removal, alert fan-out/dismissal/soft claim/on-duty, callbacks + WhatsApp/`tel:`, abuse hardening with PoW/blocklists/quotas, team & callback UI).
- **M000 (Foundations):** 4 tasks done (`TASK-INFRA-001`, `002`, `005`, `TASK-WRK-001`), 2 in progress (`TASK-INFRA-004` CI, `TASK-INFRA-006` backups).

### 7.2 Current MVP Scope

1. **Direct Entry (Tenant Website):** Astro static site + chat/callback widget + optional WhatsApp/`tel:` links.
2. **Owner/Staff App (Flutter, Android first):** Onboarding, profile/photos, AI-assisted content + mandatory review, publish/unpublish, copy-link guide, team management, on-duty toggle, shared inbox, callback inbox, OEM notification health check, weekly insights/digest.
3. **Backend & Infra:** Supabase (Postgres/RLS, Auth, Realtime, Storage, Edge Functions, `pg_cron`), VPS worker + Caddy, FCM, admin dashboard.
4. **Live Voice Calls (M003):** In MVP scope *behind a feature flag* gated by the §6.2 real-device matrix.
5. **Google Business Profile Integration (M004):** In MVP scope *as a parallel track behind an approval-gated flag*; copy-link remains the permanent fallback.

### 7.3 Next Milestones

- **Complete M000 Gates:** VPS Caddy + coturn provisioning (`TASK-INFRA-003`), CI & backup restore verification (`TASK-INFRA-004`, `006`), and ops prerequisites (`TASK-OPS-001..005`).
- **M003 — Live Voice Calls:** Signaling, `coturn` credential issuance, visitor call UI, full-screen multi-ring incoming call UI, and real-device matrix sign-off.
- **M004 — Google Business Profile Integration:** OAuth PKCE flow, location linking, website push, drift check, insights, and review replies (pending Google API approval & OAuth verification).

### 7.4 Future Capabilities (Post-MVP Roadmap)

- **Lokalaku Consumer Discovery Platform:** Nearby search, map and list views, category/service filtering, and shared business profiles (can pilot with early tenants).
- **Virtual Queue & Service Orchestration:** Queue joining, wait status, and service handoff across both entry points.
- **Other Post-MVP Candidates:** Paid AI auto-responder, `manager` role, chat assignment rules, iOS app, custom domains, consumer inbox/web push, verified public-service accounts, and optional *"claim this page"* growth mechanic (strictly requiring owner verification and no bulk scraping of Google Maps).

### 7.5 Explicitly Out-of-Scope Features

- Generic marketplace features (cart, checkout, payments, billing, escrow).
- Video calls, group calls, and screen sharing.
- Automated creation of new Google Business Profile listings (permanently out of scope; see Appendix A §A.5).
- Custom role/permission builders, ownership transfer, third-party CAPTCHAs, and paid SMS/WhatsApp Business API fallbacks in MVP.

### 7.6 Success & Kill Criteria (To Confirm Before Outreach)

Suggested starting thresholds (`TASK-OPS-001`):
- Of **50 installs**, at least **10** publish a site.
- Of published sites, at least **30%** receive a real visitor chat within 14 days.
- Median owner first-reply time under **10 minutes**.
- At least **30%** of publishing owners open the app on day 14.
- Live calls (when enabled): connection rate **> 85%** while on duty.

---

## 8. Open Decisions & Assumptions

### Resolved via ADRs
- **Backend platform:** Hosted Supabase (`ap-southeast-1`) + VPS worker ([ADR-001](docs/decisions/ADR-001-supabase-backend.md)).
- **Widget island:** Vanilla JS with minimal Realtime client ([ADR-002](docs/decisions/ADR-002-widget-island.md)).
- **Owner auth:** Supabase Auth email magic link ([ADR-003](docs/decisions/ADR-003-auth-magic-link.md)).
- **GBP review notifications:** `pg_cron` polling every 15–30 min ([ADR-004](docs/decisions/ADR-004-gbp-polling.md)).
- **Dev workflow:** Remote-first Supabase dev without local Docker ([ADR-005](docs/decisions/ADR-005-remote-first-dev.md)).
- **Chat realtime:** Sync acks + 3s cursor poll + presence; team via `postgres_changes` ([ADR-006](docs/decisions/ADR-006-chat-realtime-mechanism.md)).

### Open Decisions for the Requester
1. **Production domain name** for tenant sites (`*.lokalaku.example`), TURN, and OAuth consent screen URLs.
2. **LLM provider** and per-owner daily generation limits.
3. **First target city and business segment** for pilot outreach (affects default categories, quick answers, and copy).
4. **Legal review timing:** UU PDP compliance (including Singapore data residency) and PSE registration before public launch.
5. **VPS hosting provider & region** (requires public IP with open UDP ports for `coturn`).
6. **Monetization & limits:** Whether `"Dibuat dengan Lokalaku"` footer removal or >5 staff seats become paid features later.
7. **Staff identity visibility:** Whether visitors see staff names or only the business name (current default: business name).
8. **GBP verification prerequisites:** Which 60+ day old verified Business Profile will be used for Google API access approval, and live dates for OAuth consent/privacy URLs.
9. **Consumer Discovery Platform form factor & timing:** Whether the initial Discovery surface will be web-first (e.g., Astro/web app) or also include a consumer mobile app, and which pilot tenant cohort will seed it.
10. **Virtual Queue scope:** Which business verticals (e.g., clinics, barbershops, repair shops, public services) will drive the first Virtual Queue design.

---

## Appendix A: Google Business Profile Integration (`M004` / Slice G)

### A.1 Status and Principles
- **In MVP scope, gated by Google approval:** Timeline depends on Google API access approval (300 QPM) and OAuth app verification. The copy-link flow (§5.3) is the permanent fallback and MUST always work independently.
- **Owner-granted & owner-role only:** Acts solely via owner Google OAuth consent (PKCE, `business.manage` scope), revocable at any time. Staff never see or use Google features.
- **Ownership safeguard:** Lokalaku MUST NOT hold the owner role on any customer listing or use a shared agency Google account.

### A.2 Access Approval & OAuth Verification (`TASK-OPS-010`)
Requester-owned parallel track:
1. Create Google Cloud project and submit "Application for Basic API Access" using a verified Business Profile active for 60+ days.
2. Verify 300 QPM quota in Cloud Console before enabling for real owners.
3. Configure production OAuth consent screen (live domain, homepage, privacy policy, terms) and complete Google app verification before onboarding real owners.

### A.3 APIs & Polling
- **APIs:** Account Management API, Business Information API (`PATCH` with `updateMask`), Business Profile Performance API, Reviews (My Business v4).
- **Rate limiting & polling:** Shared backend client staying well below 300 QPM with caching and backoff. Reviews polled via `pg_cron` every 15–30 minutes ([ADR-004](docs/decisions/ADR-004-gbp-polling.md)).

### A.4 Phases
- **Phase A:** Connect Google account, select location, preview-confirmed website link push, and hours/phone/website drift check (`"Jam buka di Google berbeda"`).
- **Phase B:** Daily performance insights pulled into owner digest.
- **Phase C:** New review notifications and in-app reply.

### A.5 Out of Scope: Creating Listings
- Lokalaku does **not** create Google listings on behalf of businesses. Unclaimed pages (§7.4) never touch Google.

### A.6 Token Lifecycle & Acceptance Criteria
- Refresh tokens encrypted at rest scoped to `business_id`; daily health check detects `invalid_grant`/revocation and prompts reconnect without retry loops.
- Acceptance criteria: 300 QPM verified; connect → preview → confirm → website push verified on test profile; drift check never writes without confirmation; disconnect revokes token and deletes cached Google data; feature flag OFF leaves all other features unchanged.

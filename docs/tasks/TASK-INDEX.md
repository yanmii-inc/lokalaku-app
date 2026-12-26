# 📋 Lokalaku — Public Client Task Index

> **Scope:** Tracks public client-side work (`WEB` and `MOB`) in this repository
> against [`PRD.md`](../../PRD.md) (v0.6 — Virtual Walk-in platform).  
> Hosted backend (`BACK`), build workers (`WRK`), infrastructure (`INFRA`),
> operator dashboard (`ADMIN`), and operations (`OPS`) tasks are tracked in the
> separate private service repository (`lokalaku-services`). See
> [`docs/open-core-strategy.md`](../open-core-strategy.md).  
> **Routing tier:** 5 (task planning and work breakdown).

---

## Domain Codes

<!-- Keep in sync with docs/PROJECT-MAP.md. -->

| Code | Scope |
|:---|:---|
| `WEB` | `apps/tenant-site/` — Astro static site template + widget island (and future discovery web surface) |
| `MOB` | `apps/owner-app/` — Flutter owner and staff app (Android first) |

## Status Legend

| Symbol | Status | Meaning |
|:---:|:---|:---|
| 📋 | `todo` | Defined, not started |
| 🔄 | `in-progress` | Active development |
| ✅ | `done` | Implemented and verified |
| ⏸️ | `deferred` | Post-MVP roadmap or gated on open decision |
| ❌ | `cancelled` | No longer needed |

## Complexity Legend

| Code | Meaning |
|:---:|:---|
| `S` | Hours |
| `M` | 1–2 days |
| `L` | 3–5 days |
| `XL` | Sprint |

---

# MVP Milestones (Public Client Work)

## M001 — Core Loop (Publish Site + Chat + Alerts)

| Task | Title | REQ | Pri | Cx | Status |
|:---|:---|:---|:---:|:---:|:---:|
| `TASK-WEB-001` | Astro template: SEO, JSON-LD, sections, open status, perf budget | REQ-WEB-001 | 🔴 | L | ✅ |
| `TASK-WEB-002` | Chat widget island: bubble, anonymous session, auto-reply, lead capture | REQ-WEB-002 | 🔴 | L | ✅ |
| `TASK-MOB-001` | App shell: runtime config fetch, i18n (`id`/`en`), Riverpod, client setup | REQ-MOB-001 | 🔴 | S | ✅ |
| `TASK-MOB-002` | Auth: email magic link, session persistence, membership bootstrap | REQ-MOB-002 | 🔴 | M | ✅ |
| `TASK-MOB-003` | Business profile editor: hours, map pin, services, contact toggles | REQ-MOB-003 | 🔴 | L | ✅ |
| `TASK-MOB-004` | Photo capture, client compression, reorder, hero, alt text | REQ-MOB-004 | 🔴 | M | ✅ |
| `TASK-MOB-005` | AI content generation + mandatory review screen | REQ-MOB-005 | 🔴 | M | ✅ |
| `TASK-MOB-006` | Preview WebView, publish, copy-link GBP guide, unpublish | REQ-MOB-006 | 🔴 | M | ✅ |
| `TASK-MOB-007` | Owner inbox + realtime conversation thread | REQ-MOB-007 | 🔴 | L | ✅ |
| `TASK-MOB-008` | Notification health check screen + OEM guidance | REQ-MOB-008 | 🔴 | L | ✅ |
| `TASK-MOB-009` | Weekly insights (light) + digest + settings v1 | REQ-MOB-009 | 🟡 | M | ✅ |

## M002 — Team, Callbacks & MVP Launch Hardening

| Task | Title | REQ | Pri | Cx | Status |
|:---|:---|:---|:---:|:---:|:---:|
| `TASK-WEB-004` | Widget: callback request form, WhatsApp/`tel:` links, intent nudges | REQ-WEB-004 | 🔴 | M | ✅ |
| `TASK-MOB-011` | Team management UI (owner) + staff invite onboarding path | REQ-MOB-011 | 🔴 | L | ✅ |
| `TASK-MOB-012` | Shared inbox UX: soft claim, sender names, per-person on-duty toggle | REQ-MOB-012 | 🔴 | M | ✅ |
| `TASK-MOB-013` | Callback inbox + WhatsApp/`tel:` contact settings | REQ-MOB-013 | 🔴 | S | ✅ |
| `TASK-MOB-014` | Native FCM/OEM plugin wiring, Android OnDuty service, account deletion UI & non-AI Quick Answers edit | REQ-MOB-014 | 🔴 | L | 📋 |
| [TASK-MOB-015](./mob/TASK-MOB-015-fixture-backed-demo-mode.md) | Fixture-backed owner and staff demo mode | — | 🟠 | M | ✅ |
| [TASK-WEB-006](./web/TASK-WEB-006-tenant-site-demo-fixtures.md) | Tenant-site demo fixtures and predictable interactions | — | 🟠 | S | ✅ |
| [TASK-MOB-043](./mob/TASK-MOB-043-owner-app-design-system-foundation.md) | Establish owner-app design-system foundations | — | 🟠 | M | ✅ |
| [TASK-WEB-018](./web/TASK-WEB-018-tenant-site-design-system-foundation.md) | Establish tenant-site design-system foundations | — | 🟠 | M | ✅ |
| [TASK-MOB-041](./mob/TASK-MOB-041-demo-ui-design-review.md) | Design and review owner-app demo UI slices | — | 🟠 | M | ✅ |
| [TASK-WEB-016](./web/TASK-WEB-016-demo-ui-design-review.md) | Design and review tenant-site demo UI | — | 🟠 | S | ✅ |
| [TASK-MOB-042](./mob/TASK-MOB-042-demo-ui-slicing.md) | Implement owner-app demo UI slices | — | 🟠 | L | ✅ |
| [TASK-WEB-017](./web/TASK-WEB-017-demo-ui-slicing.md) | Implement tenant-site demo UI slices | — | 🟠 | M | ✅ |
| [TASK-WEB-019](./web/TASK-WEB-019-tenant-site-data-binding.md) | Bind redesigned tenant site to BusinessData, live status, and widget island | REQ-WEB-001 | 🔴 | M | ✅ |
| [TASK-MOB-044](./mob/TASK-MOB-044-counterline-design-system-overhaul.md) | Overhaul owner-app design system to Counterline (Botanical Atelier) | — | 🟠 | M | ✅ |
| [TASK-MOB-045](./mob/TASK-MOB-045-responsive-counterline-navigation-shell.md) | Build responsive Counterline navigation shell (mobile bar + desktop rail) | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-046](./mob/TASK-MOB-046-revamp-active-chat-ui.md) | Revamp Active Chat & desktop context panel to Counterline UI | REQ-MOB-007 | 🔴 | L | ✅ |
| [TASK-MOB-047](./mob/TASK-MOB-047-revamp-waiting-line-callback-ui.md) | Revamp Waiting Line & callback triage UI to Counterline | REQ-MOB-013 | 🔴 | M | ✅ |
| [TASK-MOB-048](./mob/TASK-MOB-048-customers-directory-ui.md) | Implement Counterline Customers directory (mobile grid + desktop split) | REQ-MOB-007 | 🟠 | M | ✅ |
| [TASK-MOB-049](./mob/TASK-MOB-049-restyle-remaining-owner-screens.md) | Restyle owner setup, publish, team, insights & settings to Counterline | REQ-MOB-003 | 🟠 | M | ✅ |
| [TASK-MOB-051](./mob/TASK-MOB-051-counterline-calls-screen-ui.md) | Implement Counterline Calls screen UI (mobile log + desktop detail) | REQ-MOB-007 | 🔴 | M | ✅ |
| [TASK-MOB-052](./mob/TASK-MOB-052-counterline-feed-screen-ui.md) | Implement Counterline Feed screen UI (mobile timeline + responsive desktop) | REQ-MOB-007 | 🟠 | M | ✅ |
| [TASK-MOB-053](./mob/TASK-MOB-053-remove-fixture-data-and-verification-overclaims.md) | Remove fixture data and verification overclaims from Counterline shell | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-054](./mob/TASK-MOB-054-localize-counterline-shell-copy-and-time.md) | Localize Counterline shell copy, language menu, and locale-aware time | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-055](./mob/TASK-MOB-055-enforce-48dp-touch-targets-and-theme-controls.md) | Enforce 48dp touch targets and themed navigation controls | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-056](./mob/TASK-MOB-056-availability-toggle-and-health-warning-states.md) | Unify availability toggle feedback and notification health states | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-057](./mob/TASK-MOB-057-in-shell-back-feed-detail-and-settings-entry.md) | Handle in-shell Android Back, Feed detail, and Settings entry | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-058](./mob/TASK-MOB-058-restructure-shop-hub-ia-identity-copy.md) | Restructure Shop hub with grouped IA, business identity and copy cleanup | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-059](./mob/TASK-MOB-059-visitor-context-midwidth-fallback.md) | Add visitor context fallback for mid-width and mobile | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-060](./mob/TASK-MOB-060-typography-and-badge-polish.md) | Counterline typography and badge polish | REQ-MOB-001 | 🟠 | M | ✅ |
| [TASK-MOB-061](./mob/TASK-MOB-061-photo-processing-realtime-updates.md) | Replace photo processing polling with business realtime updates | REQ-MOB-004 | 🟠 | M | 📋 |
| [TASK-MOB-062](./mob/TASK-MOB-062-brand-logo-and-hero-management.md) | Separate logo and hero update flows from the photo gallery | REQ-MOB-004 | 🔴 | M | ✅ |
| [TASK-WEB-020](./web/TASK-WEB-020-tenant-site-logo-and-hero-binding.md) | Render business logo separately from hero and gallery on tenant site | REQ-WEB-001 | 🔴 | S | ✅ |

## M003 — Live Voice Calls (Behind Feature Flag + Device Gate)

| Task | Title | REQ | Pri | Cx | Status |
|:---|:---|:---|:---:|:---:|:---:|
| `TASK-WEB-005` | Visitor WebRTC audio call UI + automatic callback fallback | REQ-WEB-005 | 🔴 | L | 🔄 |
| `TASK-MOB-021` | Full-screen lock-screen incoming call UI, multi-ring claim, WebRTC audio | REQ-MOB-021 | 🔴 | XL | 🔄 |
| [TASK-MOB-050](./mob/TASK-MOB-050-counterline-on-call-ui.md) | Implement Counterline full-screen On-Call UI | REQ-MOB-021 | 🔴 | M | ✅ |

## M004 — Google Business Profile (Parallel, Behind Approval-Gated Flag)

| Task | Title | REQ | Pri | Cx | Status |
|:---|:---|:---|:---:|:---:|:---:|
| `TASK-MOB-030` | Owner GBP UI: OAuth connect, location status, drift prompts, insights, reviews | REQ-MOB-030 | 🟠 | L | 📋 |

---

# Post-MVP Roadmap Milestones (Public Client Work)

## M005 — Consumer Discovery Platform (Post-MVP, Gated on PRD §8 #9)

| Task | Title | REQ | Pri | Cx | Status |
|:---|:---|:---|:---:|:---:|:---:|
| `TASK-WEB-010` | Consumer discovery surface: synchronized map/list nearby search & shared business profile | REQ-WEB-010 | 🟠 | XL | ⏸️ |

## M006 — Virtual Queue & Service Orchestration (Post-MVP, Gated on PRD §8 #10)

| Task | Title | REQ | Pri | Cx | Status |
|:---|:---|:---|:---:|:---:|:---:|
| `TASK-WEB-015` | Consumer virtual queue join & live wait status UI (Tenant Website + Discovery) | REQ-WEB-015 | 🟡 | M | ⏸️ |
| `TASK-MOB-040` | Owner/staff live virtual queue management UI | REQ-MOB-040 | 🟡 | M | ⏸️ |

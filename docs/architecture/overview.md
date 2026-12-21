# Architecture overview

## Components in this repository

### `apps/tenant-site` — static business website

Astro static output, one site per business. It ships HTML, CSS, JSON-LD
`LocalBusiness`, `sitemap.xml`, and one small vanilla-JS widget island.

The island speaks to the hosted service over HTTPS for visitor writes and
over WebSocket for realtime updates. It fetches endpoints and feature flags
from a public config endpoint; nothing is hardcoded in a published site.

Performance budget: under 150 KB transfer without images and LCP under
2.5 s on a throttled profile. `apps/tenant-site/budgets.json` holds the
budget. CI checks it.

### `apps/owner-app` — Flutter owner and staff app

Android first, Riverpod for state. Screens: login, business setup, profile
editor, photos, site builder, publish, shared inbox, conversation, callbacks,
team, notification health, map pin picker.

Configuration (API base, realtime URL, feature flags, TURN URL) arrives at
runtime from the config endpoint. No keys are compiled into the app.

## Boundary

```
┌─────────────────────────── public repository ───────────────────────────┐
│  tenant-site (Astro)                 owner-app (Flutter)                │
│         │                                     │                         │
└─────────┼─────────────────────────────────────┼─────────────────────────┘
          │ HTTPS · WSS · WebRTC signaling      │
          ▼                                     ▼
┌────────────────────────── private repository ───────────────────────────┐
│  Postgres + RLS · Auth · Realtime · Storage · Edge Functions            │
│  push dispatch · escalations · tenant provisioning · billing · admin     │
│  workers (site build, image processing) · deployment · operations        │
└──────────────────────────────────────────────────────────────────────────┘
```

Rules:

1. Public code never imports private source.
2. Public code builds without a private checkout.
3. The hosted service may change implementation freely behind the documented
   interface.
4. Contract changes are versioned. A public app declares which contract
   version it speaks.

## Authentication

Owners and staff sign in with an email magic link handled by the hosted
service. The app stores and refreshes the session. Consumers never create an
account: the widget uses an anonymous visitor id in local storage with a
cookie fallback.

## Related decisions

Public ADRs in [`../adr/`](../adr/):

- ADR-001 — owned Rust backend as the backend platform.
- ADR-002 — widget island is vanilla JS with a minimal realtime client.
- ADR-003 — owner auth by email magic link.
- ADR-004 — Google Business Profile polling, not push.
- ADR-006 — chat realtime mechanism (poll + Realtime presence).

Internal development and deployment decisions stay in the private
repository.

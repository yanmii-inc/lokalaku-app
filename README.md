# 🏪 Lokalaku — Open Source

Lokalaku is a **Virtual Walk-in** platform for local businesses. A consumer
finds a business, enters its online front door, and reaches the staff through
chat, callback requests, and (planned) voice calls.

This repository holds the **open-source parts** of Lokalaku:

- the static tenant website template (Astro + vanilla-JS widget),
- the owner and staff app (Flutter),
- shared architecture notes and architecture decision records.

It does **not** hold the hosted service implementation. Lokalaku runs a
hosted backend for tenant provisioning, realtime messaging, push
notification, queue orchestration, voice signaling, billing, and operations.
That code lives in a separate private repository (`lokalaku-services`).

> **Open core, hosted service.** You can read, run, and build every app in
> this repository with local fixtures or with your own backend. The managed
> backend and the commercial features are Lokalaku services.

See [`docs/open-core-strategy.md`](docs/open-core-strategy.md) for what is
open and what is hosted.

---

## What is in this repository

| Path | What it is | Status |
|:---|:---|:---|
| `apps/tenant-site/` | Astro static website template for one business, with a chat/callback widget island (≤ 30 KB gzipped). SEO metadata, JSON-LD, open/closed status, WhatsApp and `tel:` links. | Working |
| `apps/owner-app/` | Flutter app for owners and staff: site builder, shared inbox, callbacks, team, notification health. | Working |
| `packages/` | Shared public packages (UI, API client, contracts, domain types). | Planned — not created yet |
| `docs/` | Product and architecture documentation, public ADRs, development setup. | Working |
| `PRD.md` | Product and technical requirements. | Working |

The consumer discovery application (map and nearby search) and the
`packages/` set are planned. This repository does not create empty
placeholders for them.

---

## What is *not* in this repository

These capabilities need Lokalaku hosted services. They are not open source:

- Tenant provisioning and lifecycle management.
- Database schema, row-level security, and Supabase Edge Functions.
- Realtime messaging orchestration and shared team inbox routing.
- Voice signaling and call session coordination.
- Push notification dispatch and escalation.
- Staff presence, assignment, and queue orchestration implementation.
- Billing, subscription management, and commercial analytics.
- Admin operations, deployment configuration, and internal tooling.

The public apps reach these capabilities only through documented HTTPS and
WebSocket interfaces. No public file imports private source code.

---

## Run the apps

Each app is independent. Run it from its own folder.

```bash
# Tenant website template (Astro)
cd apps/tenant-site
pnpm install
pnpm dev            # http://localhost:4321
pnpm test
pnpm build

# Owner and staff app (Flutter)
cd apps/owner-app
flutter pub get
flutter test
flutter analyze
flutter run
```

Full setup, the three supported development modes, and environment
placeholders: [`docs/development-setup.md`](docs/development-setup.md).

---

## Architecture

```
Consumer browser                          Owner / staff phone
  │  static site + widget island            │  Flutter app
  │                                         │
  ▼                                         ▼
apps/tenant-site                          apps/owner-app
        │  HTTPS + WSS                        │  HTTPS + WSS
        └──────────────┬──────────────────────┘
                       ▼
          Lokalaku hosted services (private)
     Postgres + RLS · Auth · Realtime · Storage · Edge Functions
                       │
                       ├── push notifications
                       └── build and image workers
```

Public code talks to the hosted service through a versioned HTTP/WebSocket
contract. The contract is documented; its implementation is private.

More: [`docs/architecture/overview.md`](docs/architecture/overview.md).

---

## Development modes

1. **Local fixtures** — no network. The tenant site renders sample business
   data; the Flutter app uses its config fixtures.
2. **Local mock API** — point the widget or app at a local fake endpoint.
3. **Hosted sandbox** — point at a Lokalaku sandbox environment with
   credentials you supply.
4. **Backend development** — the private repository consumes public
   contracts. See the private repository `README.md`.

Never commit real keys or endpoints. Use `.env.example` as the template.

---

## Contributing

Commits follow [Conventional Commits](docs/architecture/commit-convention.md).
Scopes: `web` (tenant-site), `mob` (owner-app), `docs`, `workspace`.

---

## License

No license is published yet. The owner must choose one before this
repository is published. Until then, all rights are reserved.

---

**Dibuat dengan ❤️ untuk UMKM Indonesia**

<div align="center">

# 🏪 Lokalaku — Open Source

**A Virtual Walk-in platform for local businesses.**  
*Find a business, step through its online front door, and reach staff via chat, callback requests, and (planned) voice calls.*

[![Astro](https://img.shields.io/badge/Astro-4.16-BC52EE?style=flat-square&logo=astro&logoColor=white)](apps/tenant-site)
[![Flutter](https://img.shields.io/badge/Flutter-Android_First-02569B?style=flat-square&logo=flutter&logoColor=white)](apps/owner-app)
[![Dart](https://img.shields.io/badge/Dart-%5E3.9-0175C2?style=flat-square&logo=dart&logoColor=white)](apps/owner-app)
[![Conventional Commits](https://img.shields.io/badge/Commits-Conventional-FE5196?style=flat-square&logo=conventionalcommits&logoColor=white)](docs/architecture/commit-convention.md)
[![Open Core](https://img.shields.io/badge/Model-Open_Core-2EA44F?style=flat-square)](docs/open-core-strategy.md)

[Repository](#-what-is-in-this-repository) •
[Quick Start](#-quick-start) •
[Architecture](#-architecture) •
[Development Modes](#-development-modes) •
[Documentation](#-documentation) •
[Contributing](#-contributing)

</div>

---

Lokalaku gives Indonesian micro-businesses (UMKM) an instant online front door. A consumer discovers a business, opens its fast static storefront, and connects directly with staff through an embedded chat and callback widget.

This repository contains the **open-source client applications and public architecture**:

- **Static tenant website template** (`apps/tenant-site`) — Astro + vanilla-JS widget island.
- **Owner & staff mobile app** (`apps/owner-app`) — Flutter app for managing storefronts, shared inbox, and callbacks.
- **Public documentation** (`docs/`, `PRD.md`) — architecture overview, ADRs, and development setup.

> [!IMPORTANT]
> **Open core, hosted service.** You can read, run, and build every app in this repository using local fixtures or your own backend. The managed backend (tenant provisioning, realtime messaging, push notifications, queue orchestration, voice signaling, billing, and operations) lives in a separate private repository (`lokalaku-services`).
>
> See [`docs/open-core-strategy.md`](docs/open-core-strategy.md) for the exact open vs. hosted boundary.

---

## 📦 What is in this repository

| Path | Description | Status |
|:---|:---|:---:|
| [`apps/tenant-site/`](apps/tenant-site/README.md) | Astro static website template for a single business with a vanilla-JS chat & callback widget island (`≤ 30 KB` gzipped). Includes SEO metadata, JSON-LD `LocalBusiness`, browser-computed open/closed status, and WhatsApp/`tel:` links. | `Working` |
| [`apps/owner-app/`](apps/owner-app/README.md) | Flutter app for owners and staff: magic-link sign-in, site builder, shared team inbox, callbacks, team invites, on-duty toggle, and Android OEM notification health check. | `Working` |
| `packages/` | Shared public packages (UI, API client, contracts, domain types). | `Planned` |
| [`docs/`](docs/architecture/overview.md) | Product & architecture documentation, public ADRs, and development setup guides. | `Working` |
| [`PRD.md`](PRD.md) | Product and technical requirements (`REQ-*`). | `Working` |

> [!NOTE]
> The consumer discovery application (map and nearby search) and `packages/` are planned. This repository intentionally avoids empty placeholder directories for them.

---

## 🔒 What is *not* in this repository

The following capabilities require Lokalaku hosted services and are **not** open source:

- Tenant provisioning and lifecycle management
- Database schema, row-level security (RLS), and owned Rust backend API services
- Realtime messaging orchestration and shared team inbox routing
- Voice signaling and call session coordination
- Push notification dispatch and escalation
- Staff presence, assignment, and queue orchestration
- Billing, subscription management, and commercial analytics
- Admin operations, deployment configuration, and internal tooling

Public apps communicate with these capabilities strictly over documented **HTTPS** and **WebSocket** interfaces—no public file imports private source code.

---

## 🚀 Quick Start

Each app is independent and runs from its own directory.

### Tenant Website Template (Astro)

```bash
cd apps/tenant-site
pnpm install
pnpm dev            # Start local dev server at http://localhost:4321
pnpm test           # Run behaviour tests + widget size budget check
pnpm lint           # Run astro check
pnpm build          # Build widget bundle + static site
```

### Owner & Staff App (Flutter)

```bash
cd apps/owner-app
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter run
```

> [!TIP]
> For full setup instructions, prerequisites, and environment variable placeholders, see [`docs/development-setup.md`](docs/development-setup.md) and [`.env.example`](.env.example).

---

## 🏗️ Architecture

```mermaid
flowchart TB
    Consumer["🌐 Consumer Browser<br/>Static Site + Widget Island"]
    Owner["📱 Owner / Staff Phone<br/>Flutter App"]

    TenantSite["apps/tenant-site"]
    OwnerApp["apps/owner-app"]

    Services["☁️ Lokalaku Hosted Services (Private)<br/>Postgres + RLS · Auth · Realtime · Storage · Edge Functions"]

    Push["🔔 Push Notifications"]
    Workers["⚙️ Build & Image Workers"]

    Consumer --> TenantSite
    Owner --> OwnerApp

    TenantSite -- "HTTPS + WSS" --> Services
    OwnerApp -- "HTTPS + WSS" --> Services

    Services --> Push
    Services --> Workers
```

Public code interacts with the hosted service exclusively through a versioned HTTP/WebSocket contract. The contract is public; its implementation is private.

Read more in [`docs/architecture/overview.md`](docs/architecture/overview.md).

---

## 🛠️ Development Modes

| Mode | Network Required | Description |
|:---|:---:|:---|
| **1. Local fixtures** | No | `tenant-site` renders sample business data; `owner-app` uses local config fixtures. |
| **2. Local mock API** | Local | Point the widget or Flutter app at a local fake HTTP/WS endpoint. |
| **3. Hosted sandbox** | Yes | Point at a Lokalaku sandbox environment using your own supplied credentials. |
| **4. Backend development** | Local / Cloud | The private repository consumes public contracts (see `lokalaku-services`). |

> [!CAUTION]
> Never commit real API keys, tokens, or internal endpoints. Always use [`.env.example`](.env.example) as a template.

---

## 📚 Documentation

| Document | Topic |
|:---|:---|
| [`PRD.md`](PRD.md) | Product & technical requirements (`REQ-*`) |
| [`docs/open-core-strategy.md`](docs/open-core-strategy.md) | Open vs. hosted boundary |
| [`docs/development-setup.md`](docs/development-setup.md) | Setup guide, dev modes, and env vars |
| [`docs/architecture/overview.md`](docs/architecture/overview.md) | System architecture & public/private contract |
| [`docs/architecture/commit-convention.md`](docs/architecture/commit-convention.md) | Conventional Commits specification |

<details>
<summary><strong>Architecture Decision Records (ADRs)</strong></summary>

- [`ADR-001`](docs/adr/ADR-001-owned-backend.md) — owned Rust backend
- [`ADR-002`](docs/adr/ADR-002-widget-island.md) — Vanilla-JS widget island
- [`ADR-003`](docs/adr/ADR-003-auth-magic-link.md) — Magic-link authentication
- [`ADR-004`](docs/adr/ADR-004-gbp-polling.md) — Google Business Profile polling
- [`ADR-006`](docs/adr/ADR-006-chat-realtime-mechanism.md) — Chat realtime mechanism

</details>

---

## 🤝 Contributing

Commits follow [Conventional Commits](docs/architecture/commit-convention.md) (`<type>(<scope>): <subject>`, max 72 characters).

Allowed scopes: `web` (`tenant-site`), `mob` (`owner-app`), `docs`, `workspace`.

---

## 📄 License

No license is published yet. The owner must choose one before this repository is published. Until then, all rights are reserved.

---

<div align="center">

**Dibuat dengan ❤️ untuk UMKM Indonesia**

</div>

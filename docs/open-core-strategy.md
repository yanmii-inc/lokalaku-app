# Open-core strategy

Lokalaku is one product with two repositories. This document states which
parts are open and how the boundary works.

## Two repositories, one product

| Repository | Visibility | Purpose |
|:---|:---|:---|
| `lokalaku` (this one) | Public | Open-source apps, UI packages, public contracts, public docs. Engineering showcase. |
| `lokalaku-services` | Private | Hosted service implementation, commercial features, deployment, operations. |

The repositories are independent Git repositories in one local workspace.
There are **no git submodules** and no shared checkout.

## What is open

- The tenant website template and its widget island.
- The owner and staff Flutter application.
- Public UI components, the API client, public contracts, and domain types
  (planned `packages/` set).
- Public product documentation and architecture decisions that carry no
  commercial or operational risk.
- Integration examples.

## What is hosted (private)

- The database schema, row-level security, and Edge Functions.
- Tenant provisioning and lifecycle.
- Realtime messaging, voice signaling, notification and queue
  orchestration.
- Billing, subscriptions, commercial analytics.
- Admin tools, workers, deployment configuration, operations, secrets.

The rule for ambiguous parts: **stay private until an owner review says
otherwise.** A component does not become public because it is written in the
same language as a public component.

## How the two sides meet

The public side may use the private side only through documented interfaces:

- HTTPS request/response endpoints.
- WebSocket realtime channels.
- WebRTC signaling messages.
- Documented event payloads.

The private side may consume public code through a versioned package or a
pinned contract version. It must not copy public source as a second source
of truth.

Forbidden, in either direction:

- Git submodules.
- Local path or `file:` dependencies across the two repositories.
- Relative imports that leave the repository.
- Undeclared internal service dependencies.

## Commercial model

The apps are free to read and use. Revenue comes from the hosted service:
tenant hosting, team messaging, call routing, and the paid plans built on
them. Open code makes ownership, audit, and self-hosting of the client side
possible without giving away the service.

## Local development

Both repositories are checked out side by side:

```
lokalaku/            # workspace root, not a repository
├── public/          # this repository
├── private/         # lokalaku-services
└── lokalaku.code-workspace
```

The private repository may use a published public package version. During
active contract work, pin the version and bump it after the public release.

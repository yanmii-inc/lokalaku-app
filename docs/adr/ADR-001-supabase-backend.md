# ADR-001: Supabase as the backend platform

**Status:** Accepted (requester decision, 2026-09-27) · **Supersedes:** PRD §4.1 "self-hosted Node/Fastify monolith" · **Consolidates:** `docs/decisions.md` D-2, D-7, D-15–D-18

## Context

The PRD specifies a self-hosted Node.js/Fastify modular monolith on one VPS. The requester changed the backend platform to Supabase (db, auth, realtime, storage, edge functions).

## Decision

Use hosted **Supabase** (region ap-southeast-1 Singapore, Pro tier):

- **CRUD:** PostgREST behind row-level security (RLS is the security backbone).
- **Auth:** Supabase Auth, email magic link (see ADR-003).
- **Realtime:** Supabase Realtime channels for chat fan-out, presence (soft claim), and WebRTC signaling.
- **Storage:** Supabase Storage with prefix-scoped bucket policies.
- **Custom logic:** edge functions (Deno/TS) — AI generation, publish trigger, FCM send (HTTP v1), visitor writes (rate-limited; anonymous visitors never write tables directly), Google OAuth/token lifecycle (Vault/pgsodium encryption, per-connection advisory lock).
- **Scheduling:** pg_cron/pg_net — escalations, digests, GBP polling, call-timeout sweeps.
- **VPS worker retained** (see REQ-WRK) for filesystem-bound jobs: Astro builds, sharp image processing, site deployment via symlink swap.

## Consequences

- **Positive:** auth, CRUD, realtime, scheduling out of the box; one typed stack (TS + SQL); team builds product, not plumbing.
- **Negative / accepted trade-offs:** managed dependency (SLA, cost, egress); edge-runtime limits (no filesystem/long jobs → worker stays); **data residency in Singapore — UU PDP cross-border transfer rules must be checked by legal** (REQ-OPS); RLS mistakes are security bugs → pgTAP isolation tests are mandatory in the DoD of every schema task.
- **Rejected:** self-hosted Supabase (10+ extra containers to operate for little gain at MVP scale).

## Related

- Feature flags stay in a table with per-business overrides (PRD §10.3).
- Perf budgets (§16) become CI gates to catch edge cold-start latency on visitor writes.

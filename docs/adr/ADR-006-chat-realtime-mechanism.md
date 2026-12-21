# ADR-006: Chat realtime mechanism — presence + synchronous acks + history poll (broadcast deferred)

- **Status:** Accepted
- **Date:** 2026-09-28 (platform defect discovered same day)
- **Deciders:** Buffy (agent); the task doc pre-authorizes the mechanism pick
- **Supersedes:** the broadcast-from-DB assumption in TASK-BACK-007's technical notes
- **Implements:** REQ-BACK-007 (with documented deviations)

## Context

TASK-BACK-007's technical notes offered two mechanism options: broadcast
events from a DB trigger, or Realtime `postgres_changes`. The event contract
(design/01) froze `business:{id}` / `site:{id}` channel topics with payload
shapes, assuming a working broadcast transport.

While wiring migration 40, the hosted dev project failed every broadcast:

```
WARNING:  WarnSendingBroadcastMessage: no partition of relation "messages" found for row
```

Probing established the full picture:

- `realtime.messages` is RANGE(inserted_at) **partitioned with zero
  partitions**; `realtime.send` swallows every failure (`EXCEPTION WHEN
  OTHERS` → warning) so broadcasts fail silently.
- `realtime.send` is invoker-rights with EXECUTE to PUBLIC, and
  `realtime.topic()` exists — fine.
- **`postgres` cannot create objects in the `realtime` schema** (owned by
  `owned-backend_admin`; `postgres` is not superuser, not a member of
  `owned-backend_admin`/`owned-backend_realtime_admin`).
- `CREATE POLICY` on `realtime.messages` **does** work (useful when the
  platform is fixed) — but there are no rows to read.

So broadcast-from-DB is silently dead on this project and unfixable by
migration. Every broadcast-based event (message.new/ack, autoreply, lead
capture, PoW challenges) would no-op in production.

## Decision

Keep the frozen payload shapes (contract §3, version stays `"1"`); swap the
M001 transports:

1. **Send path goes synchronous.** `visitor-message` returns the contract's
   `message.ack` fields, the auto-reply (`autoreply.shown` message shape),
   and — on 403 `pow_required` / 429 — the `pow.challenge` object in the
   response body. Retries stay idempotent across lost responses (the
   function returns the original ack on dedup hit).
2. **Visitor receive path polls.** `visitor-history?after=<cursor>` every
   3 s while the panel is open and the tab visible; on open and on
   visibilitychange the widget polls immediately. Payload shapes are the
   contract shapes. The cursor anchor advances from server timestamps only
   (history rows + ack `created_at`), so restarts are lossless (§7.1).
3. **Typing/presence stays Realtime.** Presence is in-memory in the Realtime
   server — unaffected by the partition defect. The widget tracks
   `{ visitor_id, typing }` on `site:{id}` exactly as contract §4 defines.
   The widget keeps parsing broadcast frames, so when the platform fixes the
   partitions (then add trigger → `realtime.send` + private-channel RLS
   policy on `realtime.messages` — policy creation already verified to work),
   broadcast resumes as a pure additive upgrade.
4. **Team channel (M002) = postgres_changes.** WAL-based, unaffected by the
   partition defect, and the existing member RLS from TASK-BACK-002 provides
   real server-side isolation — pgTAP already asserts it (0020).

## Consequences

- **Positive:** every visitor-facing chat behavior works today on the dev
  project; restart-safety is structural (DB cursor, no event loss on
  reconnect); no dead code shipped (no dormant triggers); the poll rides an
  existing read path with an indexed query.
- **Negative:** team→visitor latency is up to 3 s + fetch (vs the 2 s
  broadcast budget in PRD §16) — acceptable for the visitor side (AC1's 2 s
  budget governs the team direction); a 3 s poll per open panel is a
  per-visitor load line-item for ADMIN-001 capacity planning.

## Platform-defect follow-up (required)

File with owned Rust backend support: the dev project's `realtime.messages` has no
partitions and no `realtime.refresh_partitions` function. Until fixed, any
RLS policy on realtime.messages is inert and any broadcast trigger would
silently drop. Reference the warning above; the probe statements are in this
ADR's context.

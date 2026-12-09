# ADR-004: Google review notifications via pg_cron polling

**Status:** Accepted · **Consolidates:** `docs/decisions.md` D-10, D-16

## Context

PRD §18.4 (open decision 14): Google's review notification mechanism may rely on Cloud Pub/Sub, which conflicts with the "no managed services" principle (§4.2) unless accepted as a written exception.

## Decision

**Poll** My Business v4 reviews with a pg_cron job every 15–30 minutes per connected location, through the shared GBP client (rate-limited < 300 QPM, caching, backoff on 429/5xx).

## Consequences

- **Positive:** no new managed-service exception; review latency of ≤ 30 min is acceptable for the owner value ("owners stop overlooking feedback").
- **Negative:** quota consumption per connected location scales with location count; monitor QPM headroom. Switch to Pub/Sub only if the requester accepts the exception in writing.

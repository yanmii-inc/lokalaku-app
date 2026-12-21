# ADR-002: Widget island is vanilla JS with a minimal realtime client

**Status:** Accepted · **Consolidates:** `docs/decisions.md` D-6

## Context

The generated site's interactive island (chat + call widget) must stay under ~30 KB gzipped (PRD §8.1). Full `owned-backend-js` is ~25 KB+ gz before any widget code.

## Decision

Write the island in vanilla JS and speak owned Rust backend Realtime's Phoenix protocol (WSS) directly with a hand-rolled minimal client: subscribe, broadcast, presence — nothing else. The widget fetches endpoints/flags from `GET /public/config?site=...`; nothing hardcoded (PRD §4.3).

## Consequences

- **Positive:** smallest possible payload; no framework runtime; budget verifiable in CI.
- **Negative:** we own a thin protocol client; if owned Rust backend changes the realtime protocol this breaks (pin and monitor). Revisit to `owned-backend-js` only if the budget allows.

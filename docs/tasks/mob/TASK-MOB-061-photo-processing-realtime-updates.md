---
id: TASK-MOB-061
title: "Replace photo processing polling with business realtime updates"
milestone: M002
prd_ref: "REQ-MOB-004"
app: owner-app
status: todo
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-BACK-018
assigned_to: null
---

# TASK-MOB-061: Replace photo processing polling with business realtime updates

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-004](../../PRD.md)  
> **Backend dependency:** private `TASK-BACK-018` (photo processing realtime events)

---

## Objective

Subscribe the owner-app to the `business:{businessId}` realtime channel and refresh photos on `photo.processed` / `photo.failed`, replacing the 2-second polling loop whenever a realtime connection is available.

---

## Context

`PhotosScreen` currently polls `photosProvider` every 2 seconds while any photo lacks variants (`_syncPollTimer` in `lib/screens/photos_screen.dart`). This was added as a stopgap because the worker did not publish processing completion. Runtime config already exposes `realtime_url` (`lib/config.dart`, injected by `private/scripts/dev-config-server.sh`), and the backend WebSocket gateway already supports the authenticated `business:{id}` topic. The owner-app has no realtime WebSocket client yet. `TASK-BACK-018` adds the worker events.

---

## Acceptance Criteria

- [ ] AC1: The app opens a WebSocket connection to the configured `realtime_url` using the active session token, joins `business:{businessId}` for the open business, and cleanly leaves/closes on dispose or business change. It works on Flutter web and mobile.
- [ ] AC2: On `photo.processed` or `photo.failed` for the active business, the photos list refreshes immediately without waiting for a poll tick; the UI shows processed variants or a clear failure state as appropriate. Unknown events are ignored safely.
- [ ] AC3: On reconnect or app resume, the app refetches the photo list to cover events missed while disconnected. Polling runs only as a bounded fallback when realtime config is missing or the connection is unavailable, and stops/resumes appropriately once the socket joins. Manual refresh still works.
- [ ] AC4: Tests with a fake realtime client cover join/auth handshake, event-triggered refresh, reconnect/reload, dispose/cleanup, and fallback polling. Existing photo tests stay green, `flutter analyze` passes, and the web build compiles with the WebSocket dependency.

---

## Technical Notes

- Follow patterns in: `lib/config.dart` (`realtimeUrl`), `lib/screens/photos_screen.dart` (`_syncPollTimer`, provider invalidation), `lib/data/photo_repository.dart`, `lib/services/rust_api_client.dart` (auth token access), and existing tests in `test/photos_screen_test.dart`.
- Backend protocol reference: `private/backend/crates/api/src/realtime.rs` — frames use `topic`, `event` (`phx_join` / `phx_leave` / server broadcasts), `payload`, `ref`; the server replies with `phx_reply`. Event payloads/names come from `TASK-BACK-018`.
- Add a minimal WebSocket client dependency compatible with web and native (e.g. `web_socket_channel`); keep connection per active business/screen, not per photo.
- Do NOT: hardcode the WebSocket URL, leave background polling running after the socket joins, break environments without a realtime URL, or refactor chat/other polling in this task.
- Related files: `lib/screens/photos_screen.dart`, `lib/config.dart`, a new realtime service under `lib/services/`, `lib/data/photo_repository.dart`, `pubspec.yaml`, `test/photos_screen_test.dart`, and new realtime tests.
- Run after completing: `cd apps/owner-app && flutter pub get && flutter analyze && flutter test test/photos_screen_test.dart test/photo_models_test.dart test/rust_api_client_test.dart`.

---

## Out of Scope

- Backend event emission, gateway auth, or protocol changes (private `TASK-BACK-018`).
- Migrating chat, callbacks, feed, or calls to realtime.
- Push notifications for photo processing.

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see `docs/PROJECT-MAP.md` for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

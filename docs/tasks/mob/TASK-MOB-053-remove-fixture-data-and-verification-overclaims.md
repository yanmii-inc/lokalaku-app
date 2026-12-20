---
id: TASK-MOB-053
title: "Remove fixture data and verification overclaims from Counterline shell"
milestone: M002
prd_ref: "REQ-MOB-007"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies: []
assigned_to: null
---

# TASK-MOB-053: Remove fixture data and verification overclaims from Counterline shell

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-007](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Make the production Counterline shell show real business, profile and conversation data instead of Cedar St. Optical fixture defaults, and stop presenting contact-on-file as identity verification (feedback F1, F12).

---

## Context

`home_screen.dart`, `waiting_line_view.dart`, `active_chat_view.dart` and `feed_view.dart` leak fixture strings ("Cedar St. Optical", "412 Cedar St, Downtown", "0.3 mi", "Web Chat", "Near Cedar St. Optical") and hardcode `verified: true` for incoming callbacks. Real businesses and visitors can see false identity, location and channel claims, and location sharing can send a fabricated address.

---

## Acceptance Criteria

- [x] AC1: Production widgets contain no hardcoded Cedar St. Optical / 412 Cedar St fixture fallbacks; business name comes from the active business profile (with an explicit unknown placeholder when missing), call sessions use the real business name, Feed posts use the active business identity, and dossier location/distance/channel render real data or explicit unavailable states.
- [x] AC2: Share location is disabled or omitted when no real address exists; no fabricated fallback address can be sent.
- [x] AC3: Verification wording no longer overclaims: callbacks are not hardcoded verified, and Counterline verification labels/filters refer to contact on file vs no contact (or a real verification signal) instead of asserting identity verification.
- [x] AC4: Widget tests cover missing profile/address/name states, callback verification neutrality, and assert fixture strings do not appear in production flows; goldens refreshed.

---

## Technical Notes

- Follow patterns in: `lib/data/profile_repository.dart` (`profileProvider`), `lib/data/chat_models.dart`, `lib/screens/home_screen.dart`, `lib/screens/waiting_line_view.dart`, `lib/screens/active_chat_view.dart`, `lib/screens/feed_view.dart`.
- Do NOT: remove fixture fixtures used only by demo repositories; do NOT break call/chat contracts.
- Related files: `lib/screens/home_screen.dart`, `lib/screens/waiting_line_view.dart`, `lib/screens/active_chat_view.dart`, `lib/screens/feed_view.dart`, `test/waiting_line_test.dart`, `test/home_shell_test.dart`, `test/counterline_golden_test.dart`, `test/goldens/`.
- Run after completing: `cd apps/owner-app && flutter analyze && flutter test` (update goldens where visuals change).

---

## Out of Scope

- Not responsible for: real business switching persistence, localization of new copy (covered by sibling feedback tasks), or backend/schema changes.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [x] GitHub issue closed _(if one was created)_

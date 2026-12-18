---
id: TASK-MOB-051
title: "Implement Counterline Calls screen UI (mobile log + desktop detail)"
milestone: M002
prd_ref: "REQ-MOB-007"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-044
  - TASK-MOB-045
  - TASK-MOB-048
assigned_to: null
---

# TASK-MOB-051: Implement Counterline Calls screen UI (mobile log + desktop detail)

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-007](../../PRD.md)  
> **Design Doc:** Figma `Calls Mobile` (4:2) and `Calls Desktop` (4:223) in file `1A1RPvHbibKFvipXEVe5Xt`, Counterline design system
> [counterline_design_system.md](../../design/demo-ui/mockup/counterline_design_system.md)

---

## Objective

Replace the Calls tab placeholder with the Counterline Calls screen: a mobile call log with counter availability, search, direction filters, avatar tones and verification badges, plus a desktop split view with the selected call summary, quick metrics, call history and counter note.

---

## Context

The shell already routes the Calls destination (`shell-nav-calls` on mobile, `rail-nav-calls` on desktop) to a placeholder callback hub. This task ships the calls log screen matching the Figma Calls frames, backed by a deterministic call-log repository (demo fixtures for Cedar St. Optical, `calls` table mapping in production) and wires the row/call-back actions into the existing On-Call preview and chat navigation.

---

## Acceptance Criteria

- [x] AC1: Mobile view renders the sticky Counterline header (Counter availability switch, `Calls` title + count badge, subtitle, search capsule, filter chips `All` / `Missed (N)` / `Incoming` / `Outgoing`) and the `Recent` call log with avatars, verification badges, direction icons, missed styling, and per-row call action.
- [x] AC2: Desktop view renders the 420px call log pane and the 784px detail pane with the pine-banded call summary card, quick metrics (`Direction`, `Ring Time`, `Audio Quality`), `Call History with <name>` card, and `Counter Note` card, with row selection updating the detail.
- [x] AC3: Search, direction/missed filters, availability toggle, `Open Chat`, and `Call Back` / row call actions work deterministically and preserve the existing On-Call and chat navigation contracts; `id`/`en` copy is localized.
- [x] AC4: Widget tests cover mobile list/filter/search/action, desktop selection/detail actions, and empty/error states; golden parity tests cover mobile and desktop Calls.

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/screens/customers_screen.dart`, `waiting_line_view.dart`, `apps/owner-app/lib/data/callback_repository.dart`, `apps/owner-app/lib/demo/demo_fixtures.dart`.
- Do NOT: add new edge functions or change the callbacks/voice-call contracts; derive production rows from the existing `calls` table and demo rows from `DemoFixtureStore`.
- Related files: `apps/owner-app/lib/screens/calls_view.dart`, `lib/data/call_log_models.dart`, `lib/data/call_log_repository.dart`, `lib/design_system/counterline_icons.dart`, `lib/screens/home_screen.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, `apps/owner-app/test/`.
- Run after completing: `cd apps/owner-app && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: real call signaling/WebRTC plumbing or production call-log retention policies (`TASK-MOB-021`).

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [x] GitHub issue closed _(if one was created)_

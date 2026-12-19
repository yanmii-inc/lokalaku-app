---
id: TASK-MOB-056
title: "Unify availability toggle feedback and notification health states"
milestone: M002
prd_ref: "REQ-MOB-008"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-054
assigned_to: null
---

# TASK-MOB-056: Unify availability toggle feedback and notification health states

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-008](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Give Counter availability one consistent optimistic toggle with pending, rollback and error feedback, and keep notification-health warnings visible with a clear CTA in non-healthy states (feedback F7, F16).

---

## Context

`waiting_line_view.dart`'s `_toggleOnline` has no catch/SnackBar and ignores `_togglingDuty`; it duplicates `OnDutyToggle` in `home_screen.dart`, which already implements optimistic state, rollback and an error SnackBar. `_healthWarning` renders only for `data + unhealthy`, silently vanishing on unknown/error/loading and lacking a chevron/button cue.

---

## Acceptance Criteria

- [ ] AC1: One shared availability toggle/controller powers both the Waiting Line header and `OnDutyToggle`; it uses a themed Material `Switch` with Semantics `toggled`, optimistically shows the new state, disables/progresses while saving, and rolls back with a localized SnackBar on failure (including service monitor start/stop).
- [ ] AC2: Notification-health banner shows for unhealthy, unknown, error and loading states (or at minimum never hides unknown/error); it includes an explicit CTA/chevron, button semantics, and tap opens `NotificationHealthScreen`; error state offers retry/open action.
- [ ] AC3: Tests cover toggle success, failure rollback + SnackBar, pending disabled state, and health banner visibility for unknown/error/healthy states.
- [ ] AC4: `flutter analyze` and tests pass; goldens refreshed.

---

## Technical Notes

- Follow patterns in: `lib/screens/home_screen.dart` (`OnDutyToggle`, `_healthWarning`), `lib/screens/waiting_line_view.dart`, `lib/services/on_duty_service_monitor.dart`, `lib/data/team_repository.dart`.
- Do NOT: keep two divergent toggle implementations; do NOT hide warnings on transient provider errors.
- Related files: `lib/screens/home_screen.dart`, `lib/screens/waiting_line_view.dart`, new shared toggle widget if extracted, `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, `test/on_duty_test.dart`, `test/home_shell_test.dart`, `test/waiting_line_test.dart`, `test/design_system_test.dart`.
- Run after completing: `cd apps/owner-app && flutter gen-l10n && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: changing Android OnDuty service or push permission logic; not redesigning `NotificationHealthScreen`.

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

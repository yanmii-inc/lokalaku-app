---
id: TASK-MOB-055
title: "Enforce 48dp touch targets and themed navigation controls"
milestone: M002
prd_ref: "REQ-MOB-001"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-054
assigned_to: null
---

# TASK-MOB-055: Enforce 48dp touch targets and themed navigation controls

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-001](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Bring every Counterline interactive control up to the 48dp Android minimum hit region and align hand-rolled nav/toggle controls with themed Material 3 behavior and semantics (feedback F3, F18).

---

## Context

Mobile nav items are ~40dp tall, rail buttons 44x44dp, the availability toggle hit area is 24dp high, chat back is ~32dp, mobile voice call 40x40dp, and filter pills/composer controls are below 48dp. Bespoke nav buttons also bypass Material state/semantics behavior.

---

## Acceptance Criteria

- [ ] AC1: All shell, queue, chat, dossier and hub interactive controls expose at least 48x48dp hit regions: mobile nav items, rail buttons, availability row, Decline/Accept, chat back, mobile voice call, filter pills, composer attach/send/mic, quick reply chips and hub rows.
- [ ] AC2: Nav controls use shared themed Material interaction/semantics (button, selected, label, focus/pressed states, tooltips) and a single selected visual treatment; no bespoke control bypasses theme tokens.
- [ ] AC3: Widget tests assert `tester.getSize` >= 48 on representative controls at mobile and desktop widths, and semantics labels/selected flags are present.
- [ ] AC4: `flutter analyze` and tests pass; goldens refreshed for changed sizing.

---

## Technical Notes

- Follow patterns in: `lib/design_system/app_primitives.dart`, `lib/design_system/app_theme.dart`, `lib/screens/home_screen.dart`, `lib/screens/waiting_line_view.dart`, `lib/screens/active_chat_view.dart`, `lib/screens/feed_view.dart`.
- Do NOT: shrink visual pills below readability; use padding/invisible hit regions or Material controls to reach 48dp without breaking layout.
- Related files: `lib/screens/home_screen.dart`, `lib/screens/waiting_line_view.dart`, `lib/screens/active_chat_view.dart`, `lib/screens/feed_view.dart`, `lib/design_system/app_primitives.dart`, `test/home_shell_test.dart`, `test/waiting_line_test.dart`, `test/design_system_test.dart`, `test/goldens/`.
- Run after completing: `cd apps/owner-app && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: changing the information architecture or moving destinations; not auditing legacy screens outside the Counterline shell.

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

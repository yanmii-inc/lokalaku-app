---
id: TASK-MOB-060
title: "Counterline typography and badge polish"
milestone: M002
prd_ref: "REQ-MOB-001"
app: owner-app
status: done
priority: low
complexity: S
github_issue: null
dependencies:
  - TASK-MOB-055
  - TASK-MOB-058
assigned_to: null
---

# TASK-MOB-060: Counterline typography and badge polish

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-001](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Finish the remaining visual typography pass: remove sub-11sp count badge overrides, improve secondary text/timestamp readability, and keep badge/pill hierarchy consistent (feedback F15 plus visual issue 10).

---

## Context

Rail badges use 9sp and bottom-nav badges 10sp (below `monoSm` 11sp), secondary previews/timestamps/subtitles are very small and low contrast on cream, and the dossier/queue count pills look tiny beside serif headings.

---

## Acceptance Criteria

- [x] AC1: Rail/bottom-nav/count badges use at least 11sp with comfortable padding and pill height (no 9sp/10sp overrides), tabular mono figures retained.
- [x] AC2: Queue previews, timestamps, chat subtitles and dossier tile labels meet a readable minimum (>=12sp where body copy, timestamps remain mono and legible) with adequate contrast against their surfaces.
- [x] AC3: Section label, badge and count-pill sizing is consistent across queue, chat and dossier; text does not clip or overflow at 1.3x text scale in the sampled shell.
- [x] AC4: Widget tests assert badge text sizes >=11 and no overflow; goldens refreshed.

---

## Technical Notes

- Follow patterns in: `lib/design_system/app_theme.dart` (`AppTypography`), `lib/screens/home_screen.dart` (`_MobileNavButton`, `_RailNavButton`), `lib/screens/waiting_line_view.dart`, `lib/screens/active_chat_view.dart`.
- Do NOT: change brand palette or font families; keep readability over decorative small sizes.
- Related files: `lib/design_system/app_theme.dart`, `lib/screens/home_screen.dart`, `lib/screens/waiting_line_view.dart`, `lib/screens/active_chat_view.dart`, `test/design_system_test.dart`, `test/counterline_golden_test.dart`, `test/goldens/`.
- Run after completing: `cd apps/owner-app && flutter analyze && flutter test` (update goldens).

---

## Out of Scope

- Not responsible for: redesigning page composition or adding new screens.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

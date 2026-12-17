---
id: TASK-MOB-044
title: "Overhaul owner-app design system to Counterline (Botanical Atelier)"
milestone: M002
prd_ref: "—"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-043
assigned_to: null
---

# TASK-MOB-044: Overhaul owner-app design system to Counterline (Botanical Atelier)

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (UI revamp design system; no direct product requirement)  
> **Design Doc:** [counterline_design_system.md](../../design/demo-ui/mockup/counterline_design_system.md)

---

## Objective

Replace the interim `TASK-MOB-043` design-system tokens and theme in `apps/owner-app/lib/design_system/` with the Counterline (*Botanical Atelier*) light and dark themes, typography scale, spacing/radii tokens, motion tokens, custom stroke icons, and reusable primitives.

---

## Context

The new owner-app mockups in `docs/design/demo-ui/mockup/` introduce the Counterline design system: warm alabaster linen (`#F5F2EB`), deep botanical pine (`#0E4D36`), burnished terracotta-amber (`#B85014` / `#FCEAD9`), creamy ivory cards (`#FFFDF9`), and dark-mode surfaces (`#111412` / `#93D5AE`). It also specifies Fraunces (display/headline), Plus Jakarta Sans (title/body/label), Source Code Pro (tabular-nums timestamps, wait times, call timers), and custom `1.75px` rounded-stroke icons instead of generic Material Symbols.

---

## Acceptance Criteria

- [x] AC1: `apps/owner-app/lib/design_system/` defines all Counterline light and dark color tokens (`primary`, `secondary`, `tertiary`, `error`, `verified`, `warning`, `success`, and surface container hierarchy), 4px/8px spacing tokens, Crisp Counter radii (`4/8/10/12/16/full`), and motion durations (`100ms`, `220ms`, `150ms`) with reduced-motion support.
- [x] AC2: `AppTheme.light()` and `AppTheme.dark()` are wired into `MaterialApp` (`app.dart`), bundling or loading Fraunces, Plus Jakarta Sans, and Source Code Pro (`tabularFigures`) for the typography scale.
- [x] AC3: Reusable primitives (primary/secondary/pill buttons, tonal cards with hairline rings, verified/unverified badges, avatars, text fields, empty states) and custom `1.75px` stroke Counterline icons are implemented without external component libraries.
- [x] AC4: Widget tests verify light and dark theme tokens, tabular-numeral styles, primitive interactive/disabled/error states, and existing `apps/owner-app` tests pass.

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/design_system/app_theme.dart`, `app_primitives.dart`, and `docs/design/demo-ui/mockup/counterline_design_system.md`.
- Do NOT: break existing screen compilation before follow-up screen tasks (`TASK-MOB-045`–`TASK-MOB-050`) land; keep backward-compatible aliases or update call sites cleanly if needed.
- Related files: `apps/owner-app/lib/design_system/`, `apps/owner-app/lib/app.dart`, `apps/owner-app/pubspec.yaml`, `apps/owner-app/test/`.
- Run after completing: `cd apps/owner-app && flutter test` and `cd apps/owner-app && flutter analyze`.

---

## Out of Scope

- Not responsible for: implementing the new screen layouts or navigation shell (`TASK-MOB-045`–`TASK-MOB-050`).

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [x] GitHub issue closed _(if one was created)_

---
id: TASK-MOB-043
title: "Establish owner-app design-system foundations"
milestone: M002
prd_ref: "—"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies: []
assigned_to: null
---

# TASK-MOB-043: Establish owner-app design-system foundations

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (technical UI foundation; no direct product requirement)  
> **Design Doc:** `docs/design/demo-ui/owner-app-foundations.md`

---

## Objective

Document and implement a small, reusable Flutter design-system baseline for the owner-app demo screens.

---

## Context

The demo UI should share consistent color, type, spacing, shape, and interaction patterns rather than styling each screen independently. Keep the scope to foundations needed by the demo and align with established app identity.

---

## Acceptance Criteria

- [x] AC1: A concise foundation spec records semantic color, typography, spacing, shape, and elevation tokens, including light/dark behavior if supported by the app.
- [x] AC2: The app exposes reusable theme configuration and a small set of demo-needed primitives, such as buttons, fields, surfaces, and status/empty-state treatment.
- [x] AC3: Widget tests verify representative token/theme and primitive behavior, including a disabled or error state; existing app tests continue to pass.

---

## Technical Notes

- Follow patterns in: existing Flutter theme setup, Material 3 usage, and app-wide widgets.
- Do NOT: redesign every existing screen, add a third-party component library, or change product behavior/API contracts.
- Related files: `apps/owner-app/lib/` theme/shared UI areas; `docs/design/demo-ui/owner-app-foundations.md`.
- Run after completing: `cd apps/owner-app && flutter test` and `flutter analyze`.

---

## Out of Scope

- Not responsible for: the demo screen layouts themselves, backend integration, or a full rebrand.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [x] GitHub issue closed _(if one was created)_ — none: `github_issue: null`, no issue was created

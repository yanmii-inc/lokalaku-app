---
id: TASK-MOB-042
title: "Implement owner-app demo UI slices"
milestone: M002
prd_ref: "—"
app: owner-app
status: done
priority: medium
complexity: L
github_issue: null
dependencies:
  - TASK-MOB-015
  - TASK-MOB-043
  - TASK-MOB-041
assigned_to: null
---

# TASK-MOB-042: Implement owner-app demo UI slices

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (local demo UI implementation; no direct product requirement)  
> **Design Doc:** `docs/design/demo-ui/owner-app.md`

---

## Objective

Implement the approved owner/staff demo walkthrough as small, reviewable UI slices backed by demo fixtures.

---

## Context

Build against the reviewed UX/UI design, information architecture, and screen-to-schema mapping in `TASK-MOB-041`, plus `TASK-MOB-015` local fixtures. Keep slices independently reviewable and avoid making the walkthrough contingent on real backend credentials or native push setup.

---

## Acceptance Criteria

- [x] AC1: Approved user flows, navigation, information architecture, screen layouts, and role-sensitive actions from `TASK-MOB-041` are implemented in incremental, reviewable slices using demo-only data/services.
- [x] AC2: Screens match the reviewed mobile layouts and include agreed loading, empty, error, and success states; controls remain usable with text scaling and accessibility features.
- [x] AC3: Widget tests cover primary navigation/actions and at least one empty or error state; demo actions do not write to production services.

---

## Technical Notes

- Follow patterns in: the approved `docs/design/demo-ui/owner-app.md` UX/UI and screen-to-schema mapping, Flutter routing, Riverpod state management, and widget tests.
- Do NOT: bypass auth in production, add real credentials, or change backend contracts to support demo presentation.
- Related files: `apps/owner-app/` and the reviewed demo design.
- Run after completing: `cd apps/owner-app && flutter test` and `flutter analyze`.

---

## Out of Scope

- Not responsible for: live backend integration, native FCM/OEM release gates, or unrelated production UX redesign.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [x] GitHub issue closed _(if one was created)_ — none: `github_issue: null`, no issue was created

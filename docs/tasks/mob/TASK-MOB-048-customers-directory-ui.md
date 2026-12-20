---
id: TASK-MOB-048
title: "Implement Counterline Customers directory (mobile grid + desktop split)"
milestone: M002
prd_ref: "REQ-MOB-007"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-044
  - TASK-MOB-045
assigned_to: null
---

# TASK-MOB-048: Implement Counterline Customers directory (mobile grid + desktop split)

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-007](../../PRD.md)  
> **Design Doc:** [customers_plain_grid_mobile](../../design/demo-ui/mockup/customers_plain_grid_mobile/code.html), [customers_light_navbar_desktop](../../design/demo-ui/mockup/customers_light_navbar_desktop/code.html)

---

## Objective

Build the Customers tab in `apps/owner-app/` matching the Counterline mobile plain-grid and desktop split-detail mockups, with search, verification filters, and one-tap navigation into active chat.

---

## Context

The `customers_plain_grid_mobile` and `customers_light_navbar_desktop` mockups introduce a dedicated Customers directory where staff can browse visitors/customers, filter by `All` / `Verified` / `Unverified`, search by name or topic, and inspect recent interactions and shared media before jumping into chat.

---

## Acceptance Criteria

- [ ] AC1: Mobile view renders the sticky search header, filter chips (`All`, `Verified (N)`, `Unverified`), and responsive avatar grid with verified pine badges.
- [ ] AC2: Desktop view renders the split directory list alongside a customer detail pane showing verified badge, `Recent Interactions`, `Shared Media & Notes`, and an `Open Chat` primary pill button.
- [ ] AC3: Search and filter state updates the visible customer list deterministically from existing visitor/conversation/callback data and demo fixtures (`TASK-MOB-015`).
- [ ] AC4: Widget tests cover search/filter behavior, desktop selection/detail rendering, and empty/no-match state.

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/data/chat_models.dart`, `apps/owner-app/lib/demo/demo_fixtures.dart`, and `customers_*` mockups.
- Do NOT: add new private backend endpoints; derive the customer list from existing conversation/visitor/callback repositories or demo fixtures.
- Related files: `apps/owner-app/lib/screens/`, `apps/owner-app/lib/data/`, `apps/owner-app/test/`.
- Run after completing: `cd apps/owner-app && flutter test` and `cd apps/owner-app && flutter analyze`.

---

## Out of Scope

- Not responsible for: CRM/loyalty workflows or editing visitor records beyond existing conversation/callback flows.

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

---
id: TASK-MOB-045
title: "Build responsive Counterline navigation shell (mobile bar + desktop rail)"
milestone: M002
prd_ref: "REQ-MOB-001"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-044
assigned_to: null
---

# TASK-MOB-045: Build responsive Counterline navigation shell (mobile bar + desktop rail)

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-001](../../PRD.md)  
> **Design Doc:** [counterline_design_system.md](../../design/demo-ui/mockup/counterline_design_system.md)

---

## Objective

Replace the `HomeScreen` action-list launcher with the responsive Counterline workspace shell: a persistent light bottom navigation bar on mobile and a deep-pine left navigation rail with multi-pane layout on desktop/tablet.

---

## Context

The mockups (`active_chat_light_navbar_mobile`, `waiting_line_light_navbar_mobile`, `active_chat_light_navbar_desktop`, `customers_light_navbar_desktop`) organize the daily staff workspace around three primary destinations—Active Chat, Waiting Line (with numeric badge), and Customers—plus an `Online / Away` availability toggle and access to owner management tools (business setup, site publish, team, insights, settings) gated by role per PRD §5.10.

---

## Acceptance Criteria

- [ ] AC1: On mobile widths (`< 840dp`), the shell renders a persistent light bottom navigation bar with `Active Chat`, `Waiting Line` (with unread/waiting numeric badge), and `Customers`, plus top-bar `Online / Away` toggle and access to owner/staff management screens.
- [ ] AC2: On desktop/tablet widths (`>= 840dp` / `1280px` reference), the shell renders the deep-pine (`#0E4D36`) left navigation rail and multi-pane workspace container (queue/list pane + center stage + optional right context pane).
- [ ] AC3: Role-gating per PRD §5.10 is preserved: owners can reach setup, publish, team, insights, and settings; staff see workspace tabs, notification health check, and self-leave/account controls; demo-mode banner (`TASK-MOB-015`) remains accessible.
- [ ] AC4: Widget tests verify mobile vs desktop breakpoint switching, role-gated navigation visibility (owner vs staff), and badge/status toggle rendering.

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/screens/home_screen.dart`, `apps/owner-app/lib/demo/demo_shell.dart`, and the navbars in `docs/design/demo-ui/mockup/*/`.
- Do NOT: remove access to existing owner-only screens (`profile_editor_screen.dart`, `photos_screen.dart`, `generation_screen.dart`, `publish_screen.dart`, `team_screen.dart`, `insights_screen.dart`, `settings_screen.dart`).
- Related files: `apps/owner-app/lib/screens/home_screen.dart`, `apps/owner-app/lib/app.dart`, `apps/owner-app/lib/l10n/`.
- Run after completing: `cd apps/owner-app && flutter test` and `cd apps/owner-app && flutter analyze`.

---

## Out of Scope

- Not responsible for: internal layouts of Active Chat (`TASK-MOB-046`), Waiting Line (`TASK-MOB-047`), Customers (`TASK-MOB-048`), or full-screen On-Call (`TASK-MOB-050`).

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

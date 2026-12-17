---
id: TASK-MOB-049
title: "Restyle owner setup, publish, team, insights & settings to Counterline"
milestone: M002
prd_ref: "REQ-MOB-003"
app: owner-app
status: todo
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-044
  - TASK-MOB-045
assigned_to: null
---

# TASK-MOB-049: Restyle owner setup, publish, team, insights & settings to Counterline

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-003](../../PRD.md)  
> **Design Doc:** [counterline_design_system.md](../../design/demo-ui/mockup/counterline_design_system.md)

---

## Objective

Apply the Counterline theme, typography, warm tonal cards, hairline rings, and custom icons across all remaining `apps/owner-app/` screens (auth, business setup, profile, photos, AI generation, publish, team, insights, settings, notification health, and demo shell) for visual consistency.

---

## Context

While the core workspace mockups focus on Active Chat, Waiting Line, Customers, and On-Call, the existing owner-app includes onboarding, business profile/photo editing, AI review, site publish, team invites, insights, notification health, and settings. Restyling these screens to Counterline ensures the entire app shares one cohesive *Botanical Atelier* visual language.

---

## Acceptance Criteria

- [ ] AC1: Auth/onboarding (`login_screen.dart`, `invite_accept_screen.dart`, `business_setup_screen.dart`) and owner management screens (`profile_editor_screen.dart`, `photos_screen.dart`, `generation_screen.dart`, `publish_screen.dart`, `team_screen.dart`, `insights_screen.dart`, `settings_screen.dart`, `notification_health_screen.dart`) adopt Counterline surfaces, Fraunces/Plus Jakarta Sans typography, and Counterline primitives.
- [ ] AC2: `demo_shell.dart` and `demo_site_preview.dart` reflect Counterline tokens and controls without altering demo fixture behavior (`TASK-MOB-015`).
- [ ] AC3: All existing screen behaviors, role gates (PRD §5.10), and `id`/`en` localizations remain intact in both light and dark modes.
- [ ] AC4: Existing widget tests for these screens pass, with updated/added assertions for Counterline rendering and at least one error/empty state.

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/design_system/` (`TASK-MOB-044`) and existing screen/controller separation.
- Do NOT: change API payloads, routing logic, or PRD business rules while restyling.
- Related files: `apps/owner-app/lib/screens/`, `apps/owner-app/lib/features/`, `apps/owner-app/lib/demo/`, `apps/owner-app/test/`.
- Run after completing: `cd apps/owner-app && flutter test` and `cd apps/owner-app && flutter analyze`.

---

## Out of Scope

- Not responsible for: new product features (e.g., `TASK-MOB-014` native FCM/OEM wiring or `TASK-MOB-030` GBP UI).

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

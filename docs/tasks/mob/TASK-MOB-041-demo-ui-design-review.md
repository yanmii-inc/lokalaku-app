---
id: TASK-MOB-041
title: "Design and review owner-app demo UI slices"
milestone: M002
prd_ref: "—"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-015
  - TASK-MOB-043
assigned_to: null
---

# TASK-MOB-041: Design and review owner-app demo UI slices

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (local demo UI design; no direct product requirement)  
> **Design Doc:** `docs/design/demo-ui/owner-app.md`

---

## Objective

Define and review the end-to-end UX and UI for a focused owner/staff demo, including user flows, information architecture, navigation, screen layouts, interaction states, and visual design before implementation begins.

---

## Context

The demo should make the existing core product loop easy to understand without depending on release-gated services. Treat PRD §5.1, §5.2, §5.7, §5.9, and §5.10 as product requirements. Use the canonical service schema as a read-only source of truth; do not invent fields or imply client-side permission rules.

---

## Acceptance Criteria

- [x] AC1: The design doc maps owner and staff goals into an end-to-end flow, information architecture, entry points, navigation, and screen inventory; owner-only setup/publishing actions are distinguished from shared staff inbox actions per PRD §5.10.
- [x] AC2: Screen layouts and annotated states cover the selected demo journey: business profile/setup and publish preview; team/on-duty context; shared inbox and conversation reply; callback handling. The tenant-site preview follows the PRD §5.2 section order and mobile-first layout.
- [x] AC3: A data mapping links each screen and displayed/actionable value to its canonical entities and fields: `businesses`, `sites`, `services`, `photos`, `business_members`/`profiles`/`invites`, `visitors`, `conversations`, `messages`, and `callbacks`. It records relevant statuses and relationships, flags any fixture-only values, and does not copy or redefine the private schema.
- [x] AC4: Each flow documents loading, empty, error, and success states where applicable, including permission-denied, publish/build failure, unanswered conversation, and callback-new/handled states; role-sensitive actions match PRD permissions.
- [x] AC5: Review confirms mobile layout, text scaling, contrast, touch targets, accessibility, and PRD alignment; open questions and design decisions are recorded before slicing starts.

---

## Technical Notes

- Follow patterns in: PRD §5.1, §5.2, §5.7, §5.9, and §5.10; the foundation tokens/components from `TASK-MOB-043`; and synthetic data from `TASK-MOB-015`.
- Schema alignment: consult the canonical private service schema/migrations for field names, relationships, enums, and ownership; record a concise screen-to-entity mapping in the public design doc without copying private implementation details.
- Do NOT: implement production screens or change backend/API contracts in this design task.
- Related files: `PRD.md`; `docs/design/demo-ui/owner-app.md`; canonical service schema for reference only.
- Run after completing: design review; no code test command applies.

---

## Out of Scope

- Not responsible for: implementing screens, wiring live services, or production release QA.

---

## Definition of Done

- [x] Design spec and review notes are complete
- [x] Design decisions and remaining questions are recorded
- [x] Implementation scope is ready to slice into reviewable increments
- [x] `TASK-INDEX.md` status updated to `done`
- [x] GitHub issue closed _(if one was created)_ — none: `github_issue: null`, no issue was created

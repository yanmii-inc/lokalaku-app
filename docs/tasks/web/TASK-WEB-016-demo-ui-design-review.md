---
id: TASK-WEB-016
title: "Design and review tenant-site demo UI"
milestone: M002
prd_ref: "—"
app: tenant-site
status: done
priority: medium
complexity: S
github_issue: null
dependencies:
  - TASK-WEB-006
assigned_to: null
---

# TASK-WEB-016: Design and review tenant-site demo UI

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (local demo UI design; no direct product requirement)  
> **Design Doc:** [`docs/design/lokalaku-mvp-prototype/`](../../design/lokalaku-mvp-prototype/) — `calm_local_tenant_design_system.md` and the 390/768/1440 px landing page references

---

## Objective

Specify and review the tenant-site demo experience across user goals, information architecture, page/widget navigation, responsive layout, interaction states, and visual design before implementation.

---

## Context

The demo should show the visitor side of the core loop with deterministic synthetic content and no production service dependency. Treat PRD §5.2, §5.6, §5.7, and §5.9 as product requirements. Use the canonical service schema as a read-only source of truth; do not invent fields or expose internal data to visitors.

---

## Acceptance Criteria

- [x] AC1: The design doc defines the visitor goals, page information architecture, anchored section order, content hierarchy, and how the chat/callback widget is entered and dismissed, following PRD §5.2 and §5.7.
- [x] AC2: Page and widget layouts cover the sample business profile, quick answers, about, services, gallery, hours/location, contact options, chat, and callback request/confirmation using WEB-006 fixtures; voice-call UI remains outside this task because it is M003-gated.
- [x] AC3: A data mapping connects displayed content and interaction outcomes to canonical entities/fields, including `businesses`, `sites.content_json`, `services`, `photos`, `visitors`, `conversations`, `messages`, and `callbacks`; relevant relationships/statuses and fixture-only values are identified without copying or redefining the private schema.
- [x] AC4: Responsive behavior is specified for narrow mobile and desktop widths, including section navigation/anchors, widget placement, keyboard flow, and overflow handling; loading, empty, error, and success states are included where applicable.
- [x] AC5: Review covers PRD alignment, keyboard interaction, focus visibility, contrast, accessible labels, and content hierarchy; unresolved questions and decisions are recorded before slicing starts.

---

## Technical Notes

- Follow patterns in: PRD §5.2, §5.6, §5.7, and §5.9; the existing Astro tenant-site template/widget; foundation tokens/primitives from `TASK-WEB-018`; and synthetic data from `TASK-WEB-006`.
- Schema alignment: consult the canonical private service schema/migrations for field names, relationships, and status values; record a concise screen-to-entity mapping in the public design doc without copying private implementation details.
- Do NOT: implement production behavior, alter public endpoint contracts, or include deploy configuration.
- Related files: `PRD.md`; `docs/design/lokalaku-mvp-prototype/`; canonical service schema for reference only.
- Run after completing: design review; no code test command applies.

---

## Out of Scope

- Not responsible for: implementing the page/widget, changing backend services, or production deployment.

---

## Definition of Done

- [x] Design spec and review notes are complete
- [x] Responsive and accessibility decisions are recorded
- [x] Implementation scope is ready to slice into reviewable increments
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

---
id: TASK-WEB-018
title: "Establish tenant-site design-system foundations"
milestone: M002
prd_ref: "—"
app: tenant-site
status: done
priority: medium
complexity: M
github_issue: null
dependencies: []
assigned_to: null
---

# TASK-WEB-018: Establish tenant-site design-system foundations

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (technical UI foundation; no direct product requirement)  
> **Design Doc:** [`docs/design/lokalaku-mvp-prototype/calm_local_tenant_design_system.md`](../../design/lokalaku-mvp-prototype/calm_local_tenant_design_system.md)

---

## Objective

Document and implement a small, reusable CSS design-system baseline for the tenant-site demo page and widget.

---

## Context

The demo page and widget need a consistent visual language that works across responsive layouts and can be reused by later UI slices. Keep the foundation aligned with the existing tenant-site identity and performance budget.

---

## Acceptance Criteria

- [x] AC1: A concise foundation spec records semantic color, typography, spacing, shape, and elevation tokens, including contrast expectations.
- [x] AC2: Reusable CSS tokens and lightweight primitives cover demo-needed controls, surfaces, and widget states without adding a UI framework.
- [x] AC3: Tests verify token/primitives are available and representative states render accessibly; existing tenant-site tests and build continue to pass.

---

## Technical Notes

- Follow patterns in: existing Astro styles, widget CSS, and design tokens; preserve the tenant-site performance budget.
- Do NOT: introduce a component framework, redesign unrelated production pages, or add deploy configuration.
- Related files: `apps/tenant-site/src/` styles/components; `apps/tenant-site/tailwind.config.mjs`; `docs/design/lokalaku-mvp-prototype/calm_local_tenant_design_system.md`.
- Run after completing: `cd apps/tenant-site && pnpm test && pnpm lint && pnpm build`.

---

## Out of Scope

- Not responsible for: building the demo page or widget interactions, backend changes, or a full rebrand.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

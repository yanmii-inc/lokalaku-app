---
id: TASK-WEB-020
title: "Render business logo separately from hero and gallery on tenant site"
milestone: M002
prd_ref: "REQ-WEB-001"
app: tenant-site
status: done
priority: high
complexity: S
github_issue: null
dependencies:
  - TASK-BACK-019
assigned_to: null
---

# TASK-WEB-020: Render business logo separately from hero and gallery on tenant site

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening
> **Backend dependency:** private `TASK-BACK-019`

---

## Objective

Use the backend's dedicated `logo` object for tenant-site logo slots instead of reusing the hero photo, while keeping hero and gallery rendering unchanged.

---

## Context

`src/pages/index.astro` currently sets `logoUrl = hero.src`, so changing a logo is impossible without changing the hero. `BusinessData` has no logo field. The backend now exposes `logo: { src, alt, ... } | null` and excludes logo rows from `photos`.

---

## Acceptance Criteria

- [x] AC1: `BusinessData` includes an optional `logo` field; `index.astro` uses `business.logo?.src` with the bundled `/images/logo.jpg` fallback for every logo slot (header, overlapping avatar, sections) and never derives logo from the hero.
- [x] AC2: Hero and gallery still derive from `business.photos` (`is_hero` then first), with existing fallback behavior preserved; sample/demo fixtures include an explicit logo.
- [x] AC3: Tenant-site tests/build pass (`pnpm test`, including `astro check`/build) and verify logo and hero use distinct sources.

---

## Technical Notes

- Files: `src/data/business.ts`, `src/data/demo.ts`, `src/pages/index.astro`, `tests/*`.
- Do NOT change the embedded widget or data shape of `photos`.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated
- [x] `pnpm test` passes
- [x] `pnpm lint` passes
- [x] `TASK-INDEX.md` status updated to `done`

---
id: TASK-WEB-019
title: "Bind redesigned tenant site to BusinessData, live status, and widget island"
milestone: M002
prd_ref: "REQ-WEB-001"
app: tenant-site
status: in-progress
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-WEB-017
assigned_to: null
---

# TASK-WEB-019: Bind redesigned tenant site to BusinessData, live status, and widget island

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** REQ-WEB-001 — Astro template: SEO, JSON-LD, sections, open status, perf budget  
> **Design Doc:** [`docs/design/lokalaku-mvp-prototype/`](../../design/lokalaku-mvp-prototype/)

---

## Objective

Make the redesigned static tenant page render its content from `BusinessData`, show the real open/closed status, and load the real `widget.js` island. Remove the hardcoded demo content and the inline demo chat from the page.

---

## Context

The Senja Calm redesign (`TASK-WEB-017`) replaced the template with a demo slice. The page now shows fixed text, fixed photos, and an inline chat script. It no longer reads `getBusinessData()`, does not use `src/lib/open-status.ts`, and does not load `public/widget.js`. This breaks PRD §4.1, §5.2, and §5.4:

- Sites are static HTML built by the worker from canonical DB data (`business.input.json`).
- Open/closed status is computed in the browser from the business timezone and hours.
- The chat, callback, and contact actions live in the widget island, and the page builds with zero JS when `widget` is absent.

`TASK-WEB-006` demo mode (`LOKALAKU_DEMO=true` or `1` → `demoBusiness`) must stay opt-in. Normal builds keep production behavior. No server-side rendering is added.

---

## Acceptance Criteria

- [ ] AC1: `src/pages/index.astro` renders every section (hero, quick answers, about, services, gallery, hours and location, contact options, footer) from `BusinessData`, with no hardcoded business copy, prices, hours, or photo URLs left in the page.
- [ ] AC2: SEO title, meta description, canonical URL, and JSON-LD come from the same `BusinessData` object as the visible content.
- [ ] AC3: The open/closed badge uses `src/lib/open-status.ts` with the business timezone, `hours`, and `holiday_note`. It shows the correct state for open, closed, and holiday-note cases.
- [ ] AC4: The page loads `public/widget.js` with widget config when `BusinessData.widget` exists. When it is absent, the page builds with no island script and no inline chat code.
- [ ] AC5: Demo mode stays opt-in and uses deterministic fixtures without production network requests. The default build uses the normal business data path.
- [ ] AC6: Tests cover data-driven rendering, open/closed status cases, widget present and absent, and demo mode. `pnpm test`, `pnpm lint`, and `pnpm build` pass.

---

## Technical Notes

- Follow patterns in: `src/data/business.ts`, `src/data/demo.ts`, `src/lib/open-status.ts`, `src/lib/structured-data.ts`, the existing `public/widget.js` contract, and `tests/seo.test.ts`.
- Keep the output static. Do not add an SSR adapter or a runtime data fetch in the page HTML.
- Update existing tests that expect the old hardcoded strings.
- Related files: `apps/tenant-site/src/pages/index.astro`, `apps/tenant-site/src/data/`, `apps/tenant-site/src/lib/`, `apps/tenant-site/tests/`.
- Run after completing: `cd apps/tenant-site && pnpm test && pnpm lint && pnpm build`.

---

## Out of Scope

- Not responsible for: backend or worker build pipeline changes, deploy configuration, or design changes to the page layout.
- Not responsible for: adding new widget features or changing the widget API contract.

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

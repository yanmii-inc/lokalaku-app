---
id: TASK-WEB-017
title: "Implement tenant-site demo UI slices"
milestone: M002
prd_ref: "—"
app: tenant-site
status: done
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-WEB-006
  - TASK-WEB-018
  - TASK-WEB-016
assigned_to: null
---

# TASK-WEB-017: Implement tenant-site demo UI slices

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (local demo UI implementation; no direct product requirement)  
> **Design Doc:** [`docs/design/lokalaku-mvp-prototype/`](../../design/lokalaku-mvp-prototype/) — `calm_local_tenant_design_system.md` and the 390/768/1440 px landing page references

---

## Objective

Implement the approved tenant-site demo experience as small, reviewable UI slices backed by deterministic synthetic fixtures.

---

## Context

Build from the reviewed UX/UI design, information architecture, responsive layouts, and screen-to-schema mapping in `TASK-WEB-016`, plus `TASK-WEB-006` demo fixtures. The local demo must remain isolated from normal production behavior and service calls.

All slices S1–S6 are complete. The browser review notes are in `docs/design/lokalaku-mvp-prototype/browser-review-2026-12-15.md`. Optional follow-ups from that review (hero toggle, details filter, prototype remote assets, title and footer language at data binding, 820 px re-check) are recorded there and do not block closure.

---

## Acceptance Criteria

- [x] AC1: The approved visitor flows, page/widget navigation, information hierarchy, responsive layouts, and chat/callback states are implemented in reviewable slices and use the documented schema-aligned data mapping.
- [x] AC2: Layout works at the agreed mobile and desktop sizes, with keyboard-operable controls, visible focus, and accessible names.
- [x] AC3: Tests cover the main demo flow and at least one empty/error state, and verify deterministic interactions without production network requests.

## Slices

Work is split into small slices. Finish one slice per review before starting the next.

| Slice | Scope | Status |
|:---|:---|:---:|
| S1 | Landing page sections and responsive layout: hero, quick answers, about, services, gallery hover zoom, hours/location, contact, footer, and report page at 390/768/1440 px | ✅ |
| S2 | Chat entry popup, chat drawer, callback form, and deterministic demo replies (from `TASK-WEB-006`) | ✅ |
| S3 | Local asset build: Tailwind config, self-hosted fonts, and inline SVG icons, with no remote asset requests | ✅ |
| S4 | Keyboard and accessibility pass on the landing page and demo widget: focus order, visible focus, accessible names, contrast, and reduced motion | ✅ |
| S5 | Automated tests for the page-level demo flow: chat send/reply, callback request and confirmation, one empty or error state, and no production network requests | ✅ |
| S6 | Browser review against the prototype at 390/768/1440 px; record gaps and follow-ups in the design notes | ✅ |

---

## Technical Notes

- Follow patterns in: the approved `docs/design/demo-ui/tenant-site.md` UX/UI and screen-to-schema mapping, existing Astro components, widget island, and test setup.
- Do NOT: change production API contracts, use real customer data, or add deploy configuration.
- Related files: `apps/tenant-site/` and `docs/design/lokalaku-mvp-prototype/`.
- Run after completing: `cd apps/tenant-site && pnpm test && pnpm lint && pnpm build`.

---

## Out of Scope

- Not responsible for: backend/service changes, deployment work, or redesigning unrelated production pages.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_ — none: `github_issue: null`, no issue was created

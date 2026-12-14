---
id: TASK-WEB-006
title: "Tenant-site demo fixtures and predictable interactions"
milestone: M002
prd_ref: "—"
app: tenant-site
status: done
priority: medium
complexity: S
github_issue: null
dependencies: []
assigned_to: null
---

# TASK-WEB-006: Tenant-site demo fixtures and predictable interactions

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (local demo enablement; no direct product requirement)  
> **Design Doc:** None

---

## Objective

Add clearly synthetic tenant-site content and deterministic chat/callback behavior so the visitor experience can be demonstrated locally without a live backend.

---

## Context

This task supports local UI review alongside the owner-app demo fixtures. Demo content and interaction behavior must remain opt-in and must not be confused with a real business or send requests to production services.

---

## Acceptance Criteria

- [x] AC1: A developer can run the tenant site locally in demo mode and see a complete, visibly synthetic sample business profile.
- [x] AC2: Chat and callback interactions have deterministic demo outcomes without network requests to production services.
- [x] AC3: Tests verify the demo fixtures and interaction outcomes, and confirm normal non-demo behavior remains unchanged.

---

## Technical Notes

- Follow patterns in: existing Astro template configuration, widget behavior, and test setup.
- Do NOT: include real business/customer data, credentials, or deploy configuration; do not enable demo behavior by default in production.
- Related files: `apps/tenant-site/`.
- Run after completing: `cd apps/tenant-site && pnpm test && pnpm lint && pnpm build`.

---

## Out of Scope

- Not responsible for: provisioning or modifying backend services.
- Not responsible for: changing production chat/callback contracts or the hosted tenant-site deployment flow.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

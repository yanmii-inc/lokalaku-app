---
id: TASK-MOB-015
title: "Fixture-backed owner and staff demo mode"
milestone: M002
prd_ref: "—"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies: []
assigned_to: null
---

# TASK-MOB-015: Fixture-backed owner and staff demo mode

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** — (local demo enablement; no direct product requirement)  
> **Design Doc:** None

---

## Objective

Provide a repeatable local walkthrough of the owner/staff app using realistic synthetic data and demo-only behavior, without requiring backend credentials or production services.

---

## Context

The product feature tasks describe the core setup, publishing, inbox, team, and callback experiences, but a local demo should not depend on the deployment and native push release gates. Keep this mode clearly separate from authenticated production behavior.

---

## Acceptance Criteria

- [x] AC1: A developer can enter demo mode locally and reach representative owner/staff business, team, inbox, conversation, and callback states without signing in to owned Rust backend.
- [x] AC2: Demo actions produce predictable local outcomes, including replying to a conversation and changing callback state; a reset restores the initial fixtures.
- [x] AC3: Tests cover demo entry, representative fixture rendering, at least one demo action, reset behavior, and isolation from production data/services.

---

## Technical Notes

- Follow patterns in: existing owner-app state management and repository/service abstractions.
- Do NOT: add real credentials, write demo data to production services, or make demo mode available implicitly to real users.
- Related files: `apps/owner-app/`; keep demo fixtures and fake services in the public client repository.
- Run after completing: `cd apps/owner-app && flutter test` and `flutter analyze`.

---

## Out of Scope

- Not responsible for: provisioning owned Rust backend, FCM, VPS, or other hosted services.
- Not responsible for: completing production FCM/OEM wiring or release gates in `TASK-MOB-014`.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

---
id: TASK-MOB-047
title: "Revamp Waiting Line & callback triage UI to Counterline"
milestone: M002
prd_ref: "REQ-MOB-013"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-044
  - TASK-MOB-045
assigned_to: null
---

# TASK-MOB-047: Revamp Waiting Line & callback triage UI to Counterline

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-013](../../PRD.md)  
> **Design Doc:** [waiting_line_light_navbar_mobile](../../design/demo-ui/mockup/waiting_line_light_navbar_mobile/code.html), [active_chat_light_navbar_desktop](../../design/demo-ui/mockup/active_chat_light_navbar_desktop/code.html)

---

## Objective

Implement the Counterline Waiting Line view for triaging waiting visitors, priority alerts, and callback requests on mobile and in the desktop left queue pane.

---

## Context

The `waiting_line_light_navbar_mobile` mockup and the desktop queue pane in `active_chat_light_navbar_desktop` replace generic inbox/callback lists with warm tonal queue cards (`10px` radius), burnished terracotta-amber (`#FCEAD9` / `#B85014`) priority/incoming banners, tabular wait times (`4m wait`), verified/unverified badges, and verb-first actions (`Accept Call`, `Pick First`).

---

## Acceptance Criteria

- [ ] AC1: Waiting Line renders queue & callback cards using warm tonal layering, `10px` radii, verified/unverified status badges, and `Source Code Pro` tabular wait-time labels.
- [ ] AC2: Priority/incoming alert banner uses terracotta-amber surface tokens with verb-first `Accept Call` / `Pick First` actions; tapping a waiting item opens the conversation or callback detail flow (`callback_detail_screen.dart`).
- [ ] AC3: Existing `CallbackRepository`, `ChatRepository`, and demo-fixture states (including new vs handled callbacks and empty queue) continue to work.
- [ ] AC4: Widget tests verify queue rendering, `Pick First` / triage action, and empty/error queue states.

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/screens/inbox_screen.dart`, `apps/owner-app/lib/screens/callback_detail_screen.dart`, and `docs/design/demo-ui/mockup/waiting_line_light_navbar_mobile/code.html`.
- Do NOT: invent backend queue endpoints beyond existing conversation/callback models (post-MVP virtual queue orchestration remains `TASK-MOB-040`).
- Related files: `apps/owner-app/lib/screens/inbox_screen.dart`, `apps/owner-app/lib/screens/callback_detail_screen.dart`, `apps/owner-app/test/`.
- Run after completing: `cd apps/owner-app && flutter test` and `cd apps/owner-app && flutter analyze`.

---

## Out of Scope

- Not responsible for: post-MVP live virtual queue orchestration (`TASK-MOB-040`) or WebRTC call audio (`TASK-MOB-021`).

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

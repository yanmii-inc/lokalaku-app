---
id: TASK-MOB-046
title: "Revamp Active Chat & desktop context panel to Counterline UI"
milestone: M002
prd_ref: "REQ-MOB-007"
app: owner-app
status: done
priority: high
complexity: L
github_issue: null
dependencies:
  - TASK-MOB-044
  - TASK-MOB-045
assigned_to: null
---

# TASK-MOB-046: Revamp Active Chat & desktop context panel to Counterline UI

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-007](../../PRD.md)  
> **Design Doc:** [active_chat_light_navbar_mobile](../../design/demo-ui/mockup/active_chat_light_navbar_mobile/code.html), [active_chat_light_navbar_desktop](../../design/demo-ui/mockup/active_chat_light_navbar_desktop/code.html)

---

## Objective

Redesign the active conversation and shared inbox experience in `apps/owner-app/` to match the Counterline Active Chat mobile and 3-pane desktop mockups, including visitor/staff message bubbles, frosted sticky header/composer, `Send Location`, and the desktop visitor context & shared media panel.

---

## Context

`conversation_screen.dart` and `inbox_screen.dart` currently use basic Material list/card layouts. The Counterline mockups pair creamy ivory (`#FFFDF9`) visitor bubbles with deep pine (`#0E4D36`) staff bubbles (`12px` radius), `Source Code Pro` tabular timestamps, verified/unverified badges, quick actions (`Send Location`, media attachment), and a right-hand context panel on desktop (`Shared Location`, `Shared Media`).

---

## Acceptance Criteria

- [ ] AC1: Active Chat renders the sticky frosted visitor header (avatar, verified/unverified pill, soft-claim/status context) and Counterline message bubbles with `Source Code Pro` tabular timestamps.
- [ ] AC2: The sticky frosted composer supports text reply, `Send Location` action, and attachment/quick-answer triggers while preserving existing `ChatRepository` and demo-fixture (`TASK-MOB-015`) behavior.
- [ ] AC3: On desktop widths, the center chat stage pairs with the left queue pane and right visitor context panel (`Shared Location` and `Shared Media`).
- [ ] AC4: Loading, empty (no active chat selected), send-failure retry, and permission-safe claim states are handled; widget tests cover message rendering, sending, and error/empty state.

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/screens/conversation_screen.dart`, `inbox_screen.dart`, `apps/owner-app/lib/data/chat_repository.dart`, and the `active_chat_light_navbar_*` mockups.
- Do NOT: alter backend API contracts or break `TASK-MOB-012` soft-claim / sender-name / on-duty semantics.
- Related files: `apps/owner-app/lib/screens/conversation_screen.dart`, `apps/owner-app/lib/screens/inbox_screen.dart`, `apps/owner-app/test/`.
- Run after completing: `cd apps/owner-app && flutter test` and `cd apps/owner-app && flutter analyze`.

---

## Out of Scope

- Not responsible for: live WebRTC audio calling (`TASK-MOB-021` / `TASK-MOB-050`) or Waiting Line queue triage (`TASK-MOB-047`).

---

## Definition of Done

- [ ] Code written and self-reviewed
- [ ] Tests added or updated — happy path + at least one error path
- [ ] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [ ] Lint/format command passes
- [ ] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

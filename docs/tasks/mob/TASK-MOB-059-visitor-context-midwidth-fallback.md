---
id: TASK-MOB-059
title: "Add visitor context fallback for mid-width and mobile"
milestone: M002
prd_ref: "REQ-MOB-007"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-057
assigned_to: null
---

# TASK-MOB-059: Add visitor context fallback for mid-width and mobile

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-007](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Keep visitor context (dossier, shared location, shared media) reachable when the 300dp right pane cannot fit, with a header sheet/drawer fallback at 840–1099dp and mobile (feedback F13).

---

## Context

`showContextPane` drops the right `VisitorContextPanel` below 1100dp with no replacement, so tablet/small-laptop users lose verification, location and media context entirely.

---

## Acceptance Criteria

- [x] AC1: At 840–1099dp (context pane hidden) and on mobile chat detail, the chat header exposes a visible, accessible visitor-context control (`chat-context-btn`) with localized tooltip/label.
- [x] AC2: Tapping the control opens a bottom sheet/drawer containing the full `VisitorContextPanel` content (dossier, shared location, shared media) that adapts to available width and text scale; closing returns to the same conversation state.
- [x] AC3: At >=1100dp the static right pane remains and the fallback control is not shown; at 900 and 1024dp the pane is absent while the control works.
- [x] AC4: Widget tests cover 900/1024/mobile fallback open/close and desktop pane/no-button behavior; goldens updated for changed headers.

---

## Technical Notes

- Follow patterns in: `lib/screens/home_screen.dart` (`_contextPaneBreakpoint`), `lib/screens/active_chat_view.dart` (`VisitorContextPanel`, header actions), modal bottom sheets in the app (`showModalBottomSheet`).
- Do NOT: reintroduce the 300dp fixed pane below 1100dp; keep visitor context read-only in this task.
- Related files: `lib/screens/home_screen.dart`, `lib/screens/active_chat_view.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, `test/home_shell_test.dart`, `test/counterline_golden_test.dart`, `test/goldens/`.
- Run after completing: `cd apps/owner-app && flutter gen-l10n && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: editable visitor notes, new dossier fields or backend calls.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

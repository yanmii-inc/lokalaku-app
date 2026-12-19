---
id: TASK-MOB-057
title: "Handle in-shell Android Back, Feed detail, and Settings entry"
milestone: M002
prd_ref: "REQ-MOB-001"
app: owner-app
status: done
priority: high
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-055
assigned_to: null
---

# TASK-MOB-057: Handle in-shell Android Back, Feed detail, and Settings entry

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-001](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Wire Android system Back (including predictive Back) through shell state, present Feed as a proper detail with a back control and Shop parent selection, and make the Settings entry actually navigate (feedback F4, F6, F8).

---

## Context

`_selectedConversation`, `_showingFeed`, and `_tab` are local `setState` values with no `PopScope`; pressing Back exits the app from chat/Feed or non-chat tabs. Feed deselects every nav destination and has no back arrow. The rail Settings gear has `selected: false` and only sets `_tab = shop`; mobile has no direct settings/account entry.

---

## Acceptance Criteria

- [x] AC1: `PopScope`/route history handles system Back: active chat detail → Waiting Line, Feed → previous tab, Calls/Customers/Shop → Chats, root → exits; `canPop` reflects in-shell back availability for predictive Back.
- [x] AC2: Feed is presented as a detail screen: back control (`feed-back-btn`) in its header on mobile and desktop and from system Back; when Feed is open the Shop destination stays selected in rail/bottom nav.
- [x] AC3: Settings rail button has a key, pushes `SettingsScreen`, and no longer behaves as a dead Shop shortcut; mobile/tablet users have a visible settings/account entry (role-appropriate).
- [x] AC4: Widget tests cover system Back transitions, Feed back + selected parent, and Settings navigation; goldens refreshed.

---

## Technical Notes

- Follow patterns in: `lib/screens/home_screen.dart`, `lib/screens/feed_view.dart`, `lib/screens/active_chat_view.dart`, `lib/features/settings/settings_screen.dart`, Flutter `PopScope` (`onPopInvokedWithResult`).
- Do NOT: add a fifth nav destination for Feed; do NOT allow staff to bypass owner-only settings if `SettingsScreen` is owner-gated.
- Related files: `lib/screens/home_screen.dart`, `lib/screens/feed_view.dart`, `lib/screens/active_chat_view.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, `test/home_shell_test.dart`, `test/home_hub_test.dart`, `test/home_staff_gating_test.dart`, `test/demo_mode_test.dart`, `test/goldens/`.
- Run after completing: `cd apps/owner-app && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: installing routing packages or adding deep links; not changing authentication.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

---
id: TASK-MOB-052
title: "Implement Counterline Feed screen UI (mobile timeline + responsive desktop)"
milestone: M002
prd_ref: "REQ-MOB-007"
app: owner-app
status: done
priority: medium
complexity: M
github_issue: null
dependencies:
  - TASK-MOB-044
  - TASK-MOB-045
  - TASK-MOB-051
assigned_to: null
---

# TASK-MOB-052: Implement Counterline Feed screen UI (mobile timeline + responsive desktop)

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-007](../../PRD.md)  
> **Design Doc:** Figma `Feeds (Light Navbar · Mobile)` (node `13-1049`) in file `1A1RPvHbibKFvipXEVe5Xt`, Counterline design system
> [counterline_design_system.md](../../design/demo-ui/mockup/counterline_design_system.md)

---

## Objective

Add the Counterline Feed screen from the Figma `Feeds (Light Navbar · Mobile)` frame: a shop social timeline with counter availability, filter chips, a quick-update composer, and photo/video/text posts with engagement counts. The Feed is reachable from the Shop & Counter hub without adding a fifth shell navigation item, and adapts to a centered desktop timeline.

---

## Context

The Counterline shell only has four destinations (Chats, Calls, Customers, Shop); the Feed frame keeps the same four-icon bottom bar and has no selected tab. This task adds a Feed view rendered inside the existing shell, opened from an owner-only `Feed` row in the Shop & Counter hub (`home-feed`). The screen is backed by a `FeedRepository`, with deterministic Cedar St. Optical demo fixtures matching the Figma copy, and bundled photo/video preview assets extracted from the design.

---

## Acceptance Criteria

- [x] AC1: The Feed opens inside the existing shell from an owner-only `Feed` row (`home-feed`) in Shop & Counter; the mobile bottom nav and desktop rail keep their four existing destinations with no selected Feed tab.
- [x] AC2: Mobile layout matches Figma node `13-1049`: counter availability switch, `Feeds` title + count badge, subtitle, `+ Post` action, filter chips `All` / `Text` / `Photo & Video`, composer card with avatar, input, photo/video attachment actions and `Publish`, plus light-timeline posts with verified shop avatar, author name + handle + relative time, body copy, photo preview, video preview with play button and `0:14` badge, engagement counts (comments / reposts / likes), and the flat verified customer post style.
- [x] AC3: Interactions work deterministically: filter chips narrow the timeline; `+ Post` focuses the composer; typing and tapping `Publish` adds a post at the top and clears the composer; media buttons toggle a draft photo/video attachment; tapping like toggles the count; the availability switch writes on-duty state and service monitor; loading, empty, no-match and error-with-retry states are present; all copy is localized in Indonesian and English.
- [x] AC4: Unit/widget tests cover helpers, filtering, publishing, attachments, like toggle, availability toggle, empty/error paths and row mapping; golden parity tests cover mobile and desktop Feed with deterministic clock (`feedNowProvider`).

---

## Technical Notes

- Follow patterns in: `apps/owner-app/lib/screens/calls_view.dart`, `waiting_line_view.dart`, `lib/data/call_log_models.dart`, `lib/data/call_log_repository.dart`, `lib/demo/demo_fixtures.dart`, `lib/demo/demo_repositories.dart`.
- Do NOT: add a fifth mobile/desktop navigation item, new edge functions, or change callbacks/voice-call contracts.
- Related files: `apps/owner-app/lib/screens/feed_view.dart`, `lib/data/feed_models.dart`, `lib/data/feed_repository.dart`, `lib/design_system/counterline_icons.dart`, `lib/screens/home_screen.dart`, `lib/demo/demo_fixtures.dart`, `lib/demo/demo_repositories.dart`, `lib/l10n/app_id.arb`, `lib/l10n/app_en.arb`, `assets/feed/`, `pubspec.yaml`, `apps/owner-app/test/feed_view_test.dart`, `test/counterline_golden_test.dart`, `test/fakes.dart`, `test/goldens/`.
- Production persistence for feed posts is out of scope; `owned Rust backendFeedRepository` maps a `feed_posts` row shape for when the backend table lands, while demo mode serves the Figma fixtures locally.
- Run after completing: `cd apps/owner-app && flutter gen-l10n && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: feed backend tables/RPCs, media upload storage pipeline for new posts, real comments/repost sheets, or moderation/reporting flows.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

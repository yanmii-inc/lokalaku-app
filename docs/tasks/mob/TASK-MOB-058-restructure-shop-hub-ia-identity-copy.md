---
id: TASK-MOB-058
title: "Restructure Shop hub with grouped IA, business identity and copy cleanup"
milestone: M002
prd_ref: "REQ-MOB-003"
app: owner-app
status: done
priority: medium
complexity: L
github_issue: null
dependencies:
  - TASK-MOB-054
  - TASK-MOB-057
assigned_to: null
---

# TASK-MOB-058: Restructure Shop hub with grouped IA, business identity and copy cleanup

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-003](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Turn the flat 9-row "Shop" hub into a grouped, role-aware management area with a responsive header, plain localized copy, visible active-business identity/role, and a distinct brand mark (feedback F5, F9, F11, F14, F17, F20).

---

## Context

The top-level Shop destination dumps profile, photos, generation, publish, team, insights, health, settings and sign-out as identical `AppTonalCard` rows; staff see the same "Shop & Counter" title; subtitles use jargon ("alt text", "AI copy generation", "push delivery"); the header Row overflows at 1.3–2.0 text scale; no active business name/role confirms which shop is being served; the storefront glyph is reused for brand, Shop nav and feed placeholders.

---

## Acceptance Criteria

- [x] AC1: Hub is grouped into at most four labeled sections (e.g. Counter, Business, Team & growth, Account) with section headers/dividers, quieter rows, and frequency-first ordering; owner-only rows remain owner-gated and staff see a role-appropriate title.
- [x] AC2: Hub header wraps/ellipsizes without overflow at 1.3, 1.5 and 2.0 text scale and contains the explicit localized language menu from TASK-MOB-054.
- [x] AC3: Shell shows compact active-business identity (real profile name or explicit unknown placeholder) plus role badge in desktop rail/header and mobile hub/header; multi-membership switcher is exposed when more than one membership exists (or clearly deferred with single membership only) — verify tests for name fallback and role label.
- [x] AC4: Subtitles are plain task-focused localized copy with no unexplained jargon; demo controls only render in demo sessions and read as secondary utilities.
- [x] AC5: Brand mark uses a glyph distinct from the Shop destination and feed/media placeholders no longer reuse the storefront glyph; tests/goldens updated.

---

## Technical Notes

- Follow patterns in: `lib/screens/home_screen.dart`, `lib/design_system/counterline_icons.dart`, `lib/design_system/app_primitives.dart`, `lib/data/profile_repository.dart`, `lib/auth/membership_loader.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`.
- Do NOT: add a fifth shell destination; do NOT expose owner tools to staff; keep existing keys (`home-feed`, `home-edit-profile`, `home-photos`, `home-generate`, `home-publish`, `home-team`, `home-insights`, `home-settings`, `home-health`, `home-leave`, `demo-reset`, `demo-exit`) working.
- Related files: `lib/screens/home_screen.dart`, `lib/screens/feed_view.dart`, `lib/design_system/counterline_icons.dart`, `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, `test/home_hub_test.dart`, `test/home_shell_test.dart`, `test/home_staff_gating_test.dart`, `test/design_system_test.dart`, `test/goldens/`.
- Run after completing: `cd apps/owner-app && flutter gen-l10n && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: building full multi-business persistence/backend switching if membership loader only returns one active item; not redesigning destination screens.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [ ] GitHub issue closed _(if one was created)_

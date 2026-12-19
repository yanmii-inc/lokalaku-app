---
id: TASK-MOB-054
title: "Localize Counterline shell copy, language menu, and locale-aware time"
milestone: M002
prd_ref: "REQ-MOB-001"
app: owner-app
status: done
priority: high
complexity: L
github_issue: null
dependencies:
  - TASK-MOB-053
assigned_to: null
---

# TASK-MOB-054: Localize Counterline shell copy, language menu, and locale-aware time

> **Milestone:** M002 — Team, Callbacks & MVP Launch Hardening  
> **PRD Reference:** [REQ-MOB-001](../../PRD.md)  
> **Design Doc:** [home-shell-design-feedback.md](../../design/home-shell-design-feedback.md)

---

## Objective

Move all Counterline shell, queue, chat, dossier and hub user-visible copy into ARB localization (Indonesian default, English), replace the ambiguous bare `ID`/`EN` button with an explicit language menu, and format times/labels by locale (feedback F2, F10, F19).

---

## Context

The app defaults to `id`, but `home_screen.dart`, `waiting_line_view.dart` and `active_chat_view.dart` hardcode English; existing ARB keys such as `navWaitingLine` and `callsCounterAvailability` are unused. The language button confuses current vs target locale and has mismatched fallbacks, and times hardcode 12-hour AM/PM plus English "Today".

---

## Acceptance Criteria

- [x] AC1: Every user-visible string in `home_screen.dart`, `waiting_line_view.dart`, `active_chat_view.dart` and `feed_view.dart` shell chrome comes from `AppLocalizations` with matching `app_id.arb`/`app_en.arb` keys; default `id` render is Indonesian end to end and `en` render remains English.
- [x] AC2: Language control opens an explicit menu ("Bahasa Indonesia" / "English") with a checkmark on the active locale, accessible label/semantics, consistent `id` fallback, and no bare `ID`/`EN` button.
- [x] AC3: Time and relative-date labels are locale-aware: `id` uses 24-hour clock and "Hari ini"/"Sekarang", `en` uses 12-hour clock and "Today"/"Just now"; helper tests cover both locales.
- [x] AC4: `flutter gen-l10n`, `flutter analyze` and widget tests pass; goldens that pin `en` stay green after refresh.

---

## Technical Notes

- Follow patterns in: `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, `lib/l10n/app_localizations.dart` generator config in `l10n.yaml`, usage in `lib/screens/calls_view.dart` and `lib/screens/feed_view.dart`.
- Do NOT: hardcode locale branches in widgets where ARB plurals/placeholders can express the copy; do NOT remove existing ARB keys used elsewhere.
- Related files: `lib/l10n/app_en.arb`, `lib/l10n/app_id.arb`, `lib/screens/home_screen.dart`, `lib/screens/waiting_line_view.dart`, `lib/screens/active_chat_view.dart`, `lib/screens/feed_view.dart`, `test/**`.
- Run after completing: `cd apps/owner-app && flutter gen-l10n && flutter analyze && flutter test`.

---

## Out of Scope

- Not responsible for: translating unrelated older screens (ConversationScreen, CallsView, Customers) beyond keys already shared; not changing supported locale list.

---

## Definition of Done

- [x] Code written and self-reviewed
- [x] Tests added or updated — happy path + at least one error path
- [x] Test command passes (see docs/PROJECT-MAP.md for the affected area)
- [x] Lint/format command passes
- [x] `TASK-INDEX.md` status updated to `done`
- [x] GitHub issue closed _(if one was created)_

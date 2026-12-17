# Owner-App Design-System Foundations

> **Task:** `TASK-MOB-043` — Establish owner-app design-system foundations
> **Consumers:** `TASK-MOB-041` (`docs/design/demo-ui/owner-app.md`) and
> `TASK-MOB-042` (demo UI slicing)
> **Code:** `apps/owner-app/lib/design_system/`

This document records the small Flutter baseline the demo screens share:
semantic colour, typography, spacing, shape, elevation, and a handful of
primitives. It is a foundation, not a rebrand. No existing production screen is
redesigned here; screens adopt the theme and primitives as they are touched.

---

## 1. Scope and non-goals

In scope:

- One Material 3 light theme (`AppTheme.light()`) wired into `MaterialApp`.
- Semantic token classes (`AppColors`, `AppSpacing`, `AppRadii`,
  `AppElevation`).
- Reusable primitives: primary/secondary button, text field, tonal surface,
  status badge, empty state.
- Widget tests for token values and primitive states, including disabled and
  error states.

Out of scope:

- Screen layouts, navigation, and demo copy (`TASK-MOB-041`/`TASK-MOB-042`).
- A third-party component library, a full component catalogue, or a rebrand.
- Dark mode (see §7), custom fonts, motion system, and illustrations.
- Any change to product behaviour, providers, or API contracts.

---

## 2. Colour tokens

Names describe **use**, not hue. A later brand pass may change a value without
renaming a call site.

| Token | Value | Role |
|:---|:---|:---|
| `AppColors.ink` | `#202C2A` | Primary text, headings, icons |
| `AppColors.paper` | `#F4F7F2` | App/scaffold background |
| `AppColors.surface` | `#FFFFFF` | Cards, list rows, forms, sheets |
| `AppColors.forest` | `#146B5B` | Primary action, selected nav, links |
| `AppColors.mist` | `#DDECE7` | Quiet selected surface, soft positive |
| `AppColors.marigold` | `#E5A92E` | Attention/pending accent (with ink text) |
| `AppColors.error` | `#B42318` | Destructive action, error text |
| `AppColors.onSurfaceVariant` | `#404945` | Secondary text, metadata |
| `AppColors.outline` / `outlineVariant` | `#707975` / `#BFC9C4` | Borders, dividers |
| `AppColors.quietSurface` | `#F2F4F1` | Grouped quiet section |
| `AppColors.neutralSurface` | `#E7E9E6` | Disabled fill, neutral badge |
| `AppColors.attentionSurface` | `#FFF4DC` | Pending/attention panel |
| `AppColors.dangerSurface` | `#FFF0EE` | Error panel |
| `AppColors.errorContainer` / `onErrorContainer` | `#FFDAD6` / `#93000A` | Error badge |

Rules:

- Status is never colour alone. Every badge pairs a label (and usually an
  icon) with the tone.
- Attention surfaces use `ink` text. Never white text on `marigold`.
- `forest` is the only filled primary colour; destructive confirmations use
  `error`, not `forest`.

### Contrast (WCAG 2.1 AA, normal text ≥ 4.5:1)

| Pair | Ratio |
|:---|:---:|
| ink on paper | 13.35 |
| ink on surface | 14.43 |
| ink on quietSurface | 13.05 |
| ink on attentionSurface | 13.21 |
| forest on surface | 6.39 |
| forest on mist | 5.25 |
| onPrimaryContainer on mist | 9.98 |
| marigold on ink | 6.90 |
| onSurfaceVariant on surface | 9.30 |
| onSurfaceVariant on neutralSurface | 7.62 |
| error on surface | 6.57 |
| error on dangerSurface | 5.93 |
| onErrorContainer on errorContainer | 7.24 |
| secondary on surface | 6.45 |
| tertiary on surface | 9.12 |

All reviewed pairs pass AA for normal text. Re-check if any value changes or a
dark theme is added.

---

## 3. Typography

One platform sans-serif family (no downloaded font, no `google_fonts`
dependency). Material 3 `TextTheme` roles are reused rather than renamed:

| Role | Use | Weight |
|:---|:---|:---|
| `headlineSmall` | Screen title in app bar | w600 |
| `titleLarge` / `titleMedium` | Section and card titles | w600 |
| `titleSmall` | Dense list/section titles | w600 |
| `bodyLarge` / `bodyMedium` | Body copy, messages, list content | regular |
| `bodySmall` | Timestamps, helper/error text | regular, `onSurfaceVariant` |
| `labelLarge` | Button labels | w600 |
| `labelMedium` | Chips, badges, nav labels | w500/w600 |

Rules:

- Sentence case everywhere. Indonesian first, English second.
- No raw enum names, IDs, or database identifiers in UI copy.
- Text must survive 130%, 150%, and 200% system scaling without clipping
  (verified per screen in `TASK-MOB-042`).

---

## 4. Spacing, shape, elevation

Spacing (`AppSpacing`): 4/8 dp rhythm — `xs` 4, `sm` 8, `md` 16, `lg` 24,
`xl` 32, `section` 40.

- Page margin 16 dp; gap between major sections 16–24 dp.
- Minimum interactive height 48 dp (`minimumSize: Size(48, 48)` on all themed
  buttons, plus `MaterialTapTargetSize.padded`).

Radii (`AppRadii`): `sm` 8 (fields, buttons), `md` 12 (cards, surfaces),
`lg` 16 (dialogs), `xl` 20 (bottom sheets), `pill` 999 (chips, badges,
avatars).

Elevation (`AppElevation`): `flat` 0 (app bar, cards, nav) and `floating` 3
(dialogs, floating snackbars). Separation comes from tonal surfaces, borders,
and spacing — not from stacked shadows. Surfaces are not nested inside cards
without a clear hierarchy.

---

## 5. Theme configuration

`AppTheme.light()` builds a `ThemeData(useMaterial3: true)` from a single
`ColorScheme.light(...)`, then applies component themes so screens inherit
defaults instead of styling locally:

- `scaffoldBackgroundColor` = `paper`; app bar = `paper`/`ink`, flat.
- `cardTheme`: surface fill, flat, 12 dp radius, hairline outline.
- `inputDecorationTheme`: filled surface, 8 dp radius, forest focus border,
  error border in `error`.
- Filled/outlined/text buttons: 48 dp minimum, 8 dp radius, `labelLarge`.
- `chipTheme`: pill shape, `mist` when selected.
- `navigationBarTheme`: surface background, `mist` indicator, 72 dp height,
  always-visible labels, forest when selected.
- `snackBarTheme`: ink background, floating, 8 dp radius.
- `dialogTheme` / `bottomSheetTheme`: surface, flat tint, 16/20 dp top radius.
- `progressIndicatorTheme`: forest indicator on `mist` track.

`main.dart` uses `theme: AppTheme.light()`. Widget tests that pump their own
`MaterialApp` should pass the same theme so assertions match production.

---

## 6. Primitives

| Primitive | Purpose | Contract |
|:---|:---|:---|
| `AppPrimaryButton` | Single dominant action | `loading: true` disables taps and swaps the label for a progress indicator; `onPressed: null` disables |
| `AppSecondaryButton` | Recovery/non-dominant action | Outlined; optional icon; `expand` for full width |
| `AppTextField` | Labeled input | Accepts `errorText`, `helperText`, `enabled`; never validates or persists |
| `AppSurface` | Tonal grouped surface | Tones: `base`, `quiet`, `attention`, `danger` |
| `AppStatusBadge` | Status pill | Tones: `neutral`, `positive`, `attention`, `danger`; optional icon; single-line ellipsis |
| `AppEmptyState` | Empty/zero-data state | Title + optional message, icon, and recovery action |

Rules:

- Primitives carry **no** business logic, data access, or hard-coded
  localization. All copy is passed in by the screen.
- Prefer a themed Material widget over a new primitive. Add a primitive only
  when at least two demo screens need the same composition.
- No screen-local colour constants. If a value is missing, add a token here.

---

## 7. Light/dark behaviour

This milestone is **light only**. The app does not currently declare a
`darkTheme` or `themeMode`, and no screen is reviewed for dark contrast.

When dark mode is scheduled:

1. Add `AppTheme.dark()` with a parallel `ColorScheme.dark(...)` and the same
   semantic names.
2. Keep the token names; change only values.
3. Re-run the contrast table in §2 against the dark surfaces, including the
   status badges (`marigold` on dark must stay readable with dark text or a
   reviewed alternative).
4. Verify status language still works without relying on colour.

---

## 8. Verification

- `flutter analyze` — clean.
- `flutter test` — all suites pass, including `test/design_system_test.dart`,
  which asserts theme tokens, button enabled/disabled/loading behaviour, field
  error and disabled states, badge tone, surface tone/border, and the empty
  state's recovery action.

Existing screens continue to build against the new theme; adopting the
primitives is part of `TASK-MOB-042` slices, not this task.

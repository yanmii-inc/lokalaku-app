# Counterline Home Shell — Design Feedback

Target: `apps/owner-app/lib/screens/home_screen.dart` and its composed views
(`waiting_line_view.dart`, `active_chat_view.dart`, `feed_view.dart`).

Reviewed: 2026-12-19. Evidence: source review plus existing goldens in
`apps/owner-app/test/goldens/` (`waiting_line_mobile`, `active_chat_mobile`,
`active_chat_desktop`, `customers_mobile`, `calls_mobile`, `feed_mobile`,
`feed_desktop`, `on_call_mobile`).

This document records both review passes:

1. **Product/UX + implementation critique** — heuristic score, 20 findings.
2. **Visual craft critique** — what works visually and what does not.

---

## 1. Design Health Score (product/UX heuristic review)

Mode: Operate (owner/staff counter workspace).

| # | Heuristic | Score | Key Issue |
|---|---|---:|---|
| 1 | Visibility of System Status | 2 | No pending/error state for the availability toggle; Feed deselects every tab; Settings gear never shows selected; notification-health unknown/error is hidden. |
| 2 | Match System / Real World | 2 | "Shop" is a 9-row settings dump; Indonesian-first app renders English throughout; "Verified" only means contact is non-empty; fixture data leaks as real business truth. |
| 3 | User Control and Freedom | 2 | Android system Back is not wired to in-shell state; Feed has no back affordance and no selected tab. |
| 4 | Consistency and Standards | 2 | Custom nav/toggle ignore the app's own Material 3 theme; two on-duty toggles behave differently; duplicate storefront glyph; hardcoded English inside localized surfaces. |
| 5 | Error Prevention | 2 | Tiny hit targets on Decline/Accept/Reply/back make mis-taps likely; fabricated fallback address can be sent as if real. |
| 6 | Recognition Rather Than Recall | 2 | Icon-only mobile nav with no labels; Settings buried in Shop hub; visitor context unavailable at 840–1099dp; same icon for brand and Shop. |
| 7 | Flexibility and Efficiency of Use | 2 | Strong 3-pane desktop view, but no mid-width fallback for context, no shortcuts, no business switcher, flat 9-item hub. |
| 8 | Aesthetic and Minimalist Design | 3 | Coherent palette, type and tonal surfaces; marred by 9 identical card rows, fabricated dossier fields, sub-minimum badges, header overflow at large text. |
| 9 | Help Users Recognize, Diagnose, and Recover from Errors | 2 | Queue/thread retry states exist, but availability toggle failure has no catch/rollback message; health warning disappears on error. |
| 10 | Help and Documentation | 2 | Useful one-line queue hint and rail tooltips only; jargon like "alt text", "AI copy generation" and bare "EN" is unexplained. |
| **Total** | | **21/40** | **Acceptable — significant improvements needed before users are happy** |

### Design Specificity Verdict

Structurally this is authored for Lokalaku's "virtual walk-in / counter"
concept: Waiting Line, verified/unverified segmentation, incoming call card
with waveform wait time, Counter availability toggle, and a desktop visitor
dossier. It does not read like a stock admin template.

But authorship collapses at the data and copy layers: the production shell
wears Cedar St. Optical fixture strings, mixes English into an Indonesian-first
product, and defaults to fabricated distance/address/channel values. Strip
those and the shell could belong to any SMB omnichannel inbox.

**Verdict: authored composition, fixture-tainted and category-interchangeable
content.**

Deterministic scan: not applicable (native platform).
Visual overlays: not applicable (native platform).

---

## 2. Product/UX Findings

### What is working

1. **Strong counter-operations composition:** rail + 340dp Waiting Line +
   Active Chat + 300dp visitor dossier gives desktop staff one coherent triage
   workspace; mobile collapses to a focused queue and thread.
2. **Distinct visual language:** forest/cream/terracotta tokens, Fraunces
   display headings, tabular mono wait times/counts, and hairline tonal cards
   feel specific rather than default Material.
3. **Incoming call card with intentional urgency:** warm gradient, "Incoming
   Call" label, waveform + `1m`, verified avatar ring and a clear primary
   Accept action create a strong, readable peak moment.

### Priority issues

- **[F1 · P0] Production flows display and send hardcoded Cedar St. Optical
  fixture data.**
  - `_openOnCall` names every call "Cedar St. Optical"; sharing location falls
    back to "412 Cedar St, Downtown"; the dossier shows "0.3 mi", "412 Cedar
    St", "Near Cedar St. Optical", "Web Chat"; Feed posts as Cedar St.
    Optical. Real businesses and visitors get false identity, distance,
    address and channel data, and a visitor can be sent to the wrong place.
  - Fix: pass real business/profile/conversation data down; render explicit
    unknown/empty states; disable "Share location" when address is absent;
    remove fixture defaults from production widgets.

- **[F2 · P1] Shell, hub, queue and chat copy is hardcoded English in an
  Indonesian-first app.**
  - Default locale is `id`, yet "Chats/Calls/Customers/Shop", "Shop & Counter",
    "Counter availability", "Waiting Line", "Incoming Call", "Accept Call",
    "Active Chat", dossier and composer strings are English. ARB keys such as
    `navWaitingLine` and `callsCounterAvailability` already exist but are
    ignored by the Counterline screens.
  - Fix: move every user-visible string into `app_id.arb`/`app_en.arb`; use
    `AppLocalizations` throughout the four screens; verify default `id` render
    end to end.

- **[F3 · P1] Core controls fail the 48dp touch-target floor.**
  - Mobile nav buttons ~40dp tall, rail buttons 44x44dp, Counter availability
    toggle hit area only as tall as its 44x24 switch, Decline 40x40dp, Accept
    40dp high, mobile Reply pill ~20dp high, chat back button ~32x32dp, mobile
    Voice Call 40x40dp. Violates PRD §6.6 and the Android 48dp minimum.
  - Fix: enforce 48x48dp hit regions through Material components/padding.

- **[F4 · P1] Android system Back is not handled for in-shell navigation.**
  - `_selectedConversation`, `_showingFeed`, and `_tab` are local `setState`
    values with no `PopScope`/route stack. Back exits/pops the app instead of
    returning to Waiting Line/Shop; predictive Back is unsupported.
  - Fix: route or `PopScope` handling stepping back through chat detail, Feed,
    and tab history; support predictive Back; test hardware Back and gesture
    navigation.

- **[F5 · P1] Top-level "Shop" destination opens a 9-row management dump.**
  - The hub mixes profile, photos, generation, publish, team, insights,
    health, settings, and sign out under a label/icon that don't match the
    contents; staff see the same "Shop & Counter" title.
  - Fix: rename/restructure IA (Business/Team/More or grouped hub); make the
    hub title role-aware; keep primary operations first.

- **[F6 · P2] Desktop Settings gear never opens Settings and never selects.**
  - Rail gear has `selected: false`; tap only sets `_tab = shop`; mobile has
    no direct Settings/account entry.
  - Fix: navigate to `SettingsScreen` and reflect selected state, or remove it;
    add a visible account/settings entry on mobile.

- **[F7 · P1] Counter availability toggle has no pending, error or rollback
  feedback.**
  - `_toggleOnline` has no catch or SnackBar and `_togglingDuty` is never
    shown. On a flaky network the switch doesn't move or throws silently while
    the user believes they are Online. It also duplicates `OnDutyToggle`,
    which does implement optimistic state, rollback and an error SnackBar.
  - Fix: unify on one toggle/controller with optimistic state, disabled/loading
    indicator, error SnackBar + rollback, Semantics, and a themed Switch.

- **[F8 · P2] Feed mode deselects every nav tab and has no back arrow.**
  - User loses current location and explicit exit.
  - Fix: present Feed as a pushed detail with a back arrow and parent tab
    selected, or keep Shop selected and add a clear Back.

- **[F9 · P2] Shop hub header Row overflows at large text scale.**
  - "Shop & Counter" + language button has no `Flexible`/`Expanded`/ellipsis;
    overflows at 130–200% text scale.
  - Fix: responsive `Wrap`/`Flexible`/ellipsis or stacked layout; test 1.3,
    1.5, 2.0 text scale.

- **[F10 · P2] Language button shows bare `EN`/`ID` with ambiguous meaning.**
  - No indication whether it labels current or target language; fallback
    mismatch (`?? 'en'` for next vs `?? 'id'` for displayed).
  - Fix: explicit "Bahasa: Indonesia / English" menu with checkmark and
    accessible label; fix fallback consistency.

- **[F11 · P2] Jargon/unclear subtitles and demo controls in the production
  hub.**
  - "alt text", "AI copy generation & review", "Push delivery & device health
    check", "contact toggles"; mixed shop/business terms; "Reset demo
    fixtures"/"Exit demo" styled alongside production actions.
  - Fix: plain task-focused localized copy; explain technical terms or hide
    them; gate demo buttons to demo sessions.

- **[F12 · P2] "Verified/Unverified" overclaims identity verification.**
  - Derived only from non-empty contact; incoming calls are always marked
    Verified.
  - Fix: rename to "Contact on file / No contact" or use a real verification
    signal; never hardcode verified on callbacks.

- **[F13 · P2] Visitor context pane vanishes below 1100dp with no replacement.**
  - No sheet/drawer or toggle fallback at 840–1099dp; context unavailable on
    tablets/small laptops.
  - Fix: add a sheet/drawer toggle fallback; test 900/1024 widths; define
    explicit compact/medium/expanded behavior.

- **[F14 · P2] Shop hub is a flat list of 9 identical `AppTonalCard` rows.**
  - No grouping or priority; wall of options on phone.
  - Fix: group into ≤4 sections with headers/dividers, quieter rows, order by
    frequency, progressive disclosure.

- **[F15 · P2] Nav count badges use 9sp/10sp overrides.**
  - Smaller than 11sp `monoSm`, hard to read on low-end/outdoor screens.
  - Fix: use at least 11–12sp, comfortable pill height/padding, theme scale.

- **[F16 · P2] Notification-health warning disappears on loading/error.**
  - `_healthWarning` renders only on data + unhealthy; no explicit unknown/
    error row, no chevron or button cue.
  - Fix: show explicit unknown/error row with CTA and semantics; never let
    reachability warnings vanish on error.

- **[F17 · P2] No active business identity, role, or business switcher.**
  - Multi-membership owner/staff cannot confirm which business they are
    serving.
  - Fix: compact business identity + role badge/switcher in header/rail;
    persist and expose active membership context.

- **[F18 · P3] Bespoke nav and toggle ignore Material 3 theme components.**
  - Hand-rolled buttons/toggle ignore `navigationBarTheme`; DemoShell uses
    real `NavigationBar`.
  - Fix: use themed Material 3 `NavigationBar`/`NavigationRail`/`Switch` or
    shared primitives with identical states and semantics.

- **[F19 · P3] Time formatting hardcodes 12-hour AM/PM and English "Today".**
  - `active_chat_view.dart` ignores locale; Indonesian convention is 24-hour
    and "Hari ini".
  - Fix: locale-aware date/time formatting and localized relative labels.

- **[F20 · P3] Storefront glyph reused for brand, Shop destination and Media
  placeholder.**
  - Weakens distinct navigation cues.
  - Fix: give the brand emblem its own mark; keep destination icons unique.

### All findings index

Total: 20 findings (P0: 1 · P1: 5 · P2: 11 · P3: 3).

| ID | P | H | Where | What | Fix |
|---|---|---|---|---|---|
| F1 | P0 | H2 | `home_screen.dart`; `active_chat_view.dart`; `feed_view.dart` | Production flows show/send Cedar St. Optical fixture data (call business name, `412 Cedar St, Downtown` fallback, `0.3 mi`, `Web Chat`, feed author) | Load real values; explicit unknown/empty states; disable location share when address missing; strip fixture defaults |
| F2 | P1 | H2 | `home_screen.dart`; `waiting_line_view.dart`; `active_chat_view.dart` | Hardcoded English copy in default `id` app; existing ARB keys unused | Move all copy to `app_id.arb`/`app_en.arb`; wire `AppLocalizations`; verify default locale |
| F3 | P1 | H5 | `home_screen.dart`; `waiting_line_view.dart`; `active_chat_view.dart` | Touch targets below 48dp (nav, rail, toggle, decline/accept, reply pill, chat back, mobile call) | Enforce 48x48dp minimum hit regions; verify one-handed use |
| F4 | P1 | H3 | `home_screen.dart` | No route stack/`PopScope` for in-shell tabs, selected conversation or Feed; Back exits app | Push routes or handle `PopScope` with history; support predictive Back; test gesture and button |
| F5 | P1 | H2 | `home_screen.dart` | "Shop" opens flat 9-row management dump; label/icon mismatch; staff see same title | Rename/restructure IA; role-aware hub title; primary operations first |
| F6 | P2 | H1 | `home_screen.dart` | Desktop rail Settings gear never opens Settings or shows selection; no mobile settings entry | Navigate to `SettingsScreen` and reflect selection, or remove; add mobile account/settings access |
| F7 | P1 | H1 | `waiting_line_view.dart`; `home_screen.dart` | Availability toggle has no pending visual, no error catch/SnackBar/rollback, 44x24 custom switch; duplicates `OnDutyToggle` | Unify one toggle with optimistic update, loading/disabled state, error SnackBar + rollback, Semantics, Material Switch |
| F8 | P2 | H1 | `home_screen.dart` | Feed deselects all nav tabs and has no back arrow; user loses location | Present Feed as pushed detail with back arrow and parent selected, or keep Shop selected with explicit Back |
| F9 | P2 | H8 | `home_screen.dart` | Shop hub header Row overflows at 130–200% text scale | Responsive Wrap/Flexible/ellipsis or stacked layout; test 1.3/1.5/2.0 scale |
| F10 | P2 | H2 | `home_screen.dart` | Language button shows bare `EN`/`ID`; fallback mismatch | Explicit "Bahasa: Indonesia / English" menu with checkmark/accessible label; fix fallback |
| F11 | P2 | H2 | `home_screen.dart` | Jargon/unclear subtitles ("alt text", "AI copy generation", "Push delivery…"); demo controls in production hub | Rewrite as plain localized task copy; explain terms or hide; gate demo buttons to demo sessions |
| F12 | P2 | H2 | `waiting_line_view.dart`; `active_chat_view.dart` | "Verified/Unverified" derived only from nonempty contact; incoming call always Verified | Rename to "Contact on file / No contact" or use real signal; never hardcode verified |
| F13 | P2 | H7 | `home_screen.dart` | Visitor context pane drops below 1100dp with no replacement access at 840–1099dp | Add sheet/drawer or toggle fallback; test 900/1024; define breakpoints |
| F14 | P2 | H8 | `home_screen.dart` | Shop hub flat 9 identical `AppTonalCard` rows, no grouping/priority | Group into ≤4 sections; quieter rows; order by frequency; progressive disclosure |
| F15 | P2 | H8 | `home_screen.dart` | Nav count badges 9sp (rail) / 10sp (bottom bar) | Use ≥11–12sp, comfortable pill height/padding and theme type scale |
| F16 | P2 | H1 | `home_screen.dart` | `_healthWarning` renders only on data + unhealthy; loading/error/unknown hidden; no chevron/CTA | Show explicit unknown/error row with CTA and semantics; never let warnings vanish on error |
| F17 | P2 | H1 | `home_screen.dart`; `waiting_line_view.dart` | No active business name, role, or business switcher in shell | Add compact business identity + role badge/switcher; persist and expose active context |
| F18 | P3 | H4 | `home_screen.dart`; `waiting_line_view.dart` | Bespoke nav buttons and toggle reimplement Material 3, ignore theme; DemoShell uses real `NavigationBar` | Use themed Material 3 components or shared primitives with identical states/semantics |
| F19 | P3 | H2 | `active_chat_view.dart` | Time formatting hardcodes 12-hour AM/PM and English "Today"/default "10:36 AM" | Locale-aware date/time formatting and localized relative labels |
| F20 | P3 | H6 | `home_screen.dart` | Storefront glyph reused for rail brand, Shop nav and feed placeholder | Give brand emblem its own mark; keep destination icons unique |

---

## 3. Persona Red Flags

- **Alex (Impatient Power User):** Desktop layout is fast, but the rail
  Settings gear never opens Settings and never highlights itself; no keyboard
  shortcuts or chat hotkeys; the Shop hub forces a 9-row scan to reach Publish
  or Insights; no business switcher; Back gesture breaks his flow.
- **Sam (Accessibility-Dependent User):** Chat back control is an unlabeled
  rotated chevron with a 32dp target; mobile nav is 4 unlabeled icons at ~40dp
  height; availability toggle is a custom 44x24 control; Reply pill ~20dp;
  language button announces only "EN"/"ID"; at 200% font scale the Shop header
  Row overflows; health warning card has no button affordance.
- **Sari (counter staff, Android phone, interrupted):** Relies on Counter
  availability to get work; the toggle is 24px tall in practice, gives no
  saving/error feedback, and can fail silently. Incoming call Decline/Accept
  are 40dp, so a rushed thumb can hit the wrong one. Staff also sees "Shop &
  Counter" although every shop tool is hidden.
- **Pak Budi (UMKM owner, low-end Android, Indonesian-first):** Opens the app
  to English labels and "Cedar St. Optical" / "412 Cedar St" data that is not
  his business; language switch reads only "ID" or "EN"; hub subtitles talk
  about "alt text", "AI copy generation" and "push delivery"; 9–10sp count
  badges are hard to read outdoors; no business identity confirms he is
  serving the right shop.

---

## 4. Minor Observations (product/UX pass)

- Count badges override `monoSm` to 9sp in the rail and 10sp in the bottom
  bar; keep at least 11–12sp.
- Rail brand mark and Shop destination use the same storefront glyph,
  weakening the navigation cue.
- Time labels are hardcoded 12-hour "AM/PM" and "Today" regardless of locale;
  Indonesian convention is 24-hour and "Hari ini".
- `OnDutyToggle` compact branch and `WaitingLineView` toggle duplicate the
  same availability concept with different visuals and labels.
- `Reset demo fixtures` / `Exit demo` appear as primary-ish outlined buttons
  in the same hub flow as production actions; hide them outside demo mode.
- `_healthWarning` uses an `errorContainer` card with no chevron or explicit
  "View" cue.
- Contrast looks sound across the sampled light palette; keep this while
  fixing type sizes and label clarity.

### Open questions from the review

1. Should the shell use themed Material 3 `NavigationBar`/`NavigationRail`
   instead of hand-rolled icon buttons, gaining labels, semantics, and 48dp
   targets for free?
2. What is the owner's real home: operational queue first with business tools
   under a clearly named "More/Business" area, or a business hub? The current
   "Shop" label makes publishing, team and settings undiscoverable.
3. How should the visitor dossier adapt at 840–1099dp without silently
   dropping verification, location and media context?
4. Where should availability and active-business identity live so they are
   globally visible instead of duplicated inside each subview?

---

## 5. Visual Craft Critique (second pass, from the goldens)

### What holds up visually

- **Palette has identity.** Warm cream paper (`#F5F2EB`), deep forest green,
  peach attention surface, and terracotta sit well together.
- **Type pairing is charming.** Fraunces for titles/names, humanist sans for
  body, mono for timestamps and counts.
- **Incoming call card is the clear visual hero.** Peach surface + orange
  waveform + full-width forest Accept pill reads instantly.
- **Desktop three-pane rhythm is sensible.** 72/76px rail → 340px queue → chat
  → 300px dossier is a calm, professional proportion.
- **Chat bubbles are clean.** White incoming / forest outgoing with timestamps
  outside the bubbles is restrained and readable.

### Visual issues ranked

1. **Orange is overloaded and loses meaning.** Same marigold/terracotta marked
   incoming-call urgency, "Unverified", rail/bottom-nav count badges, queue "?"
   badges, and the waveform. Warning, identity status and notification count
   should not share one hue.
2. **Section headers use three different visual languages.** "Counter
   availability" small grey; "Active Chat" tiny muted; "Shared Location" /
   "Shared Media" larger bold black; card titles serif. Four treatments on one
   screen read accidental.
3. **Queue list is visually flat.** Repeated pale-green "Reply" pills on every
   row form a noisy dotted column and compete with names; tiny corner check/`?`
   badges hanging off avatars read as noise.
4. **Incoming call action row is lopsided.** Tiny 32px white circular decline
   with a small red handset next to a wide forest Accept pill makes Decline
   look decorative or disabled.
5. **Surfaces separate too weakly.** White cards on cream and pale-green chips
   on cream have low contrast; hairlines nearly disappear in renders. Queue,
   chat and dossier columns read as the same value at a glance.
6. **Composition leaves too much dead space.** Chat messages occupy the top
   third; dossier's "Shared Media" empty card is a large pale block; queue
   ends at ~60% height.
7. **Dossier header looks like a marketing contact card.** Dark green band +
   centered 64px avatar + centered Fraunces name + centered status pill + an
   ambiguous "5:30 PM" pill in the header corner reads like a social profile
   template rather than an operations panel.
8. **Mobile chat stacks two bottom bars.** Composer bar directly above the
   64px bottom nav creates a heavy 110px+ footer and shrinks the thread.
   Header is also tight: name + inline Unverified pill + subtitle crowds left
   of the voice-call button.
9. **Active-state treatment is inconsistent and faint.** Rail, bottom nav,
   queue row and dossier each use a different "this is active" visual pattern.
10. **Typography detail.** Secondary text (previews, timestamps, subtitles) is
    very small and low-contrast against cream; dossier count "0" and queue
    count "4" are tiny beside the serif headings.

### Five highest-impact visual changes

1. Unverified becomes a neutral/outline chip; orange stays for urgency +
   counts only.
2. Unify section headers into one label style.
3. Quiet queue rows: drop repeated Reply pills for a row affordance; make the
   contact-status chip carry verification instead of micro avatar badges.
4. Fix the call card action row so Decline and Accept feel like one deliberate
   pair.
5. Deepen surface separation so cream, white cards and chips have distinct
   tonal steps.

---

## 6. Applied Status Log

### First visual restyle batch — applied 2026-12-19

Files: `lib/design_system/app_theme.dart`,
`lib/design_system/app_primitives.dart`,
`lib/screens/waiting_line_view.dart`,
`lib/screens/active_chat_view.dart`,
`test/design_system_test.dart`, refreshed goldens
(`waiting_line_mobile.png`, `active_chat_mobile.png`,
`active_chat_desktop.png`).

- **Orange/chip system:** `AppVerificationBadge` unverified state is a neutral
  outlined chip (`surfaceContainerLowest` + `outlineVariant` border, muted
  ink); verified keeps pine. Queue unverified corner badge is neutral stone.
  Attachment-sheet Gallery tile uses primary tint instead of orange. Orange
  remains for incoming-call urgency, count badges and the incoming dot.
- **Section headers:** added `AppTypography.sectionLabel` (12sp w700, 0.7
  tracking) and `AppSectionHeader` (muted label + optional trailing slot,
  header semantics). Applied to **Counter availability**, **Active Chat**,
  **Shared Location** and **Shared Media**.
- **Queue rows:** removed repeated "Reply" pills; each row ends in a quiet
  chevron with a 48dp tap region. Existing `queue-reply-*` keys preserved.
- **Incoming call actions:** paired 48dp buttons — labeled outlined Decline
  (error ink, flex 2) + filled Accept Call (flex 3), stadium shape.
- **Surface separation:** `AppSurface` hairline alpha raised to 0.85 and base
  tonal cards gained a restrained ambient shadow. Dossier cards, chat bubbles,
  queue strip and pane borders strengthened.
- **Tests:** `flutter analyze` clean; targeted tests pass; goldens updated.
  Full `flutter test` has pre-existing WIP failures in `feed_view_test.dart`
  (RenderFlex overflow at `feed_view.dart:587`) and `home_hub_test.dart`
  (hub entries pushed below the test viewport), unrelated to this batch.

### Second visual restyle batch — applied 2026-12-19

Files: `lib/screens/home_screen.dart`, `lib/screens/active_chat_view.dart`,
`test/home_shell_test.dart`, `test/demo_mode_test.dart`, refreshed goldens
(`waiting_line_mobile.png`, `active_chat_mobile.png`,
`active_chat_desktop.png`).

- **Dossier header:** replaced the centered contact-card treatment (green
  band, overlapping avatar, corner time pill) with a compact, left-aligned
  operational identity block: 52px avatar + name + subtitle + verification
  badge, then divider and two bordered stat tiles. Removes the ambiguous
  `5:30 PM` pill.
- **Mobile Active Chat:** bottom nav is hidden on the chat detail leaf screen
  so the composer sits alone at the bottom; the thread gains height and the
  double-bar footer is gone. Tests updated to verify nav is hidden and demo
  flow returns via the chat back control.
- **Active-state language:** rail and mobile bottom nav now share one
  selected treatment — mist fill + hairline + a 3px pine leading indicator
  bar — instead of two slightly different pill treatments.
- **Tests:** `flutter analyze` clean; `demo_mode_test`, `home_shell_test`,
  `design_system_test`, `waiting_line_test`, `home_staff_gating_test` pass;
  goldens refreshed.

### Remaining visual batches (not yet applied)

- Typography pass: secondary text contrast/size, count badge sizing.
- Product/UX findings F1–F20 remain open unless noted above (pre-existing
  WIP failures in `feed_view_test.dart` and `home_hub_test.dart` are outside
  this restyle).

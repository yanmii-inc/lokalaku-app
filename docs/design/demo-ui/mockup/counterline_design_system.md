---
name: "Counterline"
description: "A crisp, neighborly design system for local tenant staff workspaces handling live visitor queues, rich chat, and instant voice calls."
---

## Overview

Counterline brings the warmth and craft of a curated neighborhood shop counter to digital customer service. Built for local business staff—optical studios, apothecaries, bike workshops, and specialty stores—it pairs editorial calm with effortless message triage, one-tap call acceptance, and human-centered queue management.

The visual direction is **Botanical Atelier**: a warm alabaster-linen canvas (`#F5F2EB`) paired with deep pine (`#0E4D36`) for primary actions, navigation rails, and staff voice bubbles, accented by burnished terracotta-amber (`#B85014` / `#FCEAD9`) for incoming calls and priority highlights. Depth comes from warm ivory cards (`#FFFDF9`), soft ambient shadows, subtle gradients, and editorial serif headings.

## Colors

The palette anchors on **Deep Botanical Pine** for trust, availability, and primary call/queue actions, paired with **Burnished Terracotta Amber** for incoming calls, wait-time cues, and unverified visitor indicators on a **Warm Alabaster Linen** canvas.

- **Primary:** Deep botanical pine (`#0E4D36`) for primary actions, active navigation rail, and staff voice/message bubbles.
- **Secondary / Accent:** Burnished terracotta-amber (`#B85014` on `#FCEAD9`) for incoming call alerts, priority picks, and unverified status badges.
- **Surfaces:** Warm alabaster linen (`#F5F2EB`) with creamy ivory cards (`#FFFDF9`) and warm stone containers (`#ECE8DF`).
- **Status & Verification:** Verified customers carry a high-contrast pine badge (`#0E5A3E`); unverified visitors carry a warm terracotta-apricot badge so staff can triage at a glance.

```yaml
colors:
  accent: "#D97707"
  success: "#0E5A3E"
  on-success: "#FFFDF9"
  warning: "#B85014"
  on-warning: "#FFFDF9"
  verified: "#0E5A3E"
  on-verified: "#FFFDF9"
  light:
    primary: "#0E4D36"
    on-primary: "#FFFDF9"
    primary-container: "#19694B"
    on-primary-container: "#D8F3E5"
    secondary: "#B85014"
    on-secondary: "#FFFDF9"
    secondary-container: "#FCEAD9"
    on-secondary-container: "#6E2B07"
    tertiary: "#6B2D38"
    on-tertiary: "#FFFDF9"
    tertiary-container: "#FADCE0"
    on-tertiary-container: "#561D26"
    error: "#C82333"
    on-error: "#FFFDF9"
    error-container: "#FDE2E4"
    on-error-container: "#8B1722"
    background: "#F5F2EB"
    on-background: "#191C19"
    surface: "#F5F2EB"
    surface-dim: "#E3DED3"
    surface-bright: "#FFFDF9"
    surface-container-lowest: "#FFFDF9"
    surface-container-low: "#ECE8DF"
    surface-container: "#E3DED3"
    surface-container-high: "#DAD4C7"
    surface-container-highest: "#CFC8B9"
    on-surface: "#191C19"
    surface-variant: "#DDE7DF"
    on-surface-variant: "#494E48"
    outline: "#72766D"
    outline-variant: "#DDD7CA"
    inverse-surface: "#1D241E"
    inverse-on-surface: "#F5F2EB"
    inverse-primary: "#74D9A6"
  dark:
    primary: "#93D5AE"
    on-primary: "#003822"
    primary-container: "#1B5E3F"
    on-primary-container: "#93D5AE"
    secondary: "#FFB77D"
    on-secondary: "#4D2600"
    secondary-container: "#6E3900"
    on-secondary-container: "#FFEDE3"
    tertiary: "#FFB3B5"
    on-tertiary: "#561D22"
    tertiary-container: "#813F43"
    on-tertiary-container: "#FFDADA"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#111412"
    on-background: "#E1E3DE"
    surface: "#111412"
    surface-dim: "#111412"
    surface-bright: "#363A37"
    surface-container-lowest: "#0B0F0C"
    surface-container-low: "#191C1A"
    surface-container: "#1D201E"
    surface-container-high: "#272B28"
    surface-container-highest: "#323633"
    on-surface: "#E1E3DE"
    surface-variant: "#404942"
    on-surface-variant: "#BFC9C0"
    outline: "#8A938B"
    outline-variant: "#404942"
    inverse-surface: "#E1E3DE"
    inverse-on-surface: "#2E312E"
    inverse-primary: "#296A4A"
```

## Typography

**Fraunces** (a warm, optical soft-serif) anchors display titles and shop/visitor headings with craft character, while **Plus Jakarta Sans** provides crisp, high-legibility body copy for rapid chat scanning. **Source Code Pro** renders timestamps, call durations, and queue wait times with tabular precision.

**Iconography:** Use custom inline `<svg>` icons everywhere (`1.75px` rounded stroke with bespoke Counterline geometry). Do not load or use Material Symbols or any generic icon font.

```yaml
typography:
  display-lg:
    fontFamily: "Fraunces"
    fontSize: 36px
    fontWeight: 600
    lineHeight: 42px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Fraunces"
    fontSize: 28px
    fontWeight: 600
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Fraunces"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 30px
    letterSpacing: -0.2px
  headline-md:
    fontFamily: "Fraunces"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 26px
    letterSpacing: -0.15px
  title-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.1px
  label-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 18px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.25px
  mono-md:
    fontFamily: "Source Code Pro"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Source Code Pro"
    fontSize: 11px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0px
```

## Layout & Spacing

Counterline uses a **4px base grid** with an **8px primary rhythm**. On mobile (`390px`), the layout stacks vertically in a single fluid column with `16px` horizontal page gutters and a persistent bottom navigation bar. On desktop (`1280px`), the workspace expands into a three-pane counter grid: a deep pine left navigation rail, a warm stone queue & incoming call pane, a generous center active chat/call stage, and a right visitor context & media panel.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
```

## Elevation & Depth

Counterline achieves tactile depth through **Warm Tonal Layering**, **Soft Ambient Shadows**, and **Hairline Rings** (`outline-variant` at subtle opacity). The base canvas sits on warm alabaster linen (`#F5F2EB`), cards and chat bubbles float on creamy ivory (`#FFFDF9`) with soft ambient shadows, grouped sub-containers use warm stone (`#ECE8DF`), and sticky headers/composers use subtle frosted translucency.

## Shapes

The **Crisp Counter** shape language balances approachability with operational clarity: `8px` for action buttons and inputs, `10px` for queue and media cards, `12px` for chat message bubbles, and `9999px` (full pill) for status toggles, verified badges, and call accept/end controls.

```yaml
rounded:
  sm: 4px
  DEFAULT: 8px
  md: 10px
  lg: 12px
  xl: 16px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp and immediate so staff never feel delayed when answering a call or picking a visitor from the queue. Interactive button and toggle states respond in `100ms`, while drawers and incoming call banners enter smoothly over `220ms`. Respect `prefers-reduced-motion` and animate only `transform`, `opacity`, and color.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Warm, direct, and practical—like a helpful shopkeeper at the counter. Avoid corporate jargon or robotic prompts.
- **Capitalisation:** Sentence case for headings, labels, and status messages; Title Case only for proper shop and customer names.
- **Terminology:** Use **Visitor** (or **Customer** once verified), **Queue** (never "ticket backlog"), **Online / Away** for service status, and **Pick First** for serving a waiting visitor out of order.
- **Action labels:** Verb-first and immediate: `Accept Call`, `Pick First`, `Send Location`, `End Call`, `Go Offline`.
- **Numbers & times:** Always use `tabular-nums` (`mono-sm` / `mono-md`) for wait times (`4m wait`), call timers (`02:14`), and message timestamps (`10:42 AM`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Avatar** → `@components/avatar.html` — `avatar-image`, `avatar-editable`
- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`

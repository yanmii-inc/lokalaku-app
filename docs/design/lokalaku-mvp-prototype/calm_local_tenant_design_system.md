---
name: "Senja Calm Local"
description: "A modern, calm, and welcoming design system for adaptable local tenant landing pages—from neighborhood cafes and street sellers to public services and community organizations."
---

## Overview

Senja Calm Local balances quiet editorial clarity with approachable neighborhood warmth. Designed for local tenants of any scale—street-side stalls, independent shops, public service counters, or medium-to-large organizations—the system pairs generous breathing room and soft off-white tonal surfaces with deep eucalyptus greens and warm terracotta accents. The aesthetic is **Modern Editorial Minimalism** anchored by crisp, low-radius rectangular framing and hairline dividers, ensuring essential tenant details (location, multi-line hours, updates, gallery, and live chat) feel like a refined web landing page rather than a mobile app.

## Colors

The palette uses a calm eucalyptus green (`#0E5244`) as its primary anchor to evoke trust, freshness, and approachability, grounded by warm-neutral off-white surfaces (`#F8FAF7`) and a subtle terracotta accent (`#6F392F`) for location pins and warm highlights.

- **Primary:** Deep eucalyptus green for primary actions, active states, and the tenant's online/verified presence.
- **Secondary:** Muted sage for supporting chips, metadata pills, and calm secondary controls.
- **Tertiary:** Warm terracotta used sparingly for map pins ("We're here!"), unread indicators, and subtle editorial highlights.
- **Surfaces:** Layered off-white tones (`surface`, `surface-container-low`, `surface-container`, `surface-container-lowest`) create depth without heavy borders.

```yaml
colors:
  online-dot: "#16A34A"
  light:
    primary: "#0E5244"
    on-primary: "#FFFFFF"
    primary-container: "#2D6A5B"
    on-primary-container: "#A9E7D4"
    secondary: "#4D635C"
    on-secondary: "#FFFFFF"
    secondary-container: "#CFE8DF"
    on-secondary-container: "#526962"
    tertiary: "#6F392F"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#8B5045"
    on-tertiary-container: "#FFD0C8"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#ECEEEC"
    on-background: "#191C1B"
    surface: "#ECEEEC"
    surface-dim: "#D8DAD8"
    surface-bright: "#F8FAF7"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F2F4F1"
    surface-container: "#ECEEEC"
    surface-container-high: "#E7E9E6"
    surface-container-highest: "#E1E3E0"
    on-surface: "#191C1B"
    surface-variant: "#DBE5E0"
    on-surface-variant: "#404945"
    outline: "#707975"
    outline-variant: "#BFC9C4"
    inverse-surface: "#2E3130"
    inverse-on-surface: "#EFF1EE"
    inverse-primary: "#95D3C0"
  dark:
    primary: "#95D3C0"
    on-primary: "#00382D"
    primary-container: "#2D6A5B"
    on-primary-container: "#A9E7D4"
    secondary: "#B3CCC3"
    on-secondary: "#1F342E"
    secondary-container: "#354B44"
    on-secondary-container: "#A2BAB2"
    tertiary: "#FFB4A6"
    on-tertiary: "#522219"
    tertiary-container: "#8B5045"
    on-tertiary-container: "#FFD0C8"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#111413"
    on-background: "#E1E3E0"
    surface: "#111413"
    surface-dim: "#111413"
    surface-bright: "#373A38"
    surface-container-lowest: "#0C0F0E"
    surface-container-low: "#191C1B"
    surface-container: "#1D201F"
    surface-container-high: "#272B29"
    surface-container-highest: "#323534"
    on-surface: "#E1E3E0"
    surface-variant: "#404945"
    on-surface-variant: "#BFC9C4"
    outline: "#89938F"
    outline-variant: "#404945"
    inverse-surface: "#E1E3E0"
    inverse-on-surface: "#2E3130"
    inverse-primary: "#2B685A"
```

## Typography

A three-role typography system pairs **Wix Madefor Display** for expressive, geometric headings with **Instrument Sans** for crisp, highly legible body copy and **Red Hat Mono** for timestamps, coordinates, phone numbers, and status figures.

```yaml
typography:
  display-lg:
    fontFamily: "Wix Madefor Display"
    fontSize: 48px
    fontWeight: 700
    lineHeight: 56px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Wix Madefor Display"
    fontSize: 32px
    fontWeight: 700
    lineHeight: 38px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Wix Madefor Display"
    fontSize: 36px
    fontWeight: 600
    lineHeight: 44px
    letterSpacing: -0.25px
  headline-lg-mobile:
    fontFamily: "Wix Madefor Display"
    fontSize: 28px
    fontWeight: 600
    lineHeight: 34px
    letterSpacing: -0.2px
  headline-md:
    fontFamily: "Wix Madefor Display"
    fontSize: 24px
    fontWeight: 600
    lineHeight: 32px
    letterSpacing: -0.15px
  title-lg:
    fontFamily: "Wix Madefor Display"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: 0px
  title-md:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Instrument Sans"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 26px
    letterSpacing: 0px
  body-md:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0.1px
  label-lg:
    fontFamily: "Instrument Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Instrument Sans"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Instrument Sans"
    fontSize: 11px
    fontWeight: 500
    lineHeight: 14px
    letterSpacing: 0.3px
  mono-sm:
    fontFamily: "Red Hat Mono"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

The layout uses a **Fixed-Max-Width Grid** on desktop (`max-w-6xl`, 1152px) centered with generous horizontal margins, collapsing cleanly to a single-column **Fluid Grid** on mobile. A strict 8px spacing scale (with 4px half-steps) governs all internal padding and section rhythm.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 56px
  page-margin: 24px
```

## Elevation & Depth

Hierarchy relies primarily on **Tonal Layers** (`surface` -> `surface-container-low` -> `surface-container-lowest`) and subtle 1px `outline-variant` hairlines rather than heavy drop shadows. Only floating interactive elements—such as the bottom-right chat popup, the circular hero logo badge, and the expanded chat drawer—use soft, low-opacity ambient shadows to signal elevation above the page plane.

## Shapes

Crisp, minimal corner radii (`2px`–`6px`) give the landing page an editorial, architectural structure rather than a rounded mobile-app feel. Circular shapes (`full`) are strictly reserved for the tenant's hero logo, user avatars, and status dots.

```yaml
rounded:
  sm: 2px
  DEFAULT: 4px
  md: 6px
  lg: 24px
  xl: 28px
  full: 9999px
```

## Motion & Micro-interaction

Motion is calm, unhurried, and purposeful. Subtle parallax scrolling gives depth to the hero banner without disorienting the reader. The floating greeting popup gently enters a couple of seconds after page load, and tapping it smoothly expands the full-height chat panel.

```yaml
motion:
  state-change:
    duration: 150ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 300ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
  popup-greet:
    duration: 400ms
    delay: 1800ms
    timingFunction: cubic-bezier(0.16, 1, 0.3, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Warm, neighborly, clear, and concise. Avoid corporate jargon; speak like a helpful local host ("Mari kak, cari apa?", "Open daily", "We're here!").
- **Capitalisation:** Sentence case for headings, buttons, and status labels; natural casing for short social updates.
- **Action labels:** Clear verb-led actions (`Send message`, `Get directions`, `View all gallery`, `Start voice call`).
- **Numbers & timestamps:** Use `tabular-nums` for hours, phone numbers, distances, and chat timestamps.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Avatar** → `@components/avatar.html` — `avatar-image`, `avatar-editable`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`

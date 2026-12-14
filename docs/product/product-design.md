# Lokalaku Product Experience Design

**Status:** Baseline UX/UI direction for product design; not a comparison to current screens  
**Inputs:** `domain-model.md`, `information-architecture.md`, PRD v0.6  
**Scope:** Owner/staff mobile app and direct-entry tenant website/widget; operator surface principles; future capabilities remain gated/deferred.

## 1. Product experience

Lokalaku should feel like a dependable way for a small business to be reachable and serve customers—not an AI demo, a generic analytics dashboard, or a website-builder wizard.

The experience has two modes:

- **Establish presence:** help an owner enter enough accurate information, review the public result, and publish quickly.
- **Serve customers:** help the team recognize and handle incoming work with honest status and clear recovery when something fails.

The consumer’s experience should be business-led: a real business name, useful facts, actual services, location/hours, and contact actions. The product brand should support trust and clarity without competing with the tenant’s identity.

## 2. Experience principles

1. **Make the next useful action obvious.** Put unanswered work and publish blockers ahead of summary metrics.
2. **Keep business facts authoritative.** Show what is known; do not fill missing facts with AI-generated guesses.
3. **Separate “open” from “ready to respond.”** Hours and staffing are different truths.
4. **Use one operational mental model.** Chats and callbacks are distinct interaction types in a shared work context.
5. **Make failure recoverable.** Show whether a publish, send, or callback request succeeded and how to retry safely.
6. **Progressive setup, not a data dump.** Ask for essential business facts in a sensible order; make enrichment optional where requirements allow.
7. **Design for real use conditions.** One-handed Android, interruptions, bright environments, Bahasa-first text, and weak consumer connections.
8. **Avoid decorative complexity.** Components and motion should clarify state or action, not decorate empty space.

## 3. Visual direction

### 3.1 Character

**Working direction: “local business, clearly open for business.”** Use a compact, practical owner-app interface and a confident, content-first tenant page. The memorable element is the business’s own name, photo, hours, and services—not a branded gradient or AI illustration.

This is a provisional product direction because the repository has no supplied brand guide in the PRD. Validate it against approved Lokalaku brand assets before treating the palette as final.

### 3.2 Provisional color tokens

| Token | Value | Use |
|:---|:---|:---|
| `ink` | `#202C2A` | Primary text and high-emphasis content |
| `paper` | `#F4F7F2` | Main neutral background |
| `surface` | `#FFFFFF` | Form and content surfaces |
| `forest` | `#146B5B` | Primary action, selected navigation, positive state |
| `mist` | `#DDECE7` | Quiet selected surface and secondary emphasis |
| `marigold` | `#E5A92E` | Attention/pending cue; pair with dark text, never use alone to communicate state |
| `error` | `#B42318` | Destructive/error state with explanatory text |

Keep `open`, `closed`, `on duty`, `off duty`, `pending`, and `failed` explicit in words/icons. Color is a secondary cue. Validate all text/background combinations against WCAG contrast expectations during visual QA; do not assume the token name guarantees accessible contrast.

### 3.3 Typography

- Prefer native/system sans-serif stacks to preserve performance and reliable Indonesian/English glyph coverage.
- Use one family per surface; establish hierarchy through size, weight, and line spacing rather than decorative font pairing.
- Product copy uses sentence case, simple verbs, and short labels.
- Keep critical states and actions readable at Android text scaling and browser zoom.
- Avoid long all-caps labels and technical identifiers in user-facing text.

### 3.4 Layout and density

- Use a consistent 4/8 spacing rhythm, with larger spacing only to separate major tasks.
- Use left alignment for forms, queues, and information. Reserve centered layout for focused confirmation/empty states.
- Do not wrap every field or section in a card. Use grouping, spacing, headings, and dividers to communicate hierarchy.
- Owner app: optimize queue scanning and quick actions; keep content density moderate rather than dashboard-like.
- Tenant site: one-column mobile reading flow; put essential identity and contact actions before explanatory content.
- Use minimum 48dp mobile action targets where practical and at least 44px targets on web.

## 4. Layout concepts

### 4.1 Owner/staff queue

```text
┌──────────────────────────┐
│ Business name   On duty  │  Context + team reachability
├──────────────────────────┤
│ Inbox  All | Chats | Callbacks
│ Needs attention          │  Prioritized work, not analytics
│ ┌──────────────────────┐ │
│ │ Visitor · 4 min      │ │  Type, age, latest context,
│ │ Needs a reply        │ │  unread/unanswered, handler hint
│ └──────────────────────┘ │
│ ┌──────────────────────┐ │
│ │ Callback · 12 min    │ │
│ └──────────────────────┘ │
├──────────────────────────┤
│ Inbox   Business   Team  │  Owner navigation
└──────────────────────────┘
```

For staff, replace owner-only Business/Team destinations with an availability/account path. Keep the on-duty state visible from operational work. A queue empty state explains that there is no current work and offers a useful next step (for example, verify the published link), without inventing analytics.

### 4.2 Owner first-publish flow

```text
Create business → Essential facts → Hours/location
                → Services/content → Review preview
                → Publish → Live link + operational inbox
```

Show progress and save/resume. Ask for optional photos and enrichment at a point where they add value, not as unexplained blockers. A failed first build gets a clear retry path; a failed republish states that the last live version remains available if that is the actual system outcome.

### 4.3 Tenant website

```text
Business name + open status
Primary action: Chat / Request callback
Quick answers
About
Services and price notes
Gallery
Hours and location
Other enabled contact options
Attribution footer
```

The first view answers “Is this the right business, is it open, and how do I reach it?” The chat bubble appears only after the PRD delay and never opens automatically. A compact sticky action may be tested on mobile, but it must not obscure content or keyboard focus.

## 5. Interaction and content patterns

### 5.1 Status language

- Distinguish “Buka sekarang / Tutup” from “Tim siap menerima pesan/panggilan.”
- Use a visible timestamp/age for queued work.
- “Sedang dibalas oleh {nama}” is a soft presence hint, never a lock.
- Use “Terkirim” only after acknowledgement; otherwise show “Mengirim” or a retryable failure.
- A callback is “Selesai” only when the member intentionally marks it handled; opening the dialer alone is not success.

### 5.2 Forms and validation

- Group fields by the decision they support: identity, location/hours, services, contact preferences, public content.
- Show required vs optional before entry and explain why sensitive data is requested.
- Preserve input when validation/network failure occurs.
- Validate at the field and form level; present error next to the affected input and focus the first invalid field on submit.
- Do not ask consumers to create an account. Keep callback name/phone required and note optional per PRD.

### 5.3 Empty, loading, and failure states

| State | Pattern |
|:---|:---|
| No published website | Explain the next blocking step and offer “Lanjutkan pengaturan”. |
| Empty inbox | Confirm there are no new chats/callbacks; keep business/on-duty status visible. |
| No services/photos | Omit the public section when appropriate; owner view explains the public effect and offers an optional add action. |
| No team members | Explain how to invite staff; do not imply owner coverage is absent if the owner can handle inquiries. |
| Offline/stale queue | Keep cached context visibly timestamped; disable unsafe mutations and offer retry. |
| Build failure | Identify whether a live version remains; provide a safe retry and preserve edits. |
| Message failure | Keep draft text, state that it was not sent, allow retry, prevent accidental duplicate send. |
| Notification issue | Explain the device setting and give a direct recovery instruction. |
| Callback success | Confirm that the request reached the business, not that the business has already called. |

## 6. Motion and feedback

- Motion confirms user action or state change: expanding quick answers, opening chat, confirming a publish result, updating a queue item.
- Keep transitions short, avoid layout-jumping behavior, and honor reduced-motion preferences.
- Do not animate every list row or auto-open a full-screen widget.
- Provide immediate pressed/loading/disabled feedback to prevent duplicate actions on slow networks.

## 7. Language and localization

- Bahasa Indonesia is the default; English is supported as the secondary locale.
- Use everyday, respectful language suitable for a small business owner and consumer.
- Keep one action verb consistent across controls, confirmation, and status.
- Avoid system terms such as “tenant,” “RPC,” “escalation stage,” or enum names in the UI.
- Format phone numbers for display without changing the stored value; use Indonesian local expectations without assuming every user has WhatsApp.
- Keep examples neutral until pilot city/vertical is chosen.

## 8. Platform-specific expression

### Owner/staff app

- Respect Android navigation, keyboard, back behavior, permissions, and text scaling.
- Keep the primary operational queue close to the app’s entry point.
- Owner-only management is visible only to owners; staff gets operational work and personal duty controls.
- High-impact actions (remove member, unpublish, delete) require confirmation that names the consequence.

### Tenant website/widget

- Favor semantic HTML and static content. Defer widget code until needed and preserve the PRD performance budget.
- Design a single-page hierarchy that remains useful if the widget or network fails.
- Use real business-provided photos and content; never let a broken image obscure contact information.
- Keep chat and callback entry actions discoverable without competing with the business identity.

## 9. Design-system implementation boundary

These are product-level foundations, not a mandate to retrofit every existing screen before the product design is validated:

- Define semantic tokens and reusable controls separately for Flutter and Astro; do not create a cross-repository code dependency.
- Start with the surfaces in the product IA and add a primitive only when at least two related use cases need it.
- Preserve existing screen behavior until the later design-to-implementation gap review decides what to change.
- Treat the colors above as provisional; replace them only with approved brand evidence or tested design rationale.

## 10. Design validation checklist

- Can an owner reach the first publish without unnecessary setup?
- Can staff recognize urgent/unanswered work and act with one hand?
- Can consumers verify identity, hours, services, and contact options without an account?
- Are business hours and team reachability clearly different?
- Are permissions reflected in navigation and still enforced by the service?
- Can each error be understood and recovered from?
- Does the experience remain usable with large text, keyboard-only web use, reduced motion, and slow network?
- Do the live website and preview show the same canonical business facts?

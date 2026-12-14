# Lokalaku Information Architecture

**Status:** Product design baseline derived from `domain-model.md` and PRD v0.6  
**Design target:** Business-first MVP, with gated M003/M004 surfaces and explicit post-MVP boundaries.

## 1. Goals and scope

Organize the product around the work people need to do—not around PRD headings, database tables, or the existing screen inventory. The two MVP surfaces are:

- **Owner/staff mobile app:** establish business presence and handle incoming work.
- **Tenant website + widget:** help an unauthenticated consumer decide whether to contact a business and complete that contact.

The operator/admin surface is separate. Discovery and Virtual Queue remain future capabilities. Voice calls and GBP are represented only as gated extensions.

## 2. User roles and contexts

| User | Main job | Context that affects IA |
|:---|:---|:---|
| Owner | Publish a credible business presence quickly; keep it accurate; manage team; ensure customer inquiries are answered. | Android-first, often interrupted, one-handed use, low-end devices; first publish target under five minutes. |
| Staff | See and handle chats/callbacks; know whether someone else is responding; control own on-duty state. | Android phone, fast queue scanning, minimal setup, must not see owner-only editing controls. |
| Direct-entry consumer | Verify business identity/open status/services and contact it. | Browser only, no account/app, mostly mobile, possibly weak network, high intent. |
| Discovery consumer | Find a nearby business and start the same interaction. | Future; form factor and first cohort are open. |
| Operator | Monitor reliability, adoption, abuse, and platform controls. | Separate administrative web workspace; high information density is appropriate. |

## 3. Priority tasks and decisions

Priority is a design estimate from the PRD, not measured analytics.

| Rank | Task | User | Frequency / urgency | Design implication |
|:---:|:---|:---|:---|:---|
| P0 | Publish a useful website | Owner | Infrequent, high business value, strict <5 min target | Progressive, resumable setup; show only blockers to publish; keep optional enrichment optional. |
| P0 | Respond to a new chat | Owner/staff | Frequent, time-sensitive | Operational queue is the default post-onboarding destination; unread/unanswered/age visible. |
| P0 | Handle a callback | Owner/staff | Time-sensitive | Show callback as a distinct queue item with contact actions and clear completion state. |
| P0 | Find trustworthy hours/location/contact details | Consumer | Frequent, high intent | Put open status, location, key services, and contact options before long-form content. |
| P1 | Keep profile/site accurate | Owner | Occasional, high impact | One business hub for profile facts and public preview; show which facts affect the published site. |
| P1 | Invite/remove a staff member | Owner | Occasional, access-sensitive | Separate team administration from daily queue handling; explain invite expiry/removal consequences. |
| P1 | Change on-duty state | Staff/owner | Daily, time-sensitive | Persistent and discoverable, with clear effect on team reachability. |
| P1 | Diagnose missed alerts | Owner/staff | Occasional, high urgency | Surface device-health problems at the point of operational impact; provide recovery actions. |
| P2 | Review weekly performance | Owner | Weekly | Keep analytics secondary to live work; label metric period and meaning. |
| P2 | Manage GBP connection | Owner | Rare, gated | Separate, owner-only integration flow; preserve copy-link fallback. |
| Future | Discover businesses / manage queue | Consumer/team | Not MVP | Keep the canonical domain reusable, but do not add MVP navigation for deferred capabilities. |

## 4. Information inventory

| User task | Needed information | Actions | Main domain concepts |
|:---|:---|:---|:---|
| Publish site | Profile completeness, preview, publish state, build result, public URL | Edit, preview, publish/unpublish, copy link | Business, Business Website, Service offering, Photo |
| Scan incoming work | Interaction type, age, last activity, unanswered/unread state, source, visitor context, handling hint | Open, filter, reply/contact, mark done | Conversation, Message, Callback, Visitor |
| Reply to chat | Message history, current visitor message, soft-claim hint, quick replies, lead details if volunteered | Reply, resolve, block/report | Conversation, Message, Visitor |
| Handle callback | Name, phone, optional note, age/status | Call back, open WhatsApp, mark handled | Callback, Visitor |
| Manage team | Member identity/role, on-duty state, invite status/expiry | Invite, revoke, remove; self duty toggle | Membership, Invite |
| Verify business data | Identity, category, address/pin, hours/exceptions, services, photos, contact settings | Edit, save, preview | Business profile, Service offering, Photo |
| Understand reachability | Business open status vs team on-duty status, expected reply estimate | Toggle own duty; follow recovery guidance | Business open status, On-duty, Team reachability |
| Understand performance | Time-bounded counts and reply-time measures | Change period/read explanation | Event, Derived measure |

## 5. Navigation model

### 5.1 Owner/staff app

Use a role-aware shared application shell, not separate owner and staff products. Owner-only destinations/actions are hidden from staff; authorization remains enforced by the service. The default after required onboarding is operational work, not a metrics dashboard.

```text
Owner
├── Inbox
│   ├── All
│   ├── Chats
│   ├── Callbacks
│   ├── Conversation detail
│   └── Callback detail
├── Business
│   ├── Setup/readiness
│   ├── Profile
│   ├── Services and photos
│   ├── Website content and preview
│   └── Publish status and link
├── Team
│   ├── Members and on-duty state
│   └── Invitations
└── More
    ├── Insights
    ├── Notification health
    ├── Contact and response settings
    ├── Account
    └── GBP (only when approved/enabled)

Staff
├── Inbox
│   ├── All
│   ├── Chats
│   ├── Callbacks
│   ├── Conversation detail
│   └── Callback detail
├── Availability (own on-duty state)
└── More
    ├── Notification health
    └── Account
```

The unified queue is a **design recommendation**: the PRD says callbacks are a distinct item type but does not require a separate top-level destination. Validate the combined `All / Chats / Callbacks` model with owners and staff. If interviews show the two workflows require materially different scanning, retain distinct inbox views under the same operational area.

### 5.2 Consumer direct-entry website

```text
Business Website (single page)
├── Business identity + open status + primary contact actions
├── Quick answers
├── About
├── Services/products
├── Gallery
├── Hours and location
├── Contact options
└── Footer / Lokalaku attribution

Contact widget
├── Chat
│   ├── Conversation
│   ├── Auto-reply and expected-response status
│   └── Optional lead capture when unanswered
└── Callback request
    ├── Name and phone
    ├── Optional note
    └── Confirmation
```

This follows the PRD’s anchored section order. The widget must not auto-open. Direct-entry consumers are never sent to an app installation or account-creation flow.

### 5.3 Separate operator and future surfaces

- **Operator:** overview/reliability, business list/detail, abuse/takedowns, and feature flags. Keep separate from tenant navigation.
- **Discovery (future):** search/map/list → business profile → shared chat/callback/call entry. It reuses the same Business/Interaction model.
- **Virtual Queue (future):** only add after vertical, queue ownership, and state transitions are resolved.

## 6. High-priority task flows

### 6.1 Owner reaches first publish

```mermaid
flowchart TD
  A[Sign in] --> B{Active business?}
  B -- No --> C[Create business]
  B -- Yes --> D[Open Business]
  C --> E[Add essential identity and contact facts]
  D --> E
  E --> F[Set location and hours]
  F --> G[Add services or skip optional enrichment]
  G --> H[Write or draft website content]
  H --> I[Review facts and preview]
  I --> J{Publish blockers?}
  J -- Yes --> K[Fix only required blockers]
  K --> I
  J -- No --> L[Publish]
  L --> M{Build succeeds?}
  M -- Yes --> N[Show live URL and next step]
  M -- No --> O[Keep prior live version or explain first-publish recovery]
```

The exact required profile fields and optional steps must be validated against the five-minute goal. Do not make AI generation mandatory for core reachability.

### 6.2 Team handles an inquiry

```mermaid
flowchart TD
  A[Alert or open Inbox] --> B[Scan ordered queue]
  B --> C{Interaction type}
  C -- Chat --> D[Open conversation]
  D --> E[Review history and teammate hint]
  E --> F[Reply or resolve]
  C -- Callback --> G[Open callback]
  G --> H[Call back or WhatsApp]
  H --> I[Mark handled when appropriate]
  F --> J[Return to queue]
  I --> J
  B --> K[Empty queue]
  K --> L[Explain current reachability and how to share the site]
```

### 6.3 Consumer contacts a business

1. Land directly on the page and confirm business name, open status, and what it offers.
2. Read the top answers or choose a contact action.
3. If chatting, open the panel only after an explicit action; retain page context.
4. Show sending/acknowledged/offline states honestly.
5. If unanswered, ask for optional callback details without blocking continued chat.
6. If requesting callback, collect the minimum required details and confirm the request.

### 6.4 Invite staff

Owner opens Team → sees active members and current duty → creates a staff invite → shares one-time invite link/QR → invitee accepts and joins → owner can revoke/remove with clear consequences. Expired/revoked invitations provide recovery (create a new invite) rather than a dead-end.

## 7. Screen inventory

| Screen / surface | Primary user and job | Default information and actions | Key states / permissions |
|:---|:---|:---|:---|
| Sign-in | Owner/staff access account | Email, send magic link, link-sent guidance | Invalid email, resend, expired link, network failure |
| Business setup | Owner creates/finishes profile | Step/progress context, essential facts first | Save/resume, validation, map permission denied, offline |
| Business home/readiness | Owner understands what is live or blocking publish | Publish state, actionable blockers, preview entry | Draft, queued/building, live, build failed, suspended |
| Profile editor | Owner maintains business facts | Grouped identity, location, hours, services, contacts | Field-level validation, unsaved changes, permission denied |
| Content review | Owner approves public copy | Generated/manual content next to its source facts | AI unavailable, missing facts, edited value conflict, approve/regenerate |
| Website preview | Owner checks consumer experience | Actual page layout and enabled contact options | Draft/live version indicator, stale preview, build failure |
| Operational inbox | Owner/staff scan actionable work | Age, type, unread/unanswered, last activity, visitor context, handler hint | Loading, empty, offline/stale, permission denied |
| Conversation detail | Owner/staff respond | Chronological messages, business identity, optional lead details | Sending, failed send/retry, soft claim, closed, blocked visitor |
| Callback detail | Owner/staff contact requester | Name, phone, note, created time/status | New/handled/expired, dialer unavailable, invalid contact |
| Team | Owner administers access | Members, roles, on-duty, invite states | No staff, at member limit, revoked/expired invite |
| Availability | Staff/owner changes own duty state | Current duty and effect on reachability | Saving, offline, permission denied |
| Notification health | Owner/staff restore alert reliability | Permission/device status and exact recovery action | Unsupported OEM state, test push success/failure |
| Insights | Owner reviews weekly business response | Defined period and meaningful measures | No data, partial data, load failure |
| Contact/settings | Owner configures channel preferences | Each enabled channel with its required value and preview | Missing contact value, channel unavailable, save failure |
| Tenant Website | Consumer verifies and contacts business | Identity/open status, primary actions, useful answers, services/location | Missing sections omitted gracefully; slow connection |
| Chat widget | Consumer asks a question | Business identity, messages, expected reply, optional lead capture | Delayed load, offline, send retry, PoW, decline lead capture |
| Callback form | Consumer requests follow-up | Name, phone, optional note, clear consent/context | Validation, duplicate tap, success, network retry |
| Operator dashboard | Platform operator handles platform health | Reliability, funnel, tenants, abuse, flags | Access denied, stale metrics, confirmation for destructive actions |
| Discovery (future) | Consumer finds nearby services | Search, filters, map/list, shared profile | Location denied, no matches, stale availability |
| Queue (future) | Consumer/team coordinates service | Queue position and operational state | Lifecycle awaits vertical/product definition |

## 8. Information hierarchy and representation

- **Primary:** what the user needs to decide or do next—publish blocker, unanswered conversation, callback age, business identity, open/reachable status.
- **Secondary:** context needed for a safe decision—recent messages, service details, teammate handling hint, source of visitor.
- **On demand:** full profile editing, prior history, technical notification guidance, detailed analytics definitions.
- **Internal:** tokens, raw IDs, build payloads, escalation internals, and database enum names; do not expose these as user-facing language.

Representation choices:

| Task | Representation | Rationale |
|:---|:---|:---|
| Scan new work | Prioritized list grouped/filtered by interaction type | Optimize rapid recognition and action, not metrics browsing. |
| Read one conversation | Chronological thread | Message order is the user’s primary mental model. |
| Understand publish readiness | Short checklist with only blocking items first | Supports a fast first publish and recovery. |
| Edit business facts | Chunked forms grouped by consumer purpose | Avoid one long schema-shaped form. |
| Compare team availability | Member list with role and duty state | The decision concerns people and current coverage. |
| Review weekly performance | Small number of time-labelled measures with plain-language definitions | Avoid decorative KPIs. |
| Browse a business | Single mobile-first page with anchored sections | Matches direct-entry intent and PRD requirements. |

## 9. Responsive, accessibility, and recovery requirements

- Mobile owner/staff app is Android-first; one-handed operation and interruptions are expected.
- Consumer site and widget work at narrow mobile widths and low bandwidth; prioritize text and real business facts before optional media.
- Meet PRD accessibility requirements: semantic web structure, keyboard use, sufficient contrast, editable image alt text, and ≥44px web targets. Use at least 48dp targets in the mobile app where platform conventions allow.
- All status must be conveyed with text/icon as well as color.
- Define loading, empty, error, offline/stale, success, and permission-denied states for each core flow.
- Preserve draft content and form input through recoverable errors; never imply a message/callback was sent until acknowledged.
- Respect system text scaling and reduced motion; focus stays visible and moves predictably in forms/dialogs.

## 10. Open questions and assumptions

1. The exact minimum publish fields and which setup sections may be skipped.
2. Whether `All / Chats / Callbacks` is the right operational inbox model or separate views are easier for local teams.
3. Holiday/temporary-hours precedence, date/range behavior, and whether explanatory closure notes are public.
4. Callback “handled” definition and expiry behavior.
5. Category taxonomy and initial business segment (PRD §8 #3).
6. Consumer-facing staff identity (PRD §8 #7).
7. The source of design/brand assets and whether tenant sites can ever choose a theme; no arbitrary customization is assumed in MVP.
8. Discovery form factor/cohort and queue vertical are deferred per PRD §8 #9/#10.

## 11. Traceability

| IA decision | Domain concepts | PRD |
|:---|:---|:---|
| Shared Business hub and fast setup | Business, Business Website, Services, Photos | §§1.7, 3.1, 5.1–5.3 |
| Operational inbox as post-onboarding default | Conversation, Message, Callback, Membership | §§3.1, 5.7, 5.9–5.11 |
| Business open vs team reachability separated | Business open status, On-duty, Team reachability | §§2.1–2.3, 5.1, 5.6, 5.10 |
| Direct-entry consumer without account/install | Visitor, Business Website, Conversation, Callback | §§1.8, 3.1, 5.2, 5.7, 5.9 |
| Owner-only business/team administration | Membership, Business profile, Invite | §5.10 |
| Calls/GBP gated; discovery/queue deferred | Call, Discovery, Queue entry | §§5.4–5.5, 5.8, Appendix A |

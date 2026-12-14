# Lokalaku Domain Model

**Status:** Product model derived from PRD v0.6  
**Purpose:** Establish business concepts and rules before information architecture, visual design, or implementation comparison.

## 1. Purpose and scope

Lokalaku helps a local business publish a useful online presence and reliably respond to consumers. The MVP is business-first: a direct-entry tenant website and an owner/staff app share one business domain. Consumer discovery is a later entry point into that same domain, not a separate catalog.

This model separates business meaning from the current database and app structure. It distinguishes facts specified by the PRD from reasonable interpretations and unresolved decisions:

- **Specified:** directly required by PRD v0.6.
- **Inferred:** needed to make the product model coherent, but not explicit in the PRD.
- **Open:** needs a product decision; design must not silently assume an answer.

## 2. Model summary

A **Business** owns a profile, service offerings, photos, and a public **Business Website**. People act for a business through an active **Membership** with an owner or staff role. Consumers arrive without an account, learn about a business, and create an **Interaction** through chat or a callback request. A team handles those interactions. Calls are a gated MVP capability; discovery and virtual queues are post-MVP.

The product has two independent availability concepts:

1. **Business open status** — whether local business hours say the business is open at a given time.
2. **Team reachability** — whether at least one active team member is on duty and can receive calls/alerts.

They answer different consumer questions and must never be represented by one ambiguous “available” state.

## 3. Glossary

| Canonical term | Definition | Synonyms / notes | Confidence |
|:---|:---|:---|:---|
| Business | A local organization or service provider that uses Lokalaku to publish information and serve consumers online. | Tenant; business is preferred user-facing language. | Specified |
| Business profile | The trusted facts about a business: identity, category, description, location, hours, services, photos, and contact channels. | Profile; canonical source for public surfaces. | Specified |
| Business Website | The business’s public, static, mobile-first web presence. | Tenant Website; site. | Specified |
| Owner | A person with authority to manage the business, profile, website, team, and settings. | Business owner. | Specified |
| Staff member | A person invited by an owner to handle consumer interactions and manage their own on-duty state. | Staff. | Specified |
| Membership | A person’s role and active relationship to one business. | Team membership. A person may belong to multiple businesses in the data model. | Specified |
| On-duty state | Whether a particular active member is currently willing to receive work and alerts. | Per-person availability. | Specified |
| Team reachability | Derived business-level signal that at least one active member is on duty. | `availability_on` in PRD vocabulary; not the same as open hours. | Specified |
| Business open status | A time-dependent interpretation of the business’s weekly hours, timezone, and applicable exceptions. | “Buka sekarang / Tutup”. | Specified; exception rules partly open |
| Service offering | A service or product a consumer can learn about, with optional price text and note. | Service/product. | Specified |
| Visitor | An unauthenticated consumer identity scoped to a business interaction on the web. | Anonymous visitor. A visitor does not need a Lokalaku account. | Specified |
| Conversation | A continuing chat thread between a visitor and a business team. | Chat; includes messages and operational status. | Specified |
| Message | One visitor, team, or system entry in a conversation. | Chat message. | Specified |
| Lead details | Optional visitor name and contact details collected to enable follow-up after an unanswered inquiry. | Lead capture. Must remain optional. | Specified |
| Callback request | A consumer request for the business to contact them by phone/WhatsApp, with an optional note. | Callback. A separate interaction type, even if presented in one work queue. | Specified |
| Call | A browser-to-business audio interaction, available only behind the M003 feature and device gates. | Voice call. | Specified, gated |
| Consumer discovery | A future way to find businesses by need, location, category, or service, backed by the same Business domain. | Discovery. | Specified, post-MVP |
| Virtual queue entry | A future consumer place in a business/service queue. | Queue visit. Exact verticals and rules remain undecided. | Open, post-MVP |

## 4. Actors and roles

| Actor | Goal and responsibility | Scope and constraints | Confidence |
|:---|:---|:---|:---|
| Business owner | Establish a credible online presence, publish it quickly, keep information current, delegate inquiry handling, and monitor team/service health. | Owner-only controls include profile/content, publish, team, settings, insights, and integrations. | Specified |
| Business staff | Respond to chats and callbacks, use quick replies, manage their own on-duty state, and help consumers. | Must not edit profile/site content or team membership. | Specified |
| Direct-entry consumer | Verify business information and reach the business without an account or app installation. | Enters through search, maps, or a shared link; often on mobile and a slow network. | Specified |
| Discovery consumer | Find nearby services and continue into the same interaction experience. | Post-MVP; form factor is unresolved. | Specified / Open |
| Platform operator | Monitor reliability, adoption, abuse, and platform controls. | Uses a separate operator/admin surface; not part of tenant membership. | Specified |
| External platforms | Provide auth, push delivery, static hosting/build execution, and optional GBP integration. | Technical actors; not business roles. | Specified |

## 5. Domain concepts and relationships

| Concept | Identity / continuity | Key relationships | Lifecycle or derived state |
|:---|:---|:---|:---|
| Business | Stable business identity | Has profile, services, photos, website, memberships, visitors, and interactions. | Draft, published, or suspended are PRD/schema terms; the exact business-vs-site lifecycle needs clarification. |
| Person account | Authenticated person identity | Can hold memberships in one or more businesses. | Account/session lifecycle is governed by auth and deletion rules. |
| Membership | One person’s relationship to one business | Belongs to exactly one Business and one Person. | Active or removed; owner or staff. On-duty is a separate state. |
| Invite | A time-limited invitation to join a business | Created by an owner; accepted by a person to create Membership. | Pending, accepted, revoked, or expired. |
| Service offering | A listed service/product | Belongs to one Business; may have a price and explanatory note. | Ordered for presentation; no transactional checkout. |
| Photo | A business image and its presentation metadata | Belongs to one Business; may be selected as hero and have alt text. | Original and processed variants; up to 12 per site in MVP. |
| Business Website | Public representation generated from Business facts and approved content | One primary website per Business in MVP. | Content versions/build status are distinct from whether a version is publicly live. |
| Visitor | Anonymous consumer identity within a business context | Belongs to one Business; may create conversations, callbacks, calls, and reports. | May gain optional contact details or become blocked. |
| Conversation | A chat interaction with continuing history | Belongs to one Business and Visitor; contains Messages. | Open/closed, unread, unanswered, and lead-capture-needed are distinct operational conditions. |
| Message | An immutable interaction entry | Belongs to one Conversation; sent by visitor, team, or system. | Delivery/read receipts are transport/handling metadata. |
| Callback request | A request to contact a visitor | Belongs to one Business and may be linked to a Visitor. | New, handled, or expired. |
| Call | A live audio attempt | Belongs to one Business and may be linked to a Visitor; answered by a member. | Requested/ringing/answered/ended with an outcome; M003-gated. |
| Event/measure | A recorded business event or derived aggregate | Scoped to a Business; feeds operator/owner insights. | Event vocabulary and aggregate definitions must remain explicit. |
| Queue entry | A consumer’s place in a service queue | Future relationship to Business and optionally Service offering. | Not specified enough to model beyond a future capability. |

```mermaid
erDiagram
  PERSON ||--o{ MEMBERSHIP : participates
  BUSINESS ||--o{ MEMBERSHIP : has_team
  BUSINESS ||--o{ SERVICE_OFFERING : lists
  BUSINESS ||--o{ PHOTO : presents
  BUSINESS ||--o| BUSINESS_WEBSITE : publishes
  BUSINESS ||--o{ VISITOR : serves
  VISITOR ||--o{ CONVERSATION : starts
  CONVERSATION ||--|{ MESSAGE : contains
  VISITOR ||--o{ CALLBACK_REQUEST : requests
  BUSINESS ||--o{ CALLBACK_REQUEST : receives
  VISITOR ||--o{ CALL : initiates
  BUSINESS ||--o{ CALL : receives
  BUSINESS ||--o{ EVENT : records
  BUSINESS ||--o{ QUEUE_ENTRY : may_offer
```

The diagram describes business relationships, not database constraints. Exact optionality for live calls, events, and future queue ownership remains subject to the relevant product decisions.

## 6. Lifecycle models

### 6.1 Business presence and website

The product needs to distinguish the business’s account standing, a website build, and the currently live website version. A build failure must not make the prior published version disappear.

```mermaid
stateDiagram-v2
  [*] --> Draft
  Draft --> BuildPending: owner requests publish
  BuildPending --> Published: new version activated
  BuildPending --> Draft: first publish fails
  Published --> BuildPending: owner republishes or edits require rebuild
  BuildPending --> Published: republish fails; prior version remains live
  Published --> Draft: owner unpublishes
  Draft --> Suspended: operator action
  Published --> Suspended: operator action
  Suspended --> Draft: operator restores
```

**Open:** The PRD/schema do not clearly state whether suspension is a Business state, a website state, or both; “build failed” must be represented without conflating desired publication with active version.

### 6.2 Membership and invite

- Invite: `pending → accepted | revoked | expired`.
- Membership: `active → removed`; a staff member may leave voluntarily.
- Only an owner may invite or remove a member. A removed member immediately loses business access.
- An owner cannot leave as the last owner under current stated behavior; ownership transfer is out of MVP.

### 6.3 Conversation

- Conversation: `open ↔ closed` according to team handling; new visitor activity may reopen or update the thread per product behavior.
- Message order/history is retained so the visitor can resume and the team can understand context.
- `unanswered`, `unread`, and “team member is typing/handling” are not interchangeable lifecycle states.
- Soft claim is an ephemeral presence hint, not an exclusive assignment or lock.
- After the unanswered interval, optional lead capture becomes available; the visitor can decline and continue.

**Open:** The exact reopen/resolution semantics and whether “handled by” changes on later replies need a single user-facing definition.

### 6.4 Callback request

- Callback request: `new → handled | expired`.
- A new callback remains actionable until a team member handles it or an explicitly defined expiry rule applies.
- `Call back`, `WhatsApp`, and `Mark done` are different actions; opening a dialer does not itself prove the callback was completed.

**Open:** Expiry timing, whether expiration is automatic, and whether “handled” means contacted or merely marked done are not defined in the PRD.

### 6.5 Voice call and queue

- Calls have requested, ringing, answered, and ended phases plus outcomes; the first accepted member wins.
- Calls stay off by default until the real-device gate passes.
- Queue lifecycle is deferred until target verticals and service rules are selected.

## 7. Business rules and invariants

| ID | Rule | Evidence |
|:---|:---|:---|
| DM-01 | A Business has one canonical profile shared by its tenant website and future discovery profile. | Specified — PRD §§1.6, 5.6 |
| DM-02 | Direct-entry website value does not depend on consumer discovery or a consumer account. | Specified — PRD §§1.7, 1.8 |
| DM-03 | Owner onboarding must support reaching a published site in under five minutes without assistance. | Specified — PRD §5.1 |
| DM-04 | Core reachability works without AI; AI is a drafting aid, not the product’s defining capability. | Specified — PRD §§1.4, 1.8 |
| DM-05 | Generated content must be grounded in owner-provided facts; the owner reviews generated fields before publishing. | Specified — PRD §5.1 |
| DM-06 | A consumer can read and initiate contact without installing an app or creating an account. | Specified — PRD §1.8 |
| DM-07 | Business open status and team reachability are separate signals. | Specified — PRD §§2.3, 5.1, 5.6, 5.10 |
| DM-08 | Any active owner/staff member can handle chats and callbacks; only owners manage profile, site, team, and settings. | Specified — PRD §5.10 |
| DM-09 | Team reachability is true when at least one active member is on duty. | Specified — PRD §5.10 |
| DM-10 | Callback remains an available fallback even when staff are offline or live calling is disabled. | Specified — PRD §5.9 |
| DM-11 | Discovery and the tenant website use the same business and interaction domain; they do not create duplicate business records. | Specified — PRD §§1.6, 5.4, 5.6 |
| DM-12 | A failed website build must not take down the currently live version. | Specified — PRD §5.2 |
| DM-13 | Business-owned data and interactions are isolated by business; a reference to a related record must not cross business boundaries. | Specified — PRD §§4.4, 6.3; referential enforcement detail is an implementation requirement. |
| DM-14 | Staff identity shown to consumers defaults to the business identity unless the open decision is resolved otherwise. | Specified default — PRD §8 #7 |
| DM-15 | Open-hours exceptions, contact-channel defaults, and category taxonomy must not be guessed where the PRD leaves behavior unresolved. | Open — PRD §§5.1, 8 #3 |

## 8. Business workflows

### Owner establishes business presence

1. Authenticate as owner.
2. Create or select a Business.
3. Provide the profile facts necessary for a credible public presence.
4. Add or skip optional services/photos as appropriate.
5. Draft or write website content; review any AI-generated fields.
6. Preview the website and resolve publish blockers.
7. Publish and receive an understandable result/link.
8. Continue to update the profile, hours, services, content, and contact choices.

The exact minimal required fields and save/resume behavior are product decisions to validate against the five-minute requirement.

### Consumer reaches a business

1. Arrive through search, maps, or a shared URL.
2. Check identity, open status, service/location details, and available contact paths.
3. Read quick answers or initiate chat/callback; no consumer account is requested.
4. Receive an honest auto-reply/status or an explicit fallback if the team cannot respond.
5. Continue the interaction in browser or receive a team follow-up if optional lead details were provided.

### Team handles an inquiry

1. An alert or app opening brings the member to the operational queue.
2. The member recognizes the interaction type, age, unanswered state, source, and any other member’s handling presence.
3. The member replies or contacts the visitor.
4. The action updates the interaction and dismisses/escalates alerts according to the defined rules.
5. The member can return to the queue without losing context.

## 9. Boundaries

- **Business presence:** business identity, profile, services, photos, public site, hours, and contact options.
- **Interaction handling:** visitors, conversations, messages, callbacks, calls, and team response.
- **Team:** memberships, invitations, role permissions, on-duty state, and notification reachability.
- **Platform operations:** abuse, reliability, flags, and aggregate measures.
- **Future consumer discovery/queue:** future surfaces and service orchestration that reuse the core Business and Interaction concepts.

These boundaries describe product responsibilities; they do not prescribe service deployment or database table boundaries.

## 10. Open questions, prioritized

1. **High:** Which fields are truly mandatory before an owner can publish, consistent with the five-minute goal?
2. **High:** What exact weekly-hours and dated-exception rules apply to holidays, temporary closures, split shifts, and overnight hours?
3. **High:** What does “handled” mean for a callback, and when may a callback expire?
4. **Medium:** Which pilot city/vertical and category list define default categories, quick answers, and examples? (PRD §8 #3.)
5. **Medium:** How should the owner distinguish website “open now” from staff “ready to respond” without implying one guarantees the other?
6. **Medium:** Should consumer-facing messages ever show a staff member’s name? (PRD §8 #7.)
7. **Future:** What is the Discovery form factor and first cohort? (PRD §8 #9.)
8. **Future:** Which verticals and service rules should drive virtual queues? (PRD §8 #10.)
9. **Future:** What is the product-level meaning of suspension and how does it affect public presence, stored content, and active interactions?

## 11. Source traceability

Primary source: `PRD.md` v0.6, especially §§1–8 and Appendix A. The schema comparison is a separate internal artifact; it was not used to define the business concepts above.

# Lokalaku Product Direction

**Status:** Accepted visual direction for the MVP prototype (supersedes the earlier provisional no-logo / no-placeholder baseline). Still not an approved brand guide for Lokalaku itself.
**Source:** Lokalaku PRD v0.6 and `public/docs/product/product-design.md`, plus visual feedback on the first prototype.
**Scope:** Android-first owner and staff app, plus the direct-entry tenant public profile and contact widget.

## Design read

A dependable way for a small business to be reachable and serve customers. The tenant's own identity (name, logo, cover, facts, menu, hours, contact actions) is the focal point. Lokalaku stays quiet: a small text wordmark in the prototype chrome and a one-line footer credit.

The product should feel **calm, soft and modern**, with restrained botanical color used to encode meaning. It must never look loud, candy-colored, or like a monochrome admin tool.

**Dials:** ENERGY 2 / RHYTHM 2 / MOTION 1.

## Sample tenant (demo dataset)

One fictional tenant is used on every surface so the owner app, setup, and public profile agree. All of it is demo content and is labeled as such in the UI ("Data demo", "Contoh").

- **Name:** Kedai Rimbun, a small Bandung café and bakery.
- **Hours:** Senin–Jumat 08.00–21.00; Sabtu–Minggu 07.00–22.00.
- **Address:** Jl. Cemara Demo No. 12, Coblong, Bandung 40132.
- **Phone:** `+62 000 0000 0000` (non-routable dummy; never a link, never dialed).
- **Menu (sample prices):** kopi susu gula aren, teh melati dingin, croissant mentega, roti sobek cokelat, bolu pandan.
- **Featured item:** "Paket sarapan Rimbun", always marked "Contoh".
- **Inbox people:** fictional first names only (Dina, Raka, Salsa, Bima, Maya).
- No square-bracket placeholders anywhere in the visible UI. No fake ratings, reviews, awards, popularity counts, or other factual claims.

## Color tokens (semantic)

Warm pale canvas, dark readable ink, the forest/teal family, and a few restrained botanical accents. Tints carry surfaces; the stronger tone is for icons and small marks. Body text on every tint stays Ink.

| Role | Token | Value | Use |
|---|---|---|---|
| Text | Ink | `#202C2A` | Primary text; secondary text is Ink mixed toward Canvas |
| Canvas | Canvas | `#F6F4EE` | Page and app background (warm pale neutral) |
| Surface | Surface | `#FFFFFF` | Forms, sheets, the info panel, rows that need action |
| Brand / action | Forest `#146B5B`, Mist `#DDECE7` | | Primary actions, selected state, tenant logo |
| Business identity / open | Sage tint `#DDE9DA`, sage `#6C9A78`, sage ink `#2F5A3F` | | Open status, positive state, setup progress, illustration foliage |
| Callback / promo | Coral tint `#F9E0D5`, coral `#B84B2F` | | Callback work type, featured promo, bakery items |
| Chat / team | Sky tint `#E1ECF3`, sky `#386A89` | | Chat work type, team on-duty, drink items, prototype notice |
| Attention | Butter `#F6E6B0`, Marigold `#E5A92E` | | Pending, unanswered, "demo" tags. Always paired with dark text and an icon |
| Error | Error `#B42318` | | Destructive and failed states, always with explanatory text |

Rules:

- Color encodes hierarchy, identity, work type, status, or selection. It is never random decoration.
- Every status is also named in text and carries an icon or shape. Never color alone.
- No gradients, glass, neon, or candy colors. The only gradients allowed are inside the bundled Android handset shell chrome, which is device presentation, not product UI.
- Avoid card-on-card nesting and identical cards around every section. Use spacing, dividers, and one tinted band per surface for emphasis.

## Typography and layout

- One native/system sans-serif family. Sentence case, short labels, left-aligned content.
- Scale: 14 / 16 / 18 / 22 / fluid 28–40 for the tenant name. Weights 400 / 600 / 700. Headings 32px+ use `-0.02em` tracking; body uses default tracking.
- Body text is at least 16px with 1.5 line height; secondary metadata may use 14px. Line length for prose stays near 62–65ch.
- 4/8 spacing rhythm. Larger gaps only between major tasks or sections.
- Target at least 48dp for app actions and 44px for web actions. Content survives text scaling and browser zoom.
- Moderate density in the owner app. Do not turn the inbox into an analytics dashboard.

## Original assets

All artwork is original inline SVG, self-contained, with no remote images or fonts. It is sample artwork, not photography, and is designed to be swapped for real tenant assets later.

- **Tenant logo mark:** circular forest badge with a cream cup whose steam is a sage leaf. Used as the profile avatar, the owner app identity mark, and the chat panel mark.
- **Cover illustration:** a small leafy storefront at calm daylight: striped forest-and-cream awning, sign, windows with bread and a cup, potted plants, a little outdoor table, a chalkboard sign, and soft sage hills. It is decorative (`aria-hidden`) and sliced to fit any banner ratio.
- **Small illustrations:** a cup-and-leaf mark for empty and success states, and a croissant-and-cup picture for the featured item.
- **Icon family:** one custom outline set on a 24px grid, 2px round strokes (chat, callback, clock, pin, cup, bread, leaf, store, tag, and system icons). Never emoji. Never mix filled and outline at the same level.

## Tenant public profile

The hero composition is the signature of the profile.

1. Cover illustration, with a small "Contoh sorotan" promo pill.
2. Overlapping circular logo avatar.
3. Tenant name, category, locality, and a "Data demo" tag.
4. Two separate status pills: business open or closed, and team on duty or not.
5. Short description, then a quick facts line (locality, hours, demo phone) so contact stays discoverable on phones.
6. Clear **Mulai chat** (solid) and **Minta telepon balik** (outline) actions. Chat opens only after an explicit click and never automatically.
7. Sticky profile navigation: Menu, Jawaban cepat, Info bisnis. It scrolls to sections and highlights the current one.
8. Featured item, Menu list, Quick answers, and a Business info panel (hours, location, contact).

Responsive behavior: on phones everything stacks in one column with a full-bleed banner and full-width actions; at 768px actions sit beside the identity block; at 960px the content becomes a main column plus a sticky info column (the Info bisnis nav item is hidden because the panel is always visible). Content width is capped near 1120px so it never collapses into a narrow centered strip.

## Owner and staff app

- Android handset presentation, Inbox first, bottom navigation limited to Kotak masuk, Kesiapan (owner only), and Tim.
- Chats and callbacks live in one prioritized queue. Chat is sky; callback is coral. Rows needing action sit on white surface, handled rows recede onto canvas.
- Business open/closed (sage pill) is always separate from the team on-duty switch.
- A callback is complete only after an intentional mark-handled confirmation. Opening a dialer never completes it.
- Staff do not see Kesiapan, setup, publish, or invite controls; the invite button stays disabled with a reason.
- Provide visible loading, empty, error, and offline states, and preserve user input through validation and failure.

## Interaction and honesty

- The primary job is making the next useful action obvious.
- Use motion only for confirmation or state change. Keep it short and honor reduced motion.
- Every chat, callback, phone, invite, and publish action is a labeled simulation. Nothing is sent, called, published, or fetched. A persistent prototype notice states this.
- Simulated messages and callback requests appear in the owner inbox of the same prototype session only.

## Scope

- Bahasa Indonesia is the default UI language.
- Future Discovery and Virtual Queue stay out of MVP navigation.
- Voice calls (M003) and Google Business Profile integration (M004) are gated and must not appear as available features.
- Lokalaku appears only as a quiet text wordmark in the prototype chrome and a footer credit. The tenant logo above is the tenant's, not Lokalaku's.

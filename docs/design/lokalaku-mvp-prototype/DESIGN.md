# Lokalaku tenant profile prototype

**Status:** Prototype exploration; not an approved brand guide or a statement
of shipped MVP functionality.  
**Scope:** A simplified, phone-first public tenant profile connected to the
existing owner/staff prototype flows.  
**Demo profiles:** Ruang Warga Cempaka and Studio Sela. Both are fictional.

## Direction

The public profile combines the immediacy of a messenger, the identity of a
social profile, and the clarity of a small landing page. It should work for
many kinds of local organizations, including street merchants and public
services, without assuming conventional business details.

Keep the experience warm, soft, and compact: muted natural colors, gentle
contrast, restrained typography, and small editorial details. Avoid dense
navigation, stacked cards, stark contrast, loud color clashes, and directory
styling.

## Design system

A single `:root` token system in `src/styles-base.css` drives the public
profile, chat panel, dialogs, media viewer, owner/staff app, and inline SVG
marks in `src/art.js`:

- **Surfaces:** Warm linen and ivory steps (`--surface-canvas: #F7F4ED`,
  `--surface-wash: #EFECE3`, `--surface-card: #FFFDF9`,
  `--surface-raised: #FFFFFF`).
- **Ink:** Soft warm charcoal (`--ink: #262925`, `--ink-soft: #555B53`,
  `--ink-faint: #656B62`) preserving WCAG AA contrast across warm surfaces.
- **Accents:** Muted sage (`--accent-sage: #4D6352`, `--accent-sage-deep: #3A4D3E`,
  `--accent-sage-wash: #E7EFE8`) as the single primary UI accent for actions,
  status pills, and outgoing bubbles; warm clay (`--accent-clay: #9C664C`,
  `--accent-clay-deep: #7A4B35`) reserved for illustrations and media viewer
  highlights.
- **Spacing & Radii:** 8px spacing rhythm (`--s1: 4px` to `--s7: 48px`), 4-step
  radius scale (`--r-xs: 6px`, `--r-sm: 10px`, `--r-md: 16px`, `--r-lg: 20px`,
  plus `--r-pill: 999px`), and soft layered shadows (`--shadow-sm`,
  `--shadow-md`, `--shadow-lg`).
- **Typography:** Strict 5-step scale (`--text-xs: .75rem` minimum for metadata
  and labels, `--text-sm: .875rem`, `--text-md: 1rem`, `--text-lg`, `--text-xl`)
  pairing editorial serif headings (`--display`) with clean sans-serif UI,
  dates, and messenger text (`--sans`).

## Profile structure

- **Desktop split landing:** Wide two-column layout with a sticky full-height
  chat panel on the left (unaffected by page scrolling, with its own internal
  conversation scroll) and the tenant landing page on the right.
- **Parallax auto-collapsing hero:** A large banner photo with a bottom dark
  gradient scrim. The circular tenant logo sits at the bottom-left inside the
  hero overlay alongside the tenant type, contact status, name, short
  description, and optional address. Scrolling smoothly collapses the hero into
  a compact sticky header bar with subtle parallax.
- **3:2 split below the hero:** Photo and video galleries appear in a 2-column
  grid on the left (`3fr`), paired with compact, low-key text updates on the
  right (`2fr`, without a section title). Both show only the latest items and
  include a **Lihat semua** button that opens a dedicated view inside the right
  column with a **Kembali** control while keeping the left chat panel visible.
- **Map, hours, and contacts:** Below the 3:2 split sit a schematic neighborhood
  map with a simulated **Petunjuk arah** button, service hours, optional
  contact rows (phone, WhatsApp, email when present—full set on Studio Sela,
  partial on Ruang Warga Cempaka), and social media / external links.
- **Phone layout (`<= 980px`):** Stacks Hero → compact inline Chat (open by
  default, content-sized without taking over the screen) → Galleries → Text
  updates → Map, hours, and contacts.
- **Messaging & auto-greeting:** The chat waits ~2 seconds after visiting the
  public profile before revealing the store-keeper's greeting (showing a soft
  typing indicator during the pause), followed by unobtrusive suggested prompts
  and a compact composer with simulated voice-note recording and voice call.
- **Non-routable simulation:** Contact details, links, map directions, chat,
  callbacks, and publishing are simulated only. Do not add real `tel:`,
  `mailto:`, or `wa.me` navigation, and do not invent ratings, testimonials,
  or popularity counters.

## Reference review

A brief review of Google Business Profile and social-profile conventions
informed three structural choices while keeping a distinct, warm editorial
aesthetic:

- **Identity vs. stream:** Separate stable tenant identity (name, mark, short
  bio, optional location/links) from time-bound posts, without importing
  directory chrome such as hours tables, ratings, or category badges.
- **Immediate messaging:** Keep the greeting and composer visible right away
  with unobtrusive starter prompts, rather than burying contact behind a form
  or forcing visitors to save a phone number.
- **Grounded copy:** Avoid unverified claims, menus, prices, or formal street
  addresses when a tenant has not provided them.

## Prototype boundary and interaction

The chat, callback, publishing, and other actions are simulations only. No
network requests are made, no calls are placed, and no content is actually
published. Preserve keyboard operation, visible focus, accessible media
controls, reduced-motion handling, and responsive behavior.

`public/PRD.md` specifies up to 12 photos per site, photo processing, and
AI-assisted text (such as descriptions and photo alt text) with mandatory owner
review, and uses a business-first framing. It does not specify video uploads or
a text-post feed. Video posts, the chronological feed, support for non-business
tenants, and chat-open-by-default are prototype explorations—not confirmed MVP
requirements. Do not edit `public/PRD.md` from this prototype.

The public profile reads as a finished landing page: plain product copy, no
prototype, demo, or simulation wording. The simulation notes stay in the owner
app and in the prototype controls, and the topbar notice is hidden while the
public profile tab is active. Photo labels and footer credits stay, because
they give license attribution.

## Photo use and credits

Photos are real public photo assets embedded in the prototype; they are not
hotlinked. Both demo profiles are fictional, so each photo must remain clearly
labeled **Foto ilustratif** and must never be presented as depicting the
fictional tenant. The banner label sits on the image itself; the per-photo
credit and license links stay in the footer credit list. Do not remove them.

| Use | Commons file | Creator | License |
|---|---|---|---|
| Ruang Warga Cempaka banner | `Street outside Cihapit market, Bandung (2).jpg` | RasyaAbhirama13 | CC BY-SA 4.0 |
| Cempaka reading-room post | `Library reading room at Suubi Community Library, Kinoni, Lwengo district.jpg` | Catherine Amia | CC BY-SA 4.0 |
| Cempaka books post | `Books on the shelf at Suubi Community Library, Kinoni, Lwengo.jpg` | Catherine Amia | CC BY-SA 4.0 |
| Studio Sela banner | `Messums Studios at Chilmark.png` | MessHF | CC BY-SA 4.0 |
| Studio Sela pottery-wheel post | `Pottery wheel (Unsplash).jpg` | Quino Al | CC0 1.0 |
| Studio Sela shelf post | `PW-LB Verschiedenes im Regal.jpg` | Enyavar | CC BY-SA 4.0 |

The page and creator-credit links are encoded with the asset metadata in
`src/photos.js`. Asset copies used for preparation are kept in `assets/`.

## Implementation notes

The prototype is self-contained and builds to `dist/index.html`; `build.js`
concatenates the source styles and scripts. Inline SVG is reserved for marks,
empty states, and the motion-study poster—not as a replacement for the real
banner or post photos. Keep owner/staff inbox, chat, callback, readiness,
setup, team, and role flows intact when changing the public profile.

The topbar has a **Layar penuh** button. It hides the prototype chrome, the
public profile's own header bar, and the phone frame so the current view fills
the window. It does not request browser
full screen; it only removes the preview frame. Escape, or the floating exit
button, returns to the framed view. This changes presentation only; it is not
a published site and makes no request.

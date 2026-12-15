# Browser Review — Tenant Landing Page vs Prototype (2026-12-15)

Task: `TASK-WEB-017` slice S6.

Method: I opened the built page (`pnpm build` + `astro preview` on
127.0.0.1:4322) and each prototype file in the local browser at 390, 768 and
1440 px. I read the sections, closed/opened the chat drawer and the gallery
lightbox, sent a chat message, and read the network list. The prototype
pages load fonts and photos from remote sites, so their hero and photo areas
stay blank here. I compared the built page with the prototype text and
structure instead. The built page loads only local files.

Screenshots from this review were temporary evidence. They are not kept in
the repo. Delete them if a copy sits in `apps/tenant-site/`.

## What matches the prototype

- Header: business name, green “Open now” pill, Details / Location /
  Gallery / Updates links, Share and Chat buttons.
- Hero: “Local Business” pill, store photo, short address, big business
  name, round logo over the bottom edge.
- Status row: “Verified Local Tenant” and “Open today 07:00 – 20:00 WIB”,
  plus the description and the Get directions / Voice call buttons.
- About & Contacts card: Address, Phone & WhatsApp, Email, Service Hours
  (Mon–Thu, Fri–Sat, Sunday, Public Holidays), and Connect buttons
  (Instagram, Threads, Website).
- Map card with the “We’re here!” pin and the Open in Maps button.
- Gallery: “View all (4)”, tilted photo cards 01–03, lightbox on tap.
- Quick Updates: “Live feed”, three updates (25m, 3h, 1d), comment counts,
  DM and Share actions, and the expandable comment thread.
- Floating chat card: “Mari kak, cari apa?” with “Online • Tap to chat”.

## Layout at each size

- **390 px:** every section stacks in one column. No sideways scroll
  (`scrollWidth` 375 ≤ inner width 390).
- **768 px:** the header shows the section links. Details sits above the
  map. Gallery sits above Quick Updates. No sideways scroll (753 ≤ 768).
- **1440 px:** details and map sit side by side in one card. Gallery and
  Quick Updates sit side by side. No sideways scroll (1425 ≤ 1440).

## Interaction checks (390 px)

- Chat: tap the floating card → the drawer opens, focus moves to the
  message box. Type a message and press Enter → the message appears and the
  box clears. Press Escape → the drawer closes and focus returns to the
  floating chat button.
- Gallery: tap a photo → the lightbox opens with its caption and Close
  button. Press Escape → focus returns to the photo button.
- Comments: tap the comment count → the thread and the Post box open.
- Network: every request went to 127.0.0.1 (page, CSS, fonts, photos).
  No request left the machine.

## Gaps and follow-ups

1. **Hero toggle missing.** The prototype hero has a “Promo photo / Map
   fallback” switch. The built page always shows the promo photo. Decide:
   keep one static hero image, or add the switch later. Low priority.
2. **Details filter missing.** The prototype details card has an “All
   details / No phone / email” filter. The built page shows all rows. Add
   the filter only if a tenant has no phone or email. Low priority.
3. **Prototype assets are remote.** Each prototype file loads Tailwind,
   fonts and 12 photos from remote sites. They do not show offline and
   would fail the zero-remote-assets rule from slice S3. If we keep the
   prototype files for reference, replace their remote links with local
   files or mark them “reference only — do not ship”.
4. **Page title mismatch (demo data).** The browser tab shows “Warung Budi
   — Masakan Rumahan Betawi di Depok” while the page body is “The Cave
   Coffee and Bakery”. The title comes from `src/data/business.ts` sample
   data, not from the page content. Fix when data binding lands
   (`TASK-WEB-019`).
5. **Footer link is Indonesian-only.** The footer report link reads
   “Laporkan halaman ini” while the rest of the page is English. Decide
   the page language when data binding lands (`TASK-WEB-019`). Low.
6. **Watch at 768 px.** At 768 px the details card stacks above the map
   and the header links appear. This matches the tablet prototype, but
   re-check at 820 px (common tablet width) in a later pass. Low.

## Verdict

The built page matches the prototype structure and content at all three
sizes, with no sideways scroll and no remote requests. The two missing
controls (hero toggle, details filter) are prototype extras, not broken
flows. Record them as optional follow-ups; do not block `TASK-WEB-017`
closure on them.

# tenant-site — Lokalaku tenant website template

Astro static site for one business, with a vanilla-JS chat and callback
widget island. Output is static HTML plus one small bundle.

- SEO metadata and JSON-LD `LocalBusiness`.
- Open/closed status computed in the browser.
- WhatsApp, `tel:` links, and a callback form.
- Widget budget: under 30 KB gzipped (`budgets.json`, checked by tests).

## Run

```bash
pnpm install
pnpm dev        # http://localhost:4321
pnpm test       # behaviour tests + widget size budget
pnpm lint       # astro check
pnpm build
```

## Configuration

`src/data/business.ts` holds the sample business and the widget settings.
The tracked values are **examples**. Point them at your own backend before
a real build:

- `widget.api_base` — functions base URL.
- `widget.ws_url` — realtime WebSocket URL.
- `widget.anon_key` — an anonymous, rate-limited key.
- `widget.site_key`, `widget.business_id` — the tenant identifiers.

A published site fetches endpoints and feature flags from the public config
endpoint, so these values serve as the starting point, not the source of
truth.

## Related docs

- `../../docs/development-setup.md`
- `../../docs/architecture/overview.md`

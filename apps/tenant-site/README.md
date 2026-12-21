<div align="center">

# 🌐 tenant-site

**Lokalaku static tenant website template + chat & callback widget island.**

[![Astro](https://img.shields.io/badge/Astro-4.16-BC52EE?style=flat-square&logo=astro&logoColor=white)](https://astro.build)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.6-3178C6?style=flat-square&logo=typescript&logoColor=white)](https://www.typescriptlang.org)
[![Vitest](https://img.shields.io/badge/Vitest-2.1-6E9F18?style=flat-square&logo=vitest&logoColor=white)](https://vitest.dev)
[![Widget Budget](https://img.shields.io/badge/Widget_Budget-%E2%89%A4_30_KB_gzipped-2EA44F?style=flat-square)](budgets.json)

</div>

---

An Astro static site for a single local business paired with a lightweight vanilla-JS chat and callback widget island. The build outputs pure static HTML plus a single compact script bundle.

## ✨ Features

- **SEO-ready** — Open Graph metadata and JSON-LD `LocalBusiness` structured data.
- **Live open/closed status** — computed client-side in the consumer's browser.
- **Direct contact channels** — WhatsApp links, `tel:` links, and an inline callback form.
- **Strict performance budget** — widget bundle stays under **30 KB gzipped** (enforced via [`budgets.json`](budgets.json) in tests).

---

## 🚀 Run & Verify

```bash
pnpm install
pnpm dev            # Start dev server at http://localhost:4321
pnpm test           # Run behaviour tests + widget size budget check
pnpm lint           # Run Astro type & template check (astro check)
pnpm build          # Build widget bundle + production static site
```

| Script | Command | Purpose |
|:---|:---|:---|
| `dev` | `astro dev` | Local development server (`:4321`) |
| `test` | `vitest run` | Behaviour tests and widget gzip size budget |
| `lint` | `astro check` | TypeScript and Astro diagnostics |
| `build` | `node scripts/build-widget.mjs && astro build` | Bundles widget via esbuild, then builds static HTML |
| `build:widget` | `node scripts/build-widget.mjs` | Builds only the widget island bundle |
| `preview` | `astro preview` | Previews the production build locally |

---

## ⚙️ Configuration

[`src/data/business.ts`](src/data/business.ts) holds the sample business profile and widget settings.

> [!IMPORTANT]
> The tracked values in `src/data/business.ts` are **examples**. Point them at your own backend before a real build.

| Key | Description |
|:---|:---|
| `widget.api_base` | Functions base URL |
| `widget.ws_url` | Realtime WebSocket URL |
| `widget.site_key` | Public tenant key used by the owned Rust API |
| `widget.site_key` | Tenant site identifier |
| `widget.business_id` | Tenant business identifier |

A published site fetches its live endpoints and feature flags from the public config endpoint, so these values serve as the starting point rather than the source of truth.

---

## 🎨 Local styles, fonts, and icons

No page loads assets from a remote CDN.

- **Tailwind** is compiled at build time. Tokens live in [`tailwind.config.mjs`](tailwind.config.mjs).
- **Fonts** are self-hosted WOFF2 files in [`public/fonts/`](public/fonts/). Add `@font-face` rules in [`src/styles/global.css`](src/styles/global.css).
- **Icons** are inline SVGs. [`src/lib/icons.ts`](src/lib/icons.ts) holds the path data, and [`src/components/Icon.astro`](src/components/Icon.astro) renders `<Icon name="…" />`. To add an icon, download its 24px SVG from Material Symbols and add it to `icons.ts`.

See [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md) for font and icon licenses.

---

## 📁 Structure

```text
tenant-site/
├── src/               # Astro pages, components, layouts, styles, icon data, and widget source
├── public/fonts/      # Self-hosted WOFF2 font files
├── scripts/           # Widget bundler (esbuild)
├── tests/             # Vitest behaviour & budget tests
├── budgets.json       # Widget gzipped size budget configuration
├── lighthouserc.json  # Lighthouse CI assertions
├── tailwind.config.mjs # Design tokens and Tailwind content paths
├── postcss.config.mjs # PostCSS plugins for the local Tailwind build
└── astro.config.mjs   # Astro configuration
```

---

## 📚 Related Docs

- [`docs/development-setup.md`](../../docs/development-setup.md) — development modes and environment variables
- [`docs/architecture/overview.md`](../../docs/architecture/overview.md) — public/private boundary and contracts
- [`docs/adr/ADR-002-widget-island.md`](../../docs/adr/ADR-002-widget-island.md) — why the widget is a vanilla-JS island

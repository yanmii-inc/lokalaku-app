# Lokalaku tenant profile prototype

This folder contains the self-contained browser prototype, its editable source,
photo assets, and the build output. It is a design exploration, not the
production tenant website.

## Preview and rebuild

Run the mockup through a local HTTP server. From this folder:

```sh
node build.js
cd dist
python3 -m http.server 8765
```

Open `http://localhost:8765/index.html`.

To check the server from another terminal:

```sh
curl http://localhost:8765/index.html
```

The response should be HTML, not a 404. Stop the server with `Ctrl+C`.

To rebuild and syntax-check after editing source:

```sh
cd ..
node build.js
node --check dist/bundle.js
```

`dist/phone-check.html` is a local 390px/360px responsive-check harness.

## Contents

- `src/` — HTML fragments, CSS, JavaScript, tenant demo data, and embedded
  licensed photo data.
- `assets/` — original downloaded photo files used to prepare the embedded
  WebP assets.
- `dist/` — ready-to-open built prototype.
- `original-index.html` and `original-DESIGN.md` — snapshots of the prototype
  and design notes from before this exploration.
- `DESIGN.md` — current visual direction, interaction constraints, and asset
  attribution.

All profile content, contacts, chat, callback, publishing, and post activity
are simulated. No requests are sent, calls are made, or pages are published.

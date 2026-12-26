# Development setup

This repository is standalone. You do not need the private repository to
build or test it.

## Requirements

| Tool | Version | For |
|:---|:---|:---|
| Node.js | 22 | tenant-site |
| pnpm | 10 | tenant-site |
| Flutter | stable, Dart 3.9+ | owner-app |
| Android SDK | API 21+ | owner-app device build |

## Install and check

```bash
# Tenant site
cd apps/tenant-site
pnpm install --frozen-lockfile
pnpm test          # vitest behaviour tests + widget size budget
pnpm lint          # astro check
pnpm build         # widget bundle + static site

# Owner app
cd apps/owner-app
flutter pub get
flutter analyze --fatal-infos
flutter test
```

## Android build

```bash
cd apps/owner-app
flutter build apk --debug   # build/app/outputs/flutter-apk/app-debug.apk
flutter run -d <device>     # install on an emulator or phone
```

The host in `apps/owner-app/android` is the standard Flutter scaffold:
`MainActivity` in `src/main/kotlin/id/lokalaku/app`, launch themes in
`src/main/res/values{,-night}`, and launcher icons generated from
`apps/tenant-site/public/images/logo.jpg`. The Gradle wrapper runs Gradle
8.14.5, AGP 8.11.1 and Kotlin 2.3.21 — at or above the minimums Flutter
3.47.9 accepts, which warns that Gradle 9.1+ and AGP 9.0.1+ will be needed
soon.

## Development modes

### 1. Local fixtures

No network access.

- `apps/tenant-site/src/data/business.ts` provides the sample business,
  including widget settings. Replace the example values with your own.
- The Flutter app falls back to its fixture config when the config endpoint
  is not reachable.

### 2. Local mock API

Point the widget or app at a local server:

```bash
# apps/tenant-site
WIDGET_API_BASE=http://127.0.0.1:8787/functions/v1 pnpm dev
```

The mock must answer the documented routes: config, history, message send,
lead, callback, and event. Keep mock data fictional.

### 3. Hosted sandbox

Use a Lokalaku sandbox project. Put values in a local `.env` file that is
git-ignored:

```bash
cp .env.example .env
```

Fill:

- `LOKALAKU_API_BASE` — sandbox functions base URL.
- `LOKALAKU_REALTIME_URL` — sandbox WebSocket URL.
- `LOKALAKU_SITE_KEY` — a demo tenant key.
- `LOKALAKU_ANON_KEY` — sandbox anonymous key.

Sandbox keys are rate-limited and revocable. Do not commit them.

### 4. Backend development

Working on the hosted service needs the private `lokalaku-services`
repository. The private backend pins a public contract version. See the
private repository `README.md`.

## Firebase (push notifications)

The tracked Firebase files in `apps/owner-app` hold placeholder values. Push
notifications need your own Firebase project:

```bash
cd apps/owner-app
dart pub global activate flutterfire_cli
flutterfire configure
```

The app builds and all tests pass with the placeholders.

## Environment files

`.env.example` lists every variable with a placeholder value. Never put a
real key, service-role key, token, database password, or private endpoint in
a tracked file.

## Commit convention

Types: `feat` `fix` `docs` `refactor` `test` `chore` `perf` `ci` `revert`
`style`. A scope is always required: `web`, `mob`, `docs`, or `workspace`.
Format: `<type>(<scope>): <subject>`, maximum 72 characters.

`feat`, `fix`, and `perf` commits need a traceability footer, for example
`Closes: #12` or `See: ADR-002`.

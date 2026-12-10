<div align="center">

# 📱 owner-app

**Lokalaku owner and staff mobile app (Android-first).**

[![Flutter](https://img.shields.io/badge/Flutter-Android_First-02569B?style=flat-square&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-%5E3.9-0175C2?style=flat-square&logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-Riverpod-2D8CFF?style=flat-square)](pubspec.yaml)

</div>

---

Flutter app for business owners and staff to manage their Lokalaku storefront and respond to customers in real time.

## ✨ Capabilities

- **Passwordless auth** — sign in with email magic link.
- **Site builder** — build and publish the business storefront.
- **Shared team inbox** — handle live chats, callback requests, team invites, and on-duty toggles.
- **Notification health** — built-in notification health check tailored for Android OEMs.

---

## 🚀 Run & Verify

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter run
```

> [!NOTE]
> Runtime configuration (API base, realtime URL, TURN URL, feature flags) is fetched from the public config endpoint at runtime. No endpoint or key is compiled into the app.

---

## 🔥 Firebase Setup

`lib/firebase_options.dart`, [`firebase.json`](firebase.json), and `android/app/google-services.json` contain **placeholder** project values.

> [!TIP]
> The debug build and the `flutter test` suite run cleanly **without** a Firebase project. You only need to configure Firebase when testing push notifications.

To connect your own Firebase project:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

---

## 📁 Structure

```text
owner-app/
├── lib/               # App source, localization, and feature modules
├── test/              # Unit and widget tests
├── android/           # Android platform configuration
├── l10n.yaml          # Localization configuration
├── pubspec.yaml       # Dependencies and Flutter config
└── firebase.json      # Placeholder Firebase configuration
```

---

## 📚 Related Docs

- [`docs/development-setup.md`](../../docs/development-setup.md) — development modes and environment variables
- [`docs/architecture/overview.md`](../../docs/architecture/overview.md) — the public/private boundary
- [`docs/adr/ADR-003-auth-magic-link.md`](../../docs/adr/ADR-003-auth-magic-link.md) — magic-link authentication decision

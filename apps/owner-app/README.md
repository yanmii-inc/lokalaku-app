# owner-app — Lokalaku owner and staff app

Flutter app for business owners and staff. Android first.

- Sign in with email magic link.
- Build and publish the business site.
- Shared team inbox, callbacks, team invites, on-duty toggle.
- Notification health check for Android OEMs.

## Run

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
flutter run
```

Runtime configuration (API base, realtime URL, TURN URL, feature flags)
comes from the config endpoint. No endpoint or key is compiled into the
app.

## Firebase

`lib/firebase_options.dart`, `firebase.json`, and
`android/app/google-services.json` contain **placeholder** project values.
Push notifications do not work until you configure your own Firebase
project:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

The debug build and the test suite run without a Firebase project.

## Related docs

- `../../docs/development-setup.md` — modes, environment variables.
- `../../docs/architecture/overview.md` — the public/private boundary.

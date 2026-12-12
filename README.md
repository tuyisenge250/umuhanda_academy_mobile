# Umuhanda Academy (mobile)

Android app for Umuhanda Academy students, built with Flutter. It uses the
existing web API and is developed separately from the web repository.

Current state: lessons, exams (online and offline), progress, account, plans and MoMo
payment, in Kinyarwanda, English and French. See [PROGRESS.md](PROGRESS.md); to build
the release, see [docs/06-release.md](docs/06-release.md).

## Run

Needs Flutter 3.41 or later and the Android SDK.

```bash
flutter pub get

# Against a local web server on this computer, from a phone on USB
# (start the server first: `npm run dev` in the web repository)
adb reverse tcp:3000 tcp:3000
flutter run

# Against the live API
flutter run --dart-define-from-file=config/production.json

# Against a local web server, from the Android emulator without adb reverse
flutter run --dart-define-from-file=config/development.json
```

In VS Code, **Phone: local backend** runs the first two commands. `adb reverse` makes
the phone's `localhost:3000` reach this computer; run it again after reconnecting the cable.

Without a config file, debug builds use `http://localhost:3000/api`, and profile and
release builds use the live API, `https://www.umuhandawacu.com/api`. Plain HTTP works
only for a local server in debug builds. Never put secrets in `config/`.

A release build needs the upload key (`android/key.properties`) and stops without it:
see [docs/06-release.md](docs/06-release.md).

## Check

```bash
flutter analyze
flutter test
flutter build apk --debug
```

After changing `lib/core/database/app_database.dart`, regenerate its code with
`dart run build_runner build --delete-conflicting-outputs`. After changing a
`.arb` file, run `flutter gen-l10n`.

Buying from inside the app is on (MoMo code, confirmed by the payment SMS). For a sign-in-only build add `--dart-define=PURCHASES_ENABLED=false`.

## Documents

1. [Repository audit](docs/01-repository-audit.md)
2. [API compatibility](docs/02-api-compatibility.md)
3. [Architecture](docs/03-architecture.md)
4. [Roadmap and risks](docs/04-roadmap-and-risks.md)
5. [Backend proposals](docs/05-backend-proposals.md)
6. [Release](docs/06-release.md)

`docs/private/` is ignored by git and holds security findings about the backend.
Share it only with people who can fix them.

# Release

How to build the app for students, and what must be true before it goes live.

## What a release build does

- **Server**: `https://www.umuhandawacu.com/api`. Profile and release builds use it
  with no option at all (`AppConfig.productionApiBaseUrl`; `config/production.json`
  says the same). Plain HTTP is refused outside debug builds. A debug build goes to the
  web server on this computer, so `flutter run` never touches the live site by accident.
- **Payment**: MoMo code `912026`, recipient `Samuelson`, the same as the website's
  payment page (`PaymentCard.tsx`). Change both places together.
- **Buying in the app**: on. `--dart-define=PURCHASES_ENABLED=false` makes a sign-in-only build.
- **Version**: `version:` in `pubspec.yaml` (`1.0.0+1`: name `1.0.0`, build number `1`).
  Every upload to the store needs a higher build number. Keep
  `AppConfig.defaultAppVersion` equal to the version name.
- **Look**: the launcher icon and launch screen are the academy logo, made by
  `flutter test tool/make_launcher_icons.dart` (run it again if the logo changes).
  `docs/store/play-icon-512.png` is the picture the store listing asks for.

## One time: the upload key

```bash
keytool -genkey -v -keystore ~/umuhanda-upload-key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (git ignores it and `*.jks`; never commit either):

```
storeFile=/home/<you>/umuhanda-upload-key.jks
storePassword=<the password you chose>
keyAlias=upload
keyPassword=<the password you chose>
```

Keep a safe copy of the `.jks` file and both passwords. With Google Play App Signing
Google can reset a lost upload key; for an app handed out outside the store a lost key
means students cannot update the app.

## Build

```bash
flutter pub get
flutter analyze && flutter test
flutter build appbundle --release   # for Google Play: build/app/outputs/bundle/release/app-release.aab
flutter build apk --release         # to install directly: build/app/outputs/flutter-apk/app-release.apk
```

Without `android/key.properties` a release build stops with a message. For a throwaway
test build that will **not** be published: `ALLOW_DEBUG_SIGNED_RELEASE=1 flutter build apk --release`.
An app signed with the debug key is refused by the store and cannot be updated from
another computer.

## Check the file you built

```bash
APK=build/app/outputs/flutter-apk/app-release.apk
$ANDROID_HOME/cmdline-tools/latest/bin/apkanalyzer manifest print $APK | grep -E "package=|versionName|versionCode|uses-permission|usesCleartextTraffic|allowBackup"
$ANDROID_HOME/build-tools/<version>/apksigner verify --print-certs $APK
```

Expected: package `com.umuhandawacu.umuhanda_academy`, exactly these permissions:
`INTERNET`, `ACCESS_NETWORK_STATE` (offline detection) and the app's own
`...DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (added by AndroidX, not a user permission),
`usesCleartextTraffic="false"`, `allowBackup="false"`, and a certificate that is your
upload key (not "Android Debug").

No storage, photo, video or audio permission should appear. The `open_filex` plugin
adds four of them, and `android/app/src/main/AndroidManifest.xml` removes them on
purpose: the app opens only the PDFs it saved in its own folder, and Google Play asks
for a written reason for photo and video access. If one of them shows up after you
update packages, keep the `tools:node="remove"` lines.

## The sign-in link in the SMS

The SMS with a new password already ends with
`https://www.umuhandawacu.com/login?phone_number=…&password=…`. With the app installed, that
link opens the app and signs the student in. Without the app it opens the website, as before.
A student who is already signed in stays on their own account; to use another number's link,
sign out first.

Android opens the app without asking only after it has checked
`https://www.umuhandawacu.com/.well-known/assetlinks.json`
(`Umuhanda_academy/public/.well-known/assetlinks.json`) against the app's signature:

1. Deploy the website with that file **before** installing the app: Android checks when the
   app is installed.
2. The file lists one signing certificate per way the app is signed. It has the **debug key of
   the computer that built the test APK**, so test builds work. Before launch add the SHA-256
   of the upload key and of the Play App Signing key (Play Console, App integrity), and remove
   the debug one.
3. Check on a phone:

```bash
keytool -list -v -keystore ~/umuhanda-upload-key.jks -alias upload | grep SHA256
adb shell pm verify-app-links --re-verify com.umuhandawacu.umuhanda_academy
adb shell pm get-app-links com.umuhandawacu.umuhanda_academy   # www.umuhandawacu.com: verified
```

## Order of the release

1. **Backend first.** Migrate the production database, merge and deploy the web
   branch (`Umuhanda_academy/docs/modernization/OPERATIONS.md`, "Release to
   production"). The app calls `v1/...` routes that the old backend does not have, so
   an app published earlier would show errors to every student.
2. Check the live site answers the new routes: sign in with a test account in the
   release build.
3. Try the release build on a real phone against the live site (list below).
4. Upload the `.aab` to the store: internal testing first, then production.

## Real-phone check (release build, live site, a test account)

- Sign in; a wrong password shows the error; closing and reopening keeps the student signed in.
- Sign out, then tap the link in a password SMS: the app opens and signs in by itself.
- Lessons: the list loads, a free lesson opens and its video plays, a locked one asks to buy.
- Exams: start one the "Exam" way and one the "Chat" way, finish both, see the result and the explanations.
- Account: the plan and language are right; switching language follows the plan.
- Buy: press Buy, the screen shows the amount and the dial code
  `*182*8*1*912026*<amount>#`; pay a small real amount; within about 30 seconds the
  app shows the plan, and an SMS with a new password arrives.
- Payment from a phone that never pressed Buy is **not** given automatically: it
  appears under "Unmatched payments" on the admin Users page.
- Saved files: save a lesson PDF, then open it. It should open in another app with no
  permission question (the storage permissions were removed on purpose, see above).
- Airplane mode: lessons and exams saved earlier still open.

## Decisions that are still yours

See [the roadmap](04-roadmap-and-risks.md): D1 (Google Play may reject MoMo payment
inside the app, risk R1), D2 (backend security fixes, `docs/private/`), D3 (the
application id `com.umuhandawacu.umuhanda_academy` is permanent after the first
upload), the privacy policy address, and the store text and screenshots. The Kinyarwanda
and French wording written for the app has not been read by a native speaker.

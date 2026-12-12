# Progress

Last updated: 11 December 2026.

Payment works in the app the way it does on the website, because there is no MoMo
API: the student dials the MoMo code and the forwarded payment SMS confirms it.
The app starts a checkout first, so the server knows which plan is being bought.
As on the website, paying signs a new student in, and every payment sends the student a new password by SMS. Purchasing is on by
default; `--dart-define=PURCHASES_ENABLED=false` makes a sign-in-only build.

Two ways to take an exam, chosen when it is opened (online and offline). The
choice is remembered, so a resumed exam stays the same way.

- **Exam** (listed first): 20 minutes; answer everything, then see the answers
  after submitting. Offline, they appear once the exam has been sent.
- **Chat** (second): one question at a time as messages, **no time limit**; the right
  answer comes back as soon as the student answers, and that answer is final. An
  unfinished chat stays resumable; an offline one must still be finished before its
  saved exam expires.

Before an exam starts, "Ready for the exam?" lists its conditions (the website's
instructions; the chat has its own). No attempt is spent until Start. A resumed
exam does not ask again. The app's wording is kept short (owner's request).

Explanations are shown to every student, whatever their plan: in the chat reply and
in the review, short at first with the detail behind "See more". Emoji in the saved text are not shown, and the new screens
have no decorative icons (owner's request). Offline packs carry
every right answer (the chat needs them), so the answers are on the phone before the
exam is taken; the server still does the grading. Offline exams downloaded earlier
can only be taken the "Exam" way: get new ones to chat.
**Not tried on a phone yet.**

## Phases

| Phase | Status |
|-------|--------|
| 1 Audit and architecture | Done |
| 2 Foundation | Done; runs on a phone |
| 3 Authentication | Rewritten for the v1 API (access + rotating refresh tokens, device registry, SMS-code recovery); tested with a fake server and, on the backend side, with a real database. **Needs a real sign-in check against staging** |
| 4 Student progress | Built and tested with a fake server (it was the home tab; now the Progress tab) |
| 5 Courses and lessons | Lesson list, lesson screen with video, study files and progress. **Video and file opening not checked on a phone** |
| 6 Offline | Local database (Drift), send queue, saved files, offline exams. Tested; **not tried on a phone** |
| 7 Examinations | Online and offline exams, results, history |
| 8 Plans and payment | Plans shown read-only. In-app payment built but off |
| 9, 10 | Release build prepared (live server address, signing from `android/key.properties`, launcher icon, launch screen, [release guide](docs/06-release.md)). **Not done: the upload key, the real-phone check against the live site, the store listing** |

## Implemented

- Android project, four tabs in this order: Lessons, Exams, Progress, Account. Languages rw (default), en, fr.
- The academy icon (`assets/images/logo_mark.png`, cut from
  `LOGO_from_PHOTOSHOP.png`) is at the top of the welcome page and sign-in.
  It keeps its red and black.
- Animated hero picture on the first screen, redrawn on a canvas from
  `design/hero_illustration.svg` (supplied by the owner) so that it moves. It
  keeps its own colours and gradients, stands still when the phone asks for less
  motion, and stops drawing when not visible.
- Colours: white, black text, blue `#1B55A5`, orange `#EF600F`. The design
  canvas has not been recoloured.
- API client, auth interceptor, secure token store, redacting logger.
- Sign in, saved session, expiry handling, log out.
- **First screen for visitors**: one screen with nothing to scroll (checked on
  360x640 up to a tablet, in all three languages). Logo, headline, short
  description, the animated picture taking the space that is left, and two
  choices ("Twiga n'ibizamini" and "Ibizamini gusa") that open their plans (two
  features, the rest on tap). Only if the phone's text is enlarged so far that
  it cannot fit does it scroll, so nothing is cut off. It loads nothing, so it
  opens at once. The general Plans screen shows every plan in full.
- **Payment**: plan, MTN number and MoMo name, dial or copy the USSD code, then
  confirmation. A signed-in student sees success only when the server reports
  new access. A visitor is told to log in with the password sent by SMS.
- Home for students: streak, exam access, plan, results, buy or renew.
- Plans screen, lesson list, exam rules, account (with the questions and
  contact links that used to sit on the first screen).
- Screen designs: <https://claude.ai/artifact/2JZ2qfd4B5N5dJx9tMgZXF>

### Added on 2 December 2026

- Session: access token (15 min) and refresh token (90 days) in secure storage;
  one shared refresh when several requests find the token expiring; a lost
  connection never signs anyone out, only a definite "session over" answer does.
  Each phone has a random install id (not a hardware id) and is registered with
  the server; at the device limit the student chooses a phone to replace.
- Forgotten password: SMS code, then a new password. A payment also sends a new password by SMS.
- Exams (`lib/features/exams/`, `lib/features/examinations/`): start (retry-safe),
  questions with pictures, a countdown from the server's deadline, answers kept on
  the phone, submit, result and answer review, history, resume.
- Offline exams: the server issues signed tickets; questions and pictures are
  stored; answers are saved and queued in one step; sent when the connection
  returns. The phone never grades.
- Local database (`lib/core/database/`): the send queue, tickets, answers in
  progress, saved files; every row belongs to one student. Sending
  (`lib/core/sync/`) keeps an operation until the server answers, never sends one
  twice, and shows the student what the server refused.
- Lesson screen: video (YouTube), description, study files that can be saved,
  opened and removed, watched progress through the same queue.
- Lessons are a path (owner asked for it to work like Duolingo): within a category
  only the next lesson is open, and it opens when the video before it has played to
  the end. There is no "mark as watched" button. A lesson outside the plan is never
  waited for. Visitors are not held in line. This is the app's rule only: the server
  and website do not enforce it. Skipping to the end of a video still counts.
- My plan and payments (read only), my phones, notifications, update gate, offline
  banner, warning on log out when something is unsent.

## API endpoints used by the app

| Endpoint | Used by | Checked live |
|----------|---------|:---:|
| `POST v1/examinations/attempts/{id}/reveal` | The reply in a chat exam | no |
| `GET plans?locale=` | Plans, payment (the server returns only the plans sold in the app: `x-app-platform: ANDROID`) | yes |
| `GET v1/me` (`languages`), `PATCH v1/me/language` | Which languages the student may use; changing the account's language | no |
| `GET lessons?locale=` | Lessons | yes, as a guest |
| `GET lessons/{id}` | Lesson screen | no |
| `GET users/{id}`, `GET subscriptions`, `GET results` | Home, account | no |
| `POST v1/auth/login`, `refresh`, `logout`; `GET/DELETE v1/auth/devices` | Sign in, session, my phones | no |
| `POST auth/password/forgot`, `auth/password/reset` | Recovery | no |
| `GET v1/entitlements`, `v1/payments`, `v1/notifications`, `POST v1/notifications/read` | My plan, notifications | no |
| `POST v1/examinations/attempts`, `GET …/attempts/{id}`, `POST …/submit`, `GET …/results[/{id}]` | Exams | no |
| `POST v1/offline/exam-packs`, `POST v1/sync` | Offline exams, progress | no |
| `GET v1/app/version-policy` | Update gate (before sign-in) | no |
| `POST payments/checkout`, `POST v1/payments/claim` | Buying a plan, and signing a new student in once it is paid | no |

"Checked live" is "no" throughout: the backend changes are tested on a local
database but not deployed. Full list: `Umuhanda_academy/docs/modernization/API.md`.

The MoMo code and recipient name come from `config/production.json`, and match
the live web payment page on 1 December 2026. Change both together.

The app never calls `users/payment-status` or `accessexam`.

A signed-in student starts on the Exams tab, after logging in and when the app opens
(the website already opens its exam page).

There is no Home tab. A visitor starts on a welcome page (plans, log in, language)
that has no tab bar; its "Browse lessons" link leads into the tabs. A student is
sent past it. The old home figures moved: attempts left are on the Exams tab, the
plan and "Buy or renew" are in Account, My plan and payments, and the streak, exam
figures, recent results and lessons done are on the Progress tab. Progress shows only
what the server returns.

### Language follows the plans (11 December 2026)

The server keeps each student's language and says which ones are open (`languages.allowed` in
`GET v1/me`). Kinyarwanda is open to every student. English and French are open only to a student
with a plan in that language, so a student with an English plan can switch between Kinyarwanda and
English as often as they like, and a student with only a Kinyarwanda plan stays in Kinyarwanda, even
if the account was saved in English. A plan belongs to one language. In the app:

- Account, Language: a signed-in student sees all three, but a language outside their plans is
  greyed with "Not in your plan". Choosing one that is open is saved on the server first
  (`PATCH v1/me/language`), then the app switches. A visitor can still pick any language, on the
  phone only.
- The app speaks the language of the account: after sign-in, and when `v1/me` answers at app
  start (so a phone that was on English while the account is Kinyarwanda follows the account).
  The last answer is kept per student, so the list also shows offline; a change needs the internet.
- Until the server has answered, a student keeps the language they have. A server that does not
  send `languages` (an older one) locks nothing and the choice stays on the phone.
- Plans: a signed-in student cannot switch the app to a language they have no plan in, so the plans
  screen has its own language row (Ikinyarwanda, English, Français). A language picked there shows
  only the plans really in it (the server otherwise falls back to Kinyarwanda plans).
- Plans can be sold in the app only, on the website only, or in both (set in the web admin). The app
  asks `GET plans` with `x-app-platform: ANDROID`, so it receives the app and shared plans, and the
  server refuses to sell it a website-only plan.
- A change made elsewhere shows up by itself, with no restart or new sign-in: when an administrator gives or
  ends a plan, or a payment is confirmed, the open app asks `GET v1/me` again when it returns to the front,
  when the connection comes back, and every 30 seconds while it is open and in front (not at all while it is
  in the background or when nobody is signed in). The language list and the app language follow at once. If
  the answer is different from the last one, lessons, exams left, progress and my plan load again, and an
  unchanged answer reloads nothing (`lib/features/profile/account_refresh.dart`, one constant for the
  interval). Tests: `test/features/account_refresh_test.dart`.

### The link in the SMS (12 December 2026)

The link the server already sends (`/login?phone_number=…&password=…`) opens the app and signs
the student in (`AppRoutes.loginLink`, `SignInScreen.initialPassword`, an app link in
`AndroidManifest.xml`). A wrong or old password leaves the form filled with the error shown. A
link never replaces an account that is signed in. See [the release guide](docs/06-release.md).

## Tests

`flutter analyze`: no issues. `flutter test`: **329 passed**. They cover the session
and refresh rules, sign-in, the device limit, recovery, sign-out, my phones, plan,
notifications, the update gate, both ways of taking an exam, online and offline, the send queue
against a simulated server, the local database, the lesson screen, saved files,
the tab order and the welcome page, the Progress tab, which languages a student may use,
the app keeping up with plans changed elsewhere, the link in the SMS, black text on every screen (a closed language too), and small screens with large text.

An Android debug APK was built. A throwaway release APK was also built (debug key, so it
must not be published) and its file was checked: the live address `https://www.umuhandawacu.com/api`
is inside; it is not debuggable; plain HTTP and backup are off; the only permissions are
`INTERNET` and `ACCESS_NETWORK_STATE`; the launcher icon and launch logo are packaged; the
native libraries are aligned for 16 KB pages. A build without `android/key.properties` stops
on purpose.

## Not verified

- Signing in with a real account (needs the backend deployed to staging).
- The YouTube video, opening a saved PDF in another app, the dialer and WhatsApp
  links, and offline use, all on a real phone.
- Exam pictures being saved for offline use on a phone.
- The SMS link on a real phone: it needs the website deployed with `assetlinks.json` first.
- The release build against the live site (`https://www.umuhandawacu.com/api`) on a real phone: the backend
  has to be migrated and deployed first (see the release guide).

## Architecture decisions

- Feature folders, kept flat while small.
- Hand-written models; no code generation yet.
- Riverpod 2.6 and GoRouter. Private data is keyed by user id.
- Tabs are open to guests.
- In-app payment (off for now) infers success from the student's access.
- External links open in other apps through `url_launcher`.
- Drift for local data. Screens read it with plain queries and a change counter,
  not live streams: live streams leave timers that break widget tests.
- Models stay hand-written; no Freezed or JSON generation.

## Known issues

- The video, "how it works", figures and testimonials were taken off the first
  screen so that it fits one screen.
- Google Play may reject in-app MoMo payment for digital goods (roadmap, risk R1). Decide before the store listing.
- Lesson exercises and quizzes have no screen yet.
- An offline exam's time limit uses the phone's clock; the server cannot check it
  (see `Umuhanda_academy/docs/modernization/README.md`).
- No push notifications; notifications are a list inside the app.
- Inter is not bundled.
- The upload key is not created: a release build stops without `android/key.properties`
  (a throwaway test build needs `ALLOW_DEBUG_SIGNED_RELEASE=1` and must not be published).
- The Kinyarwanda and French strings written for the app need native review.
- Some strings from the removed "exam rules" page and the "player coming soon"
  sheet are unused.

## Remaining

Lesson quizzes, a real-phone pass over everything marked not verified, the upload key
and store listing. See
[the roadmap](docs/04-roadmap-and-risks.md).

## Backend

The backend work is merged into `master` of `Umuhanda_academy` and live since
12 December 2026, with the production database migrated. It is documented in
`Umuhanda_academy/docs/modernization/`.

## Backend improvements needed later

See [docs/05-backend-proposals.md](docs/05-backend-proposals.md); most of it is
now built. The security report in `docs/private/` lists what is fixed and what is
still open.

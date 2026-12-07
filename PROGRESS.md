# Progress

Last updated: 7 December 2026.

Payment works in the app the way it does on the website, because there is no MoMo
API: the student dials the MoMo code and the forwarded payment SMS confirms it.
The app starts a checkout first, so the server knows which plan is being bought.
As on the website, paying signs a new student in, and every payment sends the student a new password by SMS. Purchasing is on by
default; `--dart-define=PURCHASES_ENABLED=false` makes a sign-in-only build.

Answer explanations: when a student's plan includes them (an administrator
switches this on per plan), choosing an answer in an online exam shows the
explanation and makes that answer final. The review after any exam shows them
too. Offline exams show them only in the review, once the answers are sent: the
phone never holds them beforehand. **Not tried on a phone yet.**

## Phases

| Phase | Status |
|-------|--------|
| 1 Audit and architecture | Done |
| 2 Foundation | Done; runs on a phone |
| 3 Authentication | Rewritten for the v1 API (access + rotating refresh tokens, device registry, SMS-code recovery); tested with a fake server and, on the backend side, with a real database. **Needs a real sign-in check against staging** |
| 4 Student dashboard | Built and tested with a fake server |
| 5 Courses and lessons | Lesson list, lesson screen with video, study files and progress. **Video and file opening not checked on a phone** |
| 6 Offline | Local database (Drift), send queue, saved files, offline exams. Tested; **not tried on a phone** |
| 7 Examinations | Online and offline exams, results, history |
| 8 Plans and payment | Plans shown read-only. In-app payment built but off |
| 9, 10 | Release preparation not done (signing, icon, store listing) |

## Implemented

- Android project, four tabs, languages rw (default), en, fr.
- The academy icon (`assets/images/logo_mark.png`, cut from
  `LOGO_from_PHOTOSHOP.png`) is at the top of the first screen, sign-in and the
  student home. It keeps its red and black.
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
- My plan and payments (read only), my phones, notifications, update gate, offline
  banner, warning on log out when something is unsent.

## API endpoints used by the app

| Endpoint | Used by | Checked live |
|----------|---------|:---:|
| `POST v1/examinations/attempts/{id}/reveal` | Answer explanation in an exam | no |
| `GET plans?locale=` | Plans, payment | yes |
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
(the website already opens its exam page). Visitors still start on the home page.

## Tests

`flutter analyze`: no issues. `flutter test`: **271 passed**. They cover the session
and refresh rules, sign-in, the device limit, recovery, sign-out, my phones, plan,
notifications, the update gate, the exam flow online and offline, the send queue
against a simulated server, the local database, the lesson screen, saved files,
black text on every screen, and small screens with large text.

An Android debug APK was built.

## Not verified

- Signing in with a real account (needs the backend deployed to staging).
- The YouTube video, opening a saved PDF in another app, the dialer and WhatsApp
  links, and offline use, all on a real phone.
- Exam pictures being saved for offline use on a phone.
- No release build: signing, icon and splash are not done.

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
- Inter is not bundled. Default icon and splash screen. Release signing uses
  debug keys.
- The Kinyarwanda and French strings written for the app need native review.
- Some strings from the removed "exam rules" page and the "player coming soon"
  sheet are unused.

## Remaining

Lesson quizzes, a real-phone pass over everything marked not verified, release
preparation (signing, icon, splash, store listing). See
[the roadmap](docs/04-roadmap-and-risks.md).

## Backend

The backend work is on branch `modernization/stage-3` of `Umuhanda_academy`
(uncommitted), documented in `Umuhanda_academy/docs/modernization/`. Nothing has
been deployed or run against the live database.

## Backend improvements needed later

See [docs/05-backend-proposals.md](docs/05-backend-proposals.md); most of it is
now built. The security report in `docs/private/` lists what is fixed and what is
still open.

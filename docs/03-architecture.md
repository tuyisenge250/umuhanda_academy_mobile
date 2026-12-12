# Mobile architecture

## Layers

```
Screen / widget  ->  Riverpod notifier  ->  Repository  ->  API client (Dio)
                                                       ->  Local store (Drift, files)
```

- A repository is the only thing that knows whether data came from the server or
  the phone. It returns the data together with that origin.
- Domain classes and use cases are added only where there are real rules (exam
  session, synchronisation). Simple features stay at screen, provider,
  repository.
- Widgets never call Dio.

## Folders

Folders appear when a phase needs them. `*` marks what exists now.

```
lib/
  app/            * app, bootstrap, router/, theme/
  core/
    config/       * build-time settings
    network/      * Dio client, auth interceptor, response reader
    security/     * token claims
    exceptions/   * AppFailure
    logging/      * redacting logger
    storage/      * secure token store
    localization/ * language choice, rw fallbacks
    utils/        * clock, formatting
    widgets/      * shared states
    database/       Drift (Phase 6)
    connectivity/   (Phase 6)
    synchronization/(Phase 6)
  features/
    authentication/ * repository, controller, sign-in screen
    dashboard/      * student repository (figures behind Account and Progress)
    progress/       * progress tab: exam figures, lessons done
    lessons/        * repository, list screen
    profile/        * account screen
    examinations/   * placeholder
  l10n/           * ARB files: rw, en, fr
```

A feature stays flat while it is small, and is split into `data/`,
`application/` and `presentation/` when it grows. `subscriptions`, `payments`,
`results`, `progress` and `notifications` are added when built. The backend has
no separate "course": lessons are grouped by category, so there is no
`courses` feature.

## Technology

| Need | Choice | Status |
|------|--------|--------|
| State | Riverpod 2.6 (3.x did not resolve with this Flutter SDK) | in use |
| Navigation | GoRouter | in use |
| HTTP | Dio | in use |
| Secrets | flutter_secure_storage | wrapper ready |
| Preferences | shared_preferences (language only) | in use |
| Translations | ARB and `gen-l10n` | in use |
| Database | Drift | Phase 6 |
| Models | hand-written; Freezed if they grow | in use |
| Connectivity, images | connectivity_plus, cached_network_image | when needed |

Notes:

- Flutter has no Kinyarwanda strings for its own widgets, and `intl` has no
  `rw` date formats. The first is handled; dates need a small formatter before
  the first screen that shows one.
- There are no automatic retries. Several backend writes are not safe to repeat.

## Authentication

1. Sign in and keep only the token, in secure storage. Never keep the password.
2. Tabs are open to guests. Screens with private data show a sign-in prompt.
   A visitor starts on a welcome page that has no tabs; a student is sent to the exams.
3. An expired token, or a 401 for the current one, ends the session and says so.
4. Logout deletes the token. From Phase 6 it also deletes the student's
   database rows and downloads.

## Offline design

Local tables, each keyed by user id:

| Table | Content |
|-------|---------|
| catalogue | categories, lessons, plans, with fetch time |
| lesson_content | questions for lessons the student could access |
| downloads | PDF path, size, lesson, expiry |
| progress | server copy and unsynced changes |
| exam_session | consumed attempt, questions, answers, deadline |
| results | server results and the review shown after submitting |
| outbox | pending writes: id, type, payload, attempts, state |

Every item shown carries one of: **synced**, **saved on this phone**, **waiting
to sync**, **provisional**, **confirmed by server**.

Outbox rules:

| Operation | Queue offline? | Retry rule |
|-----------|----------------|-----------|
| watched video, skip quiz | yes | safe to repeat |
| repeat lesson (reset) | yes | keep order; drops older queued items for that lesson |
| lesson quiz | yes, provisional | repeating gives the same score |
| exam submission | only for an exam already started online | check `GET results` before any resend; otherwise "needs review" |
| start exam (uses an attempt) | **never** | manual only |
| payment steps | **never** | manual only |

Queue states: pending, sending, confirmed, failed, needs review. Backoff grows
between attempts and runs on reconnect and app start. The server wins every
conflict.

Access offline: downloaded material is shown only until the entitlement expiry
last reported by the server. The app stores the latest server time seen and
refuses to extend access if the phone clock moves backwards. This limits casual
misuse; it is not strong protection, and real authority stays on the server.

## Exam flow (Phase 7)

Read access, confirm the attempt will be used, consume it, record that locally,
fetch questions, save every answer as it is chosen, submit, require a
`resultId`. The timer comes from a stored deadline, so closing the app does not
pause it.

## Payment flow (Phase 8, pending policy decision)

Choose a plan, register the phone if new, open the dialer with the USSD code
(no phone permission needed), then check `users/{id}` and `subscriptions`. The
app shows success only when the server shows new access. It never handles the
MoMo PIN.

## Security

- HTTPS only; plain HTTP is allowed solely for a local backend in debug builds.
- The token is attached only to requests for the configured API host, and those
  requests do not follow redirects.
- Logs contain method, path and status; no bodies, headers or query strings.
- Android backup is off.
- No secrets in the app. The only permissions are internet access and network state (to see
  when the phone is offline); the plugin's storage and media permissions are removed.

## Design system

Four colours, in order of use, set by the owner on 1 December 2026:

| Order | Colour | Used for |
|-------|--------|----------|
| 1 | White | backgrounds |
| 2 | Black `#000000` | all text; greys from it for dividers and surfaces |
| 3 | Blue `#1B55A5` | main buttons, icons, emphasis borders, selection tints |
| 4 | Orange `#EF600F` | small accents, progress, warnings; never text |

The logo and the hero picture are artwork and keep their own colours. In the
interface, the one exception to black text is the white label on a solid blue
button, where black cannot be read. Tests enforce the palette and the text colour on every
screen. Touch targets are at least 48 px.

The [design canvas](https://claude.ai/artifact/2JZ2qfd4B5N5dJx9tMgZXF) still
shows the earlier blue-text colours.

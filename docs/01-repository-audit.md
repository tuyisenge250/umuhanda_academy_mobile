# Repository audit

Date: 1 December 2026. The web repository was read only.

## Repositories

| Repository | State at audit |
|------------|----------------|
| `Umuhanda_academy/` | Next.js 16 (App Router), React 19, TypeScript, Prisma 6, PostgreSQL, next-intl. `master`, no uncommitted changes. |
| `umuhanda_academy_mobile/` | Empty: a remote was configured, with no commits or files. |

## Backend shape

- API routes under `app/api/`. Business logic in `lib/services/`, validation in
  `lib/schemas/`, Prisma schema in `prisma/schema.prisma`.
- Most routes answer `{ "success": true, "data": {...} }` or
  `{ "success": false, "error": "...", "code": "..." }`. Error text is
  Kinyarwanda.
- Content is stored as one row per language (`RW`, `EN`, `FR`). Several lists
  fall back to Kinyarwanda when a language has none.
- `docs/openapi.json` and `docs/api.md` exist. Route code is treated as the
  source of truth.
- `next.config.ts` ignores TypeScript build errors.

## Data model, as it matters to mobile

| Model | Meaning |
|-------|---------|
| `Users` | Phone number is the login. Roles appear as `user`, `STUDENT` and `ADMIN`. Holds language and study streak. |
| `Access` | Exam entitlement: attempts left and expiry. |
| `Subscription` | Lesson entitlement: tier (`BASIC`, `PRO`, `PREMIER`) and expiry. |
| `Plan`, `PlanFeature` | Price list. `EXAM`, `LEARNING` or `BUNDLE`. |
| `Payment` | Written by the MoMo SMS webhook. |
| `Lesson`, `Video` | A lesson wraps one YouTube video. |
| `Exam`, `Option` | Questions, by source: main exam, lesson exercise, lesson quiz, free preview. |
| `LessonResource` | PDFs. |
| `LessonProgress` | Video watched, quiz score, skip flag. |
| `Result` | Exam attempt with per-question answers. |

## Feature inventory

| Requested | In the platform today | Mobile scope |
|-----------|----------------------|--------------|
| Sign in | Phone and password | Yes |
| Create account | `POST /users` exists; the web UI creates accounts through payment | **Decision needed** |
| Browse lessons | Catalogue with tiers and locks | Yes |
| Lessons | Video, exercise, quiz (70% to pass), skip, repeat | Yes |
| PDFs | Per lesson, category and official documents | Yes, downloadable |
| Offline learning | None | Text, questions and PDFs. **Not YouTube video.** |
| Practice exam | 20 questions, 20 minutes, pass at 12 | Yes, online |
| Offline exam | None | Needs backend work |
| Results | Statistics and last 10 attempts; retake; practise mistakes | Yes |
| Progress and streak | Yes | Yes |
| Subscriptions | Plans and current status | Yes |
| Payments | USSD MoMo dial, confirmed by SMS webhook | Blocked by policy decision, see risks |
| Payment history | Admin only | Needs backend work |
| Profile | Read only for students | Read only |
| Change or reset password | Support sends it by SMS | "Call support" |
| Notifications | SMS only; no push or inbox | Needs backend work |
| Bookmarks | None | Not planned; could be phone-only |
| Languages | rw (default), en, fr | Yes |
| Testimonials, contact | Public pages | Contact only |

## Live site check

Four public, read-only requests were made with `locale=rw`: `plans`,
`categories` and `lessons` on `https://www.umuhandawacu.com/api`, and `plans`
once on the bare domain. No other live endpoint was called.

- `plans`, `categories` and `lessons` returned HTTP 200 in the documented
  envelope.
- The bare domain answers `308` to the `www` host.
- 6 active plans: 500, 1,000 and 2,000 RWF (exam); 5,000, 7,000 and 10,000 RWF
  (bundles). These differ from `scripts/seed-plans.ts`, so the app must always
  read plans from the API.
- 11 categories, 16 lessons. **All 16 lessons are `BASIC`**, so there is no free
  preview lesson in Kinyarwanda at the moment.

English and French content was not checked.

## Smaller web issues noticed (not changed)

- The documentation page fetches `http://localhost:3000/api/question`, which
  cannot work in production.
- The phone rule accepts `073`, `078` and `079`; its error text also lists
  `072`, and the web forms accept only `078` and `079`.
- Exam instructions say both "12/20 passes" and "more than 12". The server
  passes 12.
- The CORS header in `next.config.ts` lists several origins in one value, which
  browsers reject. Native apps are not affected.

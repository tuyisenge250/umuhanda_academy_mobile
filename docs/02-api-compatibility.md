# API compatibility report

Base URL: `https://www.umuhandawacu.com/api`. "Data" means the content of the
`data` field. Derived from the route code; only `plans`, `categories` and
`lessons` were checked live.

## Authentication

- `POST users/login` `{phone_number, password}` returns `{token, user{id,
  phone_number, role, language}}`.
- The token is a JWT. It lasts as long as the student's paid access (at least 5
  days with a plan, 2 days without). There is no refresh endpoint.
- Routes read it in two different ways:

| Route group | `Bearer` header | `token` cookie |
|-------------|:---:|:---:|
| results, subscriptions, `users/{id}`, `exam/answers`, lesson progress, quiz submit, unlock check | yes | yes |
| `lessons`, `lessons/{id}`, `lesson-resources`, `users/me` | **no** | yes |

  **Mobile solution:** send both (`lib/core/network/auth_interceptor.dart`).
- The cookie-only routes treat a bad or expired token as an anonymous visitor
  and answer 200. **The app must check the token's `exp` itself**, or a student
  would silently see everything locked. (Phase 3.)
- Login errors: `USER_NOT_FOUND` 404, `INVALID_PASSWORD` 403,
  `VALIDATION_ERROR` 400, and 429 with no code.

## Endpoints the app will use

| Feature | Request | Notes |
|---------|---------|-------|
| Profile and exam access | `GET users/{id}` | `user{name, phone_number, language, access[{remaining_times, expires_exam}]}` |
| Subscription and streak | `GET subscriptions` | `{subscription or null (includes plan), streak}` |
| Categories | `GET categories?locale=` | public |
| Lesson list | `GET lessons?locale=&categoryId=&tier=` | `accessible`, `progress`; locked items carry no video id |
| Lesson | `GET lessons/{id}` | video, resources, exercise and quiz questions, preview question |
| Next-lesson gate | `GET lessons/{id}/unlock-check` | the lesson route itself does not enforce order |
| Progress | `POST lessons/{id}/progress` | use `watch_video`, `force_next`, `reset` only |
| Grade exercise or quiz | `POST lessons/{id}/quiz-submit` | `{source, answers{questionId: optionId}}` |
| PDFs | `GET lesson-resources?lessonId=` | download only when `accessible` is true |
| Start exam, step 1 | `POST accessexam/exam {userId}` | uses one attempt |
| Start exam, step 2 | `GET exam?locale=` | `{examQuestions, questionIds}` |
| Submit exam | `POST exam/answers` | `{questionIds, submittedAnswers, duration_sec, isPractice}` |
| Results | `GET results` | stats and 10 latest, practice excluded |
| Retake, mistakes | `GET results/{id}/retake`, `.../practice-mistakes` | no correct answers included |
| Plans | `GET plans?locale=` | public; with `x-app-platform: ANDROID` only plans sold in the app (app-only and shared) are returned; each plan has `language` |
| Languages | `GET v1/me` → `languages {current, allowed}`, `entitlements` | what the student's plans open; an older server leaves `languages` out. The app asks again when it returns to the front, when the connection returns and every 30 seconds while open, and reloads the lessons, exams left, progress and my plan when the answer differs from the last one |
| Change language | `PATCH v1/me/language {language}` | `403 LANGUAGE_NOT_IN_PLAN` when no plan covers it |
| Account before payment | `POST users/create_with_phone` | the web's existing step for new buyers; called for visitors only; the returned id is ignored |

## Do not call

| Endpoint | Instead |
|----------|---------|
| `users/payment-status` | Watch `users/{id}` and `subscriptions` for new access; new buyers sign in with the SMS password. |
| `accessexam` (without `/exam`) | Read access from `users/{id}`. |
| `POST results` | Scores come only from `exam/answers`. |
| progress action `quiz_result` | `quiz-submit`. |
| `video`, `upload`, `messaging`, `sms/*`, `test-db`, `admin/*`, `question/*`, `webhook/*` | Not student features. |
| `users/me`, `users/logout`, `users/mark-password-seen` | Not needed; none returns the standard data envelope. |

Reasons that are security related are in the private report (`docs/private/`,
not committed).

## Incompatibilities

| # | Problem | Affects | Mobile handling | Backend change |
|---|---------|---------|-----------------|----------------|
| C1 | Two token styles | lessons, PDFs | Send both headers | B2 |
| C2 | Expired token looks anonymous | lessons | Check `exp` locally | B2 |
| C3 | Starting an exam is two calls; nothing links them | exams | Record the consumed attempt locally; if step 2 fails, retry only step 2 | B3 |
| C4 | Submission has no idempotency key | exam sync | Never retry blindly; compare with `GET results` first, otherwise ask the student | B3 |
| C5 | Grading succeeds even when saving fails (`resultId: null`) | results | Show "not saved", keep the answers | B3 |
| C6 | No offline exam authorisation, and no answers before submission | offline exams | Not offered | B4 |
| C7 | Videos are YouTube ids | offline lessons | Stream only; downloading YouTube video is against its terms | B5 |
| C8 | Exercise and quiz data include correct answers | offline practice | Usable for offline practice, labelled provisional | review |
| C9 | No payment order, status or history | payments | Detect entitlement change | B6 |
| C10 | MoMo merchant code is only a web environment variable | payments | Build-time setting | B6 |
| C11 | Students cannot edit profile, change password or delete account | account | Read only, support contact | B7 |
| C12 | No notifications | notifications | Not offered | B8 |
| C13 | Error messages are Kinyarwanda only | all | Map `code` to translated text | optional |
| C14 | Results have no paging; stored answers have no question text | history | Cache the review shown after submitting | B3 |
| C15 | Progress belongs to a language-specific lesson | languages | Default content to the account language and warn on change | none |
| C16 | The payment webhook matches plans by amount, and live prices overlap between languages | payments | Confirmation shows the access actually granted | B6 |

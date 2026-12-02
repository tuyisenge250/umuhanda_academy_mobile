# Roadmap, risks and decisions

## Decisions needed from the owner

| # | Decision | Why it matters | Needed by |
|---|----------|----------------|-----------|
| D1 | Keep MoMo payment in a Google Play build? It is now built, at the owner's request | See risk R1 | before release |
| D2 | When the backend security fixes happen | A public app draws attention to these APIs | before release |
| D3 | Application id (now `com.umuhandawacu.umuhanda_academy`) | Permanent after first publication | before release |
| D4 | Decided: the red and black icon is used as it is. Still open: launcher icon and splash screen | Release | before release |
| D5 | Offer self sign-up in the app? | Brings account-deletion duties | Phase 3 |
| D6 | Offline video: host videos somewhere that allows download? | YouTube videos cannot be saved | Phase 5 |
| D7 | Approve or adjust the screen designs | Basis for Phases 3 to 9 | Phase 3 |

## Roadmap

| Phase | Scope | Depends on | Done when |
|-------|-------|-----------|-----------|
| 1 Audit | these documents | - | done |
| 2 Foundation | project, theme, routing, languages, network, tests | - | see `PROGRESS.md` |
| 3 Authentication | sign in, session expiry, protected routes, logout, profile read | D4, D5 | a real account signs in on a device; expiry and logout tested |
| 4 Dashboard | access, plan, streak, stats, recent results | 3 | every figure comes from the API |
| 5 Lessons | list, detail, video, exercise, quiz, progress, PDFs | 3, D6 | gates and locks match the web |
| 6 Offline | Drift, cache, downloads, outbox, status labels | 5 | airplane-mode and retry tests pass |
| 7 Exams | start, take, submit, results, retake | 6 | no lost or doubled attempt in failure tests |
| 8 Plans and payment | plans, status, MoMo flow | D1 | success only from server data |
| 9 Profile | language, downloads, support, streak | 4 | |
| 10 Release | device tests, icon, splash, signing, privacy policy, listing | all | signed build passes on real phones |

Offline examinations are not in these phases until backend proposal B4 exists.

## Next task (Phase 3)

1. `AuthRepository` for `users/login` and `users/{id}`, with typed models.
2. Token expiry reading and an auth state notifier; wire `onSessionExpired`.
3. Sign-in screen from the design, with errors mapped from `code`.
4. Router redirect and logout cleanup.
5. Tests with a fake server; then one manual check with a test account that you
   provide.

## Risks

| # | Risk | Likelihood / impact | Response |
|---|------|---------------------|----------|
| R1 | Google Play normally requires Play Billing for digital content. A USSD MoMo purchase inside the app may be rejected. Google announced wider billing choice in March 2026, dated 30 September 2027 for markets outside the first groups; check what applies to Rwanda in Play Console. | high / high | Options: no purchase in the app (sign in with an existing plan); add Play Billing; distribute outside Play. |
| R2 | Open backend security problems (private report) | present now / severe | Fix on the web first |
| R3 | A backend security fix changes a response the app uses | likely / medium | Repositories isolate it; coordinate changes |
| R4 | Attempt or result lost on weak networks | medium / high | Flow in architecture; proposal B3 |
| R5 | Play requires account deletion if accounts can be created in the app, and a privacy policy | certain if D5 is yes | Proposal B7 |
| R6 | Kinyarwanda text written for the app is unreviewed | medium / medium | Native review before release |
| R7 | Little content in some languages, no free lesson live | seen / medium | Design empty states |
| R8 | Low-end phones and limited data | likely / medium | Small downloads, caching, test on a cheap device |
| R9 | No test backend: development would touch production data | likely / high | Run the web locally against a separate database, using `config/development.json` |

Source for R1:
<https://developer.android.com/blog/posts/a-new-era-for-choice-and-openness>
(seen through search results; the page itself was not read in full).

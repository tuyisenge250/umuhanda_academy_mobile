# Backend proposals

Proposals only. Nothing in the web repository has been changed. Add new routes
or fields without breaking the current web client.

| # | Proposal | Priority | Unblocks |
|---|----------|----------|----------|
| B1 | Close the items in the private security report | urgent | release |
| B2 | One auth helper everywhere (cookie or Bearer); answer 401 for a bad token; add refresh or revocable sessions | high | C1, C2 |
| B3 | `POST exam/sessions`: authenticated, consumes an attempt and returns questions in one transaction. Submit with session id and idempotency key; return the stored result on repeats; page the history and include review data | high | C3, C4, C5, C14 |
| B4 | Offline exam packages: signed, expiring, tied to user and attempt; encrypted answers only if product accepts local grading as provisional; server grading on sync | medium | offline exams |
| B5 | Video hosting that issues short-lived download links to entitled users | medium | offline video |
| B6 | Payment orders: create order with reference, read status, list own payments, return USSD instructions; match the webhook on the reference | high | C9, C10, R1 |
| B7 | Student profile update, password reset by SMS code, account deletion | medium | C11, D5 |
| B8 | Device registration and push messages | low | C12 |

## Shape suggested for B3

```
POST /api/exam/sessions            -> { sessionId, questions, expiresAt, remainingAttempts }
POST /api/exam/sessions/{id}/submit
     Idempotency-Key: <uuid>       -> { resultId, score, passed, correctVersion }
GET  /api/exam/sessions/{id}       -> current state, for recovery after a crash
```

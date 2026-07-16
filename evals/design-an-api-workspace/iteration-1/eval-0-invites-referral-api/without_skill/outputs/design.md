# Invites + Referral API Design

Node/Express admin app. REST over HTTPS. Concrete spec below — hand it to the team as-is.

## Protocol

**REST/JSON over HTTPS.** No gRPC/GraphQL — this is 4 CRUD-ish endpoints in an admin app already speaking HTTP/JSON. Don't add a query layer for four routes.

## Versioning

URL prefix: `/api/v1/...`. Simplest, visible in logs and curl, trivial to route in Express (`app.use('/api/v1', router)`). Bump to `/v2` only on a breaking change. Skip header-based versioning — nobody on the team will remember to set it.

## Resources & Endpoints

Base: `https://api.example.com/api/v1`

### 1. Create an invite
```
POST /invites
Auth: required (sender = authenticated user)
Body: { "email": "friend@example.com", "role": "member" }   // role optional
```
- Generates an opaque token (see Tokens below), stores invite `{ id, senderId, email, role, token_hash, status: "pending", expires_at, created_at }`.
- Sends the invite email out-of-band (queue/worker — not in the request path).

Responses:
- `201 Created` + `{ id, email, status, expiresAt, inviteUrl }` (`inviteUrl` embeds the raw token; raw token is returned/sent exactly once, never stored plaintext).
- `400` invalid email / body.
- `409` an active pending invite already exists for that email from this sender (idempotency guard — don't spam the invitee).
- `422` email already a registered user.

### 2. Accept an invite via token
```
POST /invites/accept
Auth: none (the token IS the credential) — but rate-limited hard
Body: { "token": "<raw-token>", ...signup fields }
```
- Look up by hash of token. Validate: exists, status `pending`, not expired.
- On success: create/link the user, mark invite `accepted`, create the referral edge `{ referrerId: invite.senderId, refereeId: newUserId, invite_id, created_at }`.
- Single DB transaction; the status flip is the idempotency/replay guard (a second accept sees status != pending).

Responses:
- `200 OK` + `{ userId, referrerId }` (or `201` if this also creates the account).
- `400` malformed body.
- `404` token not found.
- `410 Gone` token expired.
- `409` already accepted.

> Use `POST` (not `GET /accept?token=`) so the token doesn't land in access logs / browser history / referrer headers. If a clickable email link is required, the link hits a frontend page that then POSTs.

### 3. List a user's referrals (thousands — needs pagination)
```
GET /users/{userId}/referrals?limit=50&cursor=<opaque>&status=accepted
Auth: required (self or admin)
```
**Cursor (keystone) pagination, not offset.** Thousands of rows + an admin list that grows = offset pagination gets slow and skips/dupes rows when data shifts. Cursor is `base64(created_at + id)`, ordered by `(created_at DESC, id DESC)`.

Response `200`:
```json
{
  "data": [
    { "refereeId": "u_123", "email": "f@ex.com", "status": "accepted",
      "invitedAt": "2026-01-02T...", "acceptedAt": "2026-01-03T..." }
  ],
  "pagination": { "nextCursor": "eyJ...", "limit": 50, "hasMore": true }
}
```
- `limit` default 50, max 100 (clamp server-side).
- `nextCursor: null` when done.
- Filters: `status`, optional `from`/`to` date range. Index on `(referrer_id, created_at, id)`.

### 4. Referral stats
```
GET /users/{userId}/referrals/stats
Auth: required (self or admin)
```
Response `200`:
```json
{
  "totalInvited": 240,
  "pending": 30,
  "accepted": 205,
  "expired": 5,
  "conversionRate": 0.854
}
```
Cheap aggregate query grouped by status. Cache for ~60s if it gets hot (`Cache-Control: private, max-age=60`) — don't build a stats table until the query actually shows up slow.
`// ponytail: live GROUP BY count; add a rollup table only if this query measurably drags.`

## Tokens

- Raw token: `crypto.randomBytes(32).toString('base64url')`. Opaque, unguessable, no PII.
- Store only `sha256(token)` (`token_hash`). Compare by hashing the incoming token. Never store or log the raw token.
- `expires_at`: default now + 14 days.
- Uniqueness/lookup: index on `token_hash`.

## Status codes (summary)

| Code | Meaning |
|------|---------|
| 200 | OK (reads, accept-existing-user) |
| 201 | Created (invite, new account) |
| 400 | Malformed request |
| 401 | Missing/invalid auth |
| 403 | Authenticated but not allowed (listing someone else's referrals) |
| 404 | Not found / bad token |
| 409 | Conflict (duplicate invite, already accepted) |
| 410 | Token expired |
| 422 | Semantically invalid (email already registered) |
| 429 | Rate limited |

Error body (uniform):
```json
{ "error": { "code": "INVITE_EXPIRED", "message": "This invite has expired." } }
```

## Security

- **Transport:** HTTPS only. HSTS. Reject plain HTTP.
- **Auth:** Reuse the admin app's existing session/JWT — do not invent a new scheme. `Authorization: Bearer <jwt>` or the existing session cookie. Every endpoint except `POST /invites/accept` requires it.
- **AuthZ:**
  - Create invite: any authenticated user (they become the referrer).
  - List/stats: `req.user.id === userId` OR `req.user.role === 'admin'`. Enforce in middleware; never trust the `userId` in the URL alone.
- **Accept endpoint:** unauthenticated by design (token is the credential). Mitigations: constant-time hash compare, single-use (status flip), short expiry, and strict rate limiting (see below).
- **Rate limiting:** `express-rate-limit`.
  - `POST /invites`: per-user cap (e.g. 20/hour) — stops referral spam.
  - `POST /invites/accept`: per-IP (e.g. 10/min) — stops token brute-force. Tokens are 256-bit so brute force is already infeasible; this is defense in depth.
- **Input validation:** validate/normalize every body at the boundary (`zod` or `express-validator`) — email format, enum roles, cursor decodes to valid shape. Reject unknown fields.
- **No enumeration leak:** `POST /invites/accept` returns `404` for both "no such token" and "token belongs to another tenant" — don't distinguish.
- **Secrets:** token pepper/JWT secret from env, not code.

## What was deliberately left out

- No public API keys / OAuth client-credentials — this is an internal admin app on the existing session. Add if a 3rd party ever integrates.
- No stats rollup table — live aggregate until proven slow.
- No webhook/event system for "invite accepted" — add when something actually needs to react.
- No soft-delete/revoke endpoint spec'd — add `DELETE /invites/{id}` (sets status `revoked`) if product asks; it's a 10-line addition to the same table.

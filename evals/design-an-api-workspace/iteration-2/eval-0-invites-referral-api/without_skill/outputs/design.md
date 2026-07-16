# Invites + Referral API Design

REST/JSON over HTTPS on the existing Node/Express backend. No new protocol, no GraphQL — four endpoints don't justify a schema layer, and REST maps cleanly onto CRUD + one action (accept).

## Protocol

- **REST over HTTPS** (TLS terminated at your load balancer / gateway; HTTP redirects to HTTPS).
- JSON request and response bodies. `Content-Type: application/json`.
- Stateless: every request carries its own auth (see Security).

## Versioning

URL prefix: `/api/v1/...`. It's the lazy, visible, cache-friendly choice — every route already sits behind `/api`, and a client can see the version in logs and curl. Bump to `/v2` only on a breaking change; add fields freely within v1 (additive changes are non-breaking).

Skipped: header-based versioning (`Accept: application/vnd.app.v1+json`). Add when you need per-resource versioning — you don't.

## Resources & URL structure

An **Invite** is the created thing (email/token, sender, status). A **Referral** is the realized relationship once an invite is accepted (referrer -> referred user). Stats are a computed read.

| Action | Method | Path | Notes |
|--------|--------|------|-------|
| Create an invite | `POST` | `/api/v1/invites` | body: `{ "email": "...", "role": "member" }`. Sender = authenticated user. |
| Get one invite | `GET` | `/api/v1/invites/:id` | Owner or admin. |
| Accept an invite | `POST` | `/api/v1/invites/accept` | body: `{ "token": "..." }`. Token in body, not URL — see Security. Public (no session) since the acceptor may not have an account yet. |
| List a user's referrals | `GET` | `/api/v1/users/:userId/referrals` | Paginated. `:userId` must be `me` or the caller (admins: anyone). |
| Referral stats | `GET` | `/api/v1/users/:userId/referrals/stats` | Aggregate counts, computed. |

Notes:
- `POST /invites/accept` is an **action**, not a resource mutation by id, because the caller authenticates with the token itself, not by knowing the invite id. Keeps the id out of URLs/logs.
- Use `me` as an alias for the caller's own id so the frontend never has to interpolate the user id: `GET /api/v1/users/me/referrals`.

## Pagination (referral list — could be thousands)

**Cursor (keyset) pagination**, not offset. Offset `LIMIT ... OFFSET n` degrades on deep pages and skips/duplicates rows when the list mutates under you. A referral list grows over time; cursor is stable and O(1).

Request:
```
GET /api/v1/users/me/referrals?limit=50&cursor=<opaque>
```
- `limit`: default 50, max 100 (clamp server-side; reject > max with 400).
- `cursor`: opaque base64 of the last row's sort key. Sort by `(created_at DESC, id DESC)` so ties are deterministic.

Response:
```json
{
  "data": [ { "id": "...", "referredUser": {...}, "status": "accepted", "createdAt": "..." } ],
  "page": {
    "nextCursor": "eyJjcmVhdGVkQXQiOiIuLi4iLCJpZCI6Ii4uLiJ9",
    "hasMore": true,
    "limit": 50
  }
}
```
- `nextCursor` is `null` when there are no more rows.
- Cursor decodes to `{ createdAt, id }`; query is `WHERE (created_at, id) < (:createdAt, :id) ORDER BY created_at DESC, id DESC LIMIT :limit+1` (fetch one extra to compute `hasMore`).
- Index: `CREATE INDEX ON referrals (referrer_id, created_at DESC, id DESC)` — makes the keyed scan an index range, not a table scan.

Skipped: total count. It's a `COUNT(*)` over thousands of rows on every page load. Put it on the stats endpoint if the UI needs it, not the list.

## Referral stats

`GET /api/v1/users/me/referrals/stats`
```json
{ "total": 1240, "accepted": 980, "pending": 260, "expired": 0 }
```
Single aggregate query: `SELECT status, count(*) FROM referrals WHERE referrer_id = :id GROUP BY status`. Cache in-process with a short TTL (~60s) if it gets hot — it's an admin dashboard number, not billing.

## Status codes

| Code | When |
|------|------|
| `200 OK` | Successful GET; successful accept. |
| `201 Created` | Invite created. Include `Location: /api/v1/invites/:id`. |
| `400 Bad Request` | Malformed body, bad email, `limit` over max, undecodable cursor. |
| `401 Unauthorized` | Missing/invalid session token. |
| `403 Forbidden` | Authenticated but not allowed (listing another user's referrals). |
| `404 Not Found` | Invite/user id doesn't exist (or caller can't see it — return 404 not 403 to avoid leaking existence). |
| `409 Conflict` | Invite already accepted, or duplicate pending invite to the same email. |
| `410 Gone` | Accept with an expired token. Distinct from 404 so the client can say "this invite expired" vs "invalid link". |
| `422 Unprocessable Entity` | Body is well-formed JSON but semantically invalid (e.g. inviting an email that's already a user). Optional — 400 is fine if you don't want to distinguish. |
| `429 Too Many Requests` | Rate limit hit. Include `Retry-After`. |

Error body (consistent shape):
```json
{ "error": { "code": "INVITE_EXPIRED", "message": "This invite has expired." } }
```

## Security

- **HTTPS everywhere.** HSTS header. No API over plain HTTP.
- **Authenticated endpoints** (create, list, stats): the app's existing session mechanism — a session cookie (`HttpOnly`, `Secure`, `SameSite=Lax`) or Bearer token if the frontend is a separate origin. Don't invent a second auth scheme for this feature; reuse what the admin app already has.
- **Authorization:**
  - Create invite: any authenticated user (or restrict to admins if invites are privileged — check the role).
  - List / stats: caller can only read `me`; admins can read any `:userId`. Enforce in a middleware, not per-handler, so it can't be forgotten.
- **Accept token:**
  - Random, high-entropy (>=128 bits, `crypto.randomBytes(32)`), single-use.
  - **Store a hash of the token** (SHA-256), never the plaintext — treat it like a password. The plaintext only exists in the invite email link.
  - Sent in the **request body of a POST**, not a GET query string, so it doesn't land in server logs, browser history, or the `Referer` header.
  - Expires (e.g. 7 days) -> `410 Gone`. Marked used on accept -> reuse returns `409`.
  - Constant-time compare on lookup (or just look up by hash — the hash itself is the index key).
- **Rate limiting:** on `POST /invites` (per-user cap to stop spam-inviting) and `POST /invites/accept` (per-IP, to stop token brute-forcing — though 128-bit tokens make brute force infeasible anyway). `express-rate-limit` in front of these two routes.
- **Input validation** at the boundary: validate/normalize email, clamp `limit`, reject unknown body fields. Use whatever validator the app already uses (zod/joi/express-validator) — don't add a new one.
- **CSRF:** if you use cookie auth, protect the state-changing POSTs with a CSRF token or require a custom header + `SameSite`. Not needed for Bearer-token auth.

## What was skipped (add when needed)

- Header versioning, HATEOAS links, total-count on list, 422 vs 400 split — all optional, add when a concrete need shows up.
- Invite revocation (`DELETE /invites/:id`) and resend — add when the UI asks for them; the four required endpoints don't need them to ship.

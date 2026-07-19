# Invites + Referral API — Design Decision Record

Node/Express backend for a first-party full-stack admin app.

## Inputs (drive every decision below)
- **Consumers:** first-party admin SPA (browser) + the same-origin backend. No third parties, no mobile, no public API.
- **Both ends controlled:** yes, internal.
- **Read shape:** simple resource CRUD. No cross-service aggregation.
- **Real-time:** none. Request/response only.
- **Data scale:** referral list can be thousands per user, and grows over time → large, append-mostly.
- **Auth trust boundary:** first-party login (the admin already has a session).
- **Sensitivity:** invitee emails (PII, not PCI/regulated). Encrypt in transit + at rest; no card data.

---

## 1. Protocol — **REST/JSON over HTTPS**
First-party, resource-shaped, uniform CRUD, browser consumer, no field-precision or cross-service aggregation need → REST is the default. GraphQL's aggregation win doesn't apply; gRPC isn't browser-friendly; SOAP is legacy. No real-time need, so no SSE/WebSocket. `accept: application/json`, `content-type: application/json`.

## 2. Resources & URLs (version-first, plural nouns)
```
POST /v1/invites                      create an invite
GET  /v1/invites/{inviteId}           read one invite (admin)
POST /v1/invites/accept               accept an invite via token (see §4)
GET  /v1/users/{userId}/referrals     list a user's referrals (paginated, §3)
GET  /v1/users/{userId}/referrals/stats   referral stats for a user
```
- Referrals are a **sub-resource of the referring user** (`/users/{userId}/referrals`) — the relationship is the query.
- `accept` is an **action verb** on the invites collection because acceptance is a state transition triggered by an unauthenticated token holder, not a CRUD write on a URL the caller can name. Token goes in the **body**, never the URL/query (URLs land in logs, `Referer`, history).
- Stats is a distinct read resource, not a `?stats=true` flag.

## 3. Pagination for the referral list — **keyset (seek), not offset**
Thousands of rows, append-mostly, ordered newest-first. Offset/`page=` scans and discards skipped rows → deep-offset scan cost, and shifts under concurrent inserts. Keyset on the indexed PK avoids both.

**Request:** `GET /v1/users/{userId}/referrals?limit=50&after=<cursor>`
- `limit` default **50**, max **100** (reject >100 with 400).
- `after` is an **opaque base64url cursor** encoding the last row's sort key: `{created_at, id}`. Opaque so clients can't hand-craft it and we can change the key later.

**Query it enforces** (stable order needs the tiebreak on `id`; `created_at` alone isn't unique):
```sql
SELECT id, invitee_email, status, created_at
FROM referrals
WHERE referrer_id = $1
  AND (created_at, id) < ($cursor_ts, $cursor_id)   -- omit on first page
ORDER BY created_at DESC, id DESC
LIMIT $limit + 1;                                    -- +1 row = "is there a next page"
```
**Index that makes it O(limit):** `CREATE INDEX idx_referrals_referrer_seek ON referrals (referrer_id, created_at DESC, id DESC);`

**Response:**
```json
{
  "data": [ { "id": "ref_123", "inviteeEmail": "a@b.com", "status": "converted", "createdAt": "2026-07-10T12:00:00Z" } ],
  "pageInfo": { "hasNextPage": true, "nextCursor": "eyJ0cyI6..." }
}
```
`nextCursor` is null when `hasNextPage` is false.

## 4. Idempotency, methods & state machine

**Method set (restricted):** `GET`, `POST` only. No `PATCH`/`PUT`/`DELETE` — invites aren't edited; they're created and transitioned by action endpoints. Revocation, if ever needed, is `POST /v1/invites/{id}/revoke`, not `DELETE`.

**Invite state machine:**
```
pending ──accept──▶ accepted        (terminal)
   │
   ├──(expires_at passed)──▶ expired  (terminal, lazily computed on read/accept)
   └──revoke──▶ revoked               (terminal, optional)
```
Only `pending` may transition. `accepted/expired/revoked` are terminal.

**POST `/v1/invites` — idempotent create.** POST isn't idempotent, so a retried "send invite" must not create two invites / two emails.
- Client sends header `Idempotency-Key: <uuid>`.
- Enforcer: `UNIQUE (created_by, idempotency_key)` on `invites`. On conflict, return the **existing** invite (200, not a second 201).
- Business-rule dedupe: `UNIQUE (referrer_id, invitee_email) WHERE status = 'pending'` (partial unique index) so the same person can't be spammed with two live invites. Violation → **409**.

**POST `/v1/invites/accept` — token acceptance, race-safe.**
The double-accept race (two clicks, or click + retry) is closed by a **conditional UPDATE**, not a read-then-write:
```sql
UPDATE invites
SET status = 'accepted', accepted_by = $userId, accepted_at = now()
WHERE token_hash = $hash
  AND status = 'pending'
  AND expires_at > now();
-- rowcount = 1 → first acceptance wins; rowcount = 0 → already used / expired / bad token
```
`rowcount = 0` with a matching token but wrong status → 409; no matching token → 404. The single conditional `UPDATE ... WHERE status='pending'` is the lock — no separate row lock or SELECT needed.

**Token invariant:** the raw token is a 32-byte `crypto.randomBytes` value, sent in the invite email/link once and **never stored raw**. DB stores `token_hash = sha256(token)` (unguessable, high-entropy → hashing not salting is sufficient here, unlike passwords). `UNIQUE (token_hash)`. Token carries `expires_at` (e.g. 14 days) enforced in the `WHERE` above.

## 5. Status codes + versioning
Small standard set:
| Code | When |
|------|------|
| 200 | successful GET; idempotent-replay of an existing invite |
| 201 | invite created (fresh) |
| 400 | validation failure (bad email, `limit`>100, malformed cursor) |
| 401 | no/invalid session on an admin endpoint |
| 403 | authenticated but not allowed to view this user's referrals (RBAC) |
| 404 | unknown invite id, or accept token not found |
| 409 | state conflict: duplicate live invite, or accept on non-pending invite |
| 422 | well-formed but semantically rejected (e.g. inviting yourself) |
| 429 | rate limit exceeded (Retry-After header) |
| 500 | unexpected server error |

**Error body (consistent):**
```json
{ "error": { "code": "INVITE_ALREADY_ACCEPTED", "message": "This invite has already been used." } }
```
Stable machine `code` + human `message`. No stack traces or internal detail to the client (clean errors = a security control).

**Versioning — SemVer, `/v1/` first in path.** MAJOR breaking → `/v2/`. MINOR/PATCH stay in `/v1/`. Version early so the first breaking change isn't a scramble.

## 6. Front door
Small first-party app → don't over-build. **One L7 load balancer (ALB) terminating TLS** in front of the Express instances. Rate limiting + auth live in Express middleware (see §7/§8), not a separate gateway — a gateway is an extra hop + SPOF you don't need at this scale.
> ponytail: single ALB, no gateway. Add a gateway only if these endpoints get exposed to third parties or you need centralized cross-service auth/rate-limiting.

## 7. Auth per consumer
- **Admin endpoints** (create, list, stats, read): **session cookie**, because it's a first-party browser login and you want instant server-side revocation. Cookie flags: `Secure; HttpOnly; SameSite=Strict`. No JWT — statelessness buys nothing for one first-party app and costs you revocation.
- **Accept endpoint**: **no session required** — the invitee may not have an account yet. Authorization is the **acceptance token itself** (§4). Still requires an authenticated session for `accepted_by` if acceptance links to a real account; otherwise the token is the sole credential and the conditional UPDATE is the guard.

## 8. Security controls (compounding)
- **HTTPS everywhere** (ALB TLS termination).
- **RBAC on `/users/{userId}/referrals`**: a caller may read their **own** referrals; an admin role may read anyone's. Checked in middleware before the query → 403 on failure. Without this, `userId` in the path is an IDOR (OWASP API #1, Broken Object Level Authorization).
- **Rate limiting** (biggest DDoS gap): `POST /invites` and `POST /accept` are the abuse surface. `express-rate-limit`, e.g. accept = 10/min/IP, invite = 30/min/session. Return **429 + `Retry-After`**. Token-guessing is already blocked by 32-byte random tokens, but rate-limit accept anyway.
- **Input validation** at the boundary: validate email format, `limit` range, cursor decodes to the expected shape, request bodies via a schema (e.g. `zod`). Reject unknown fields.
- **PII handling:** invitee emails encrypted at rest (DB/disk-level or column encryption); **never log tokens, session ids, or full emails**.
- **Measure against OWASP API Security Top 10**, not this list alone — especially BOLA (§ RBAC above) and unrestricted resource consumption (§ pagination `limit` cap + rate limits).

---

## DB constraints summary (the enforcers)
```sql
-- invites
UNIQUE (created_by, idempotency_key)                          -- idempotent create
UNIQUE (token_hash)                                           -- token lookup + no collision
CREATE UNIQUE INDEX uniq_live_invite ON invites (referrer_id, invitee_email)
  WHERE status = 'pending';                                   -- no duplicate live invite → 409
CHECK (status IN ('pending','accepted','expired','revoked'))

-- referrals seek index
CREATE INDEX idx_referrals_referrer_seek
  ON referrals (referrer_id, created_at DESC, id DESC);       -- O(limit) keyset page
```

## Checklist
- [x] REST/HTTPS chosen against first-party browser consumer + uniform CRUD + no real-time
- [x] Plural-noun version-first URLs; referrals as sub-resource; token in body not URL
- [x] **Keyset** pagination with opaque cursor + backing index (large/growing list)
- [x] Idempotency-Key + `UNIQUE` constraint on create; restricted GET/POST method set; explicit invite state machine
- [x] Small status-code set incl. 409 for state conflict, 429 for rate limit; consistent error body; SemVer `/v1/`
- [x] Single ALB (TLS), no gateway at this scale
- [x] Session cookie (Secure/HttpOnly/SameSite) for admin; token-only for accept
- [x] HTTPS + RBAC (kills IDOR) + rate limiting + input validation + PII encryption + no secret logging; vs OWASP API Top 10

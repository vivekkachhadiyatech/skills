# Invites + Referral API — Design Decision Record

Node/Express backend, first-party full-stack admin app. Design follows the `design-an-api` decision procedure.

## Inputs (what drove the decisions)

| Input | Answer | Consequence |
|---|---|---|
| Consumers | First-party admin SPA (browser). No third parties, no mobile yet. | REST + cookie auth. |
| Who controls both ends | Yes, internal. But browser-facing. | Rules out gRPC (needs HTTP/2 + Protobuf, not browser-friendly). |
| Read shape | Simple resource CRUD. No cross-service aggregation. | REST, not GraphQL. |
| Real-time | None. Accept/stats are request/response. | No SSE/WebSocket/webhooks. |
| Data scale | Referral list per user "could be thousands", growing. | Cursor pagination for the list; offset is fine elsewhere. |
| Auth trust boundary | First-party interactive login. | Session cookie (default) — see auth section. |
| Compliance | Referral records are PII-adjacent (emails). No PCI/card data. | TLS + encrypt at rest; no tokenization needed. |

## 1. Protocol — REST

Browser consumer + simple resource-shaped CRUD + no aggregation need = REST. GraphQL's field-selection and multi-source aggregation buy nothing here and cost caching + abusive-query risk. gRPC is out for a browser client. HTTP/1.1 or HTTP/2 over TLS.

## 2. Resources & URLs

Plural nouns, version-first, sub-resources for relationships:

```
POST   /v1/invites                          create an invite
GET    /v1/invites/{inviteId}               fetch one invite (admin/debug)
POST   /v1/invites/{inviteId}:accept        accept via token (see below)
GET    /v1/users/{userId}/referrals         list a user's referrals (paginated)
GET    /v1/users/{userId}/referrals/stats   referral stats for a user
```

Notes:
- Version is first in the path (`/v1/...`), not `/invites/v1/`.
- Referrals are modeled as a **sub-resource of a user** because "list a *user's* referrals" is inherently scoped to that user.
- **Accept** is an action, not a plain resource mutation, so it uses the action-keyword form `:accept` at the end of the path (same style as `/carts/123/items:add`). The invite token is not put in the URL path (it would leak into logs/history) — it goes in the request body:

```
POST /v1/invites/{inviteId}:accept
{ "token": "<opaque-invite-token>", "requestId": "<uuid>" }
```

If you prefer token-only accept without knowing the inviteId, use `POST /v1/invites:accept` with `{ "token": ..., "requestId": ... }` and resolve the invite server-side from the token. Pick one; the token-in-body rule holds either way.

- Filtering/sorting on the list via query params: `?status=accepted&sort_by=created_at`.

## 3. Pagination — cursor-based for the referral list

The list "could be thousands" and grows. **Offset/page pagination degrades at large offsets** (scans and skips rows) and can double-count or skip rows when new referrals are inserted mid-scan. Use **cursor-based**:

```
GET /v1/users/{userId}/referrals?limit=50&cursor=<opaque>

200 OK
{
  "data": [ { "referralId": "...", "status": "accepted", "created_at": "..." }, ... ],
  "page": { "next_cursor": "<opaque>", "has_more": true }
}
```

- `cursor` is an opaque, server-encoded pointer (e.g. base64 of `created_at` + `id`) — clients treat it as a black box.
- Cap `limit` (default 50, max e.g. 200) to bound response size and DB cost.
- Back it with a keyset query on an indexed `(user_id, created_at, id)` — this is the cursor and keyset approaches combined, and is what keeps it fast at page N.

Stats and single-invite reads need no pagination.

## 4. Idempotency + HTTP methods

Restricted method set: `GET`, `POST`. No PATCH/PUT here (nothing does partial update), which sidesteps PATCH's team-confusion trap.

- `GET` (list, stats, fetch) — idempotent, safe to retry, cacheable per-user (private).
- **`POST /invites` and `POST ...:accept` are NOT idempotent** → both carry a client-generated `requestId` (idempotency key). The server dedupes on it so a retried create doesn't make a second invite and a retried accept doesn't double-count a referral or error out. Store the key + result for a TTL window and replay the original response on repeat.
- Accept is also naturally guarded: a token is single-use — once consumed, re-accepting returns `409 Conflict` (or the cached success if same `requestId`).

## 5. Status codes + versioning

Small, standard surface:

| Code | When |
|---|---|
| `200 OK` | Successful GET; successful accept. |
| `201 Created` | Invite created. |
| `400 Bad Request` | Malformed body/params, bad cursor. |
| `401 Unauthorized` | Missing/invalid session. |
| `403 Forbidden` | Authenticated but not allowed (RBAC / not your referrals). |
| `404 Not Found` | Unknown invite/user. |
| `409 Conflict` | Invite token already used/expired; duplicate create with different body. |
| `422 Unprocessable Entity` | Token invalid/expired (semantic, if you prefer over 409 for accept). |
| `429 Too Many Requests` | Rate limit hit. |
| `500 / 503` | Server/dependency failure. |

Consistent error body (clean error handling is itself a security control — don't leak stack traces):

```
{ "error": { "code": "TOKEN_EXPIRED", "message": "This invite has expired." } }
```

**Versioning:** SemVer contract, MAJOR reflected in the URL. Start at `/v1/`. Breaking change → `/v2/`; backward-compatible additions (new fields, new query params) stay in `/v1/`.

## 6. Front door

Small first-party admin app — don't over-build. Start with a **reverse proxy (Nginx) doing TLS termination + a load balancer** in front of the Express instances. That covers HTTPS offload, hiding origins, and even traffic distribution.

- A full **API gateway is not warranted yet** — with one app and one auth scheme, centralize rate limiting + auth as **Express middleware** instead of standing up a gateway hop + SPOF.
- Add a gateway later only if you split into multiple services or expose the API to partners (then it centralizes authN/rate-limit/routing).

*ponytail: gateway skipped, add when the API goes multi-service or public.*

## 7. Auth — session cookie (first-party browser)

First-party interactive login in a browser → **session cookie** is the right default: server-side control, **instant revocation** (delete the session), small cookie. JWT's stateless win (no store lookup) isn't needed for a single admin app, and JWT revocation-before-expiry is a hassle you'd be buying for nothing.

- Cookie flags: `Secure`, `HttpOnly`, `SameSite=Strict` (or `Lax` if the SPA is same-site).
- CSRF: because auth is cookie-based, add CSRF protection (double-submit token or `SameSite=Strict` + origin check) on the state-changing `POST`s.
- If you later add mobile or a public API, move those consumers to short-lived **JWT + refresh tokens** (or OAuth 2.0 Authorization Code + PKCE for third parties) — not in scope now.

## 8. Security controls (defense-in-depth, compounding)

- **HTTPS everywhere** (TLS at the reverse proxy).
- **Rate limiting** on all endpoints (per user + per IP) — the biggest DDoS gap if missing. Tighter limit on `:accept` and `POST /invites` to blunt token-guessing and invite spam.
- **Input validation** at the trust boundary: validate body, query params (`limit` bounds, cursor shape), and headers. Reject unknown fields.
- **AuthZ + RBAC:** enforce that `GET /users/{userId}/referrals` is only reachable by that user or an admin role — this is the classic broken-object-level-authorization (BOLA/IDOR) hole; check ownership on every `{userId}`/`{inviteId}`, never trust the path alone.
- **Invite tokens:** high-entropy, random, opaque, single-use, with an expiry. Store only a **hash** of the token in the DB (treat it like a credential), compare on accept. Never log the token.
- **No secrets in logs** (tokens, session IDs, emails minimized). Monitoring via your existing stack.
- **Data at rest:** encrypt the DB; emails are PII. No card data → no tokenization needed.
- Measure against the **OWASP API Security Top 10**, not an ad-hoc list (BOLA and unrestricted resource consumption are the two most relevant here).

## Summary table

| Decision | Choice | Why |
|---|---|---|
| Protocol | REST | Browser client, simple CRUD, no aggregation. |
| URLs | `/v1/` first, plural nouns, `users/{id}/referrals` sub-resource, `:accept` action | Standard REST design; token in body not path. |
| Pagination | Cursor (keyset-backed) on referral list | Thousands of rows, growing; avoids deep-offset scans. |
| Idempotency | `requestId` on both POSTs; tokens single-use | POST isn't idempotent; prevents duplicate invites/referrals on retry. |
| Methods | GET, POST only | No partial update; avoids PATCH confusion. |
| Status codes | Small standard set; 429 for rate limit | Clean, consistent, non-leaky errors. |
| Versioning | SemVer, MAJOR in URL, start `/v1/` | Version early. |
| Front door | Reverse proxy (TLS) + LB; auth/rate-limit as middleware | Single app — no gateway hop yet. |
| Auth | Session cookie (Secure/HttpOnly/SameSite) + CSRF | First-party browser; instant revocation. |
| Security | HTTPS, rate limits, input validation, RBAC/ownership checks, hashed single-use tokens, no secret logging, encrypt at rest | OWASP API Top 10; BOLA is the key risk. |

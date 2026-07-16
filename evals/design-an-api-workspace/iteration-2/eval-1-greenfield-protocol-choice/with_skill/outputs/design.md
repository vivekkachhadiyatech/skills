# Notifications microservice — API design decision record

## Inputs (drives every choice below)
- **Consumers:** (a) mobile app — read-heavy, wants new notifications streamed in near-real-time; (b) 3 internal services calling server-to-server (they *produce* notifications: "user X got event Y").
- **Who controls both ends:** internal producers = yes (we own them). Mobile clients = no (public-ish, out in the wild, can't force HTTP/2+Protobuf).
- **Read shape:** simple resource CRUD over one entity (`notification`). No cross-service aggregation, no rapidly-shifting field selection. → REST, not GraphQL.
- **Real-time:** one-way, server→client only. Client never pushes over the stream (marking-read is a normal REST call). → SSE, not WebSocket.
- **Scale:** notification list is a growing, time-ordered feed. → cursor/keyset pagination, not offset.
- **Trust boundary:** mobile = first-party user login on an untrusted device; internal = machine-to-machine.
- **Sensitivity:** notification bodies can carry PII (names, order details). No PCI. → TLS + encrypt-at-rest, scrub logs. No tokenization needed.

## 1. Protocol choice (the actual question)

**Two protocols, both HTTP, both JSON. No gRPC, no GraphQL, no WebSocket.**

- **Mobile read/write → REST over HTTPS.** Public untrusted clients rule out gRPC (needs HTTP/2 + Protobuf). Read shape is one flat resource with no aggregation → GraphQL buys nothing but harder caching and abusive-query risk. REST is the least-capable option that fits.
- **Mobile real-time delivery → SSE (Server-Sent Events)** on one endpoint (`GET /v1/notifications/stream`). The need is strictly one-way push; WebSocket's full-duplex is capability we'd pay for (connection state, its own auth/framing) and never use. SSE is plain HTTP, rides the same TLS/gateway/auth as the REST calls, and auto-reconnects with `Last-Event-ID`. Fallback for flaky mobile networks: clients that drop the stream just poll `GET /v1/notifications?after=<cursor>` — same endpoint SSE resumes from, so no second code path.
- **Internal producers → REST over HTTPS**, the *same* `POST /v1/notifications` surface. Reasons to NOT add gRPC here despite "you control both ends": 3 callers at human-event rate (a user did a thing) is not high-throughput fan-out — the 5x-over-JSON win is solving a problem we don't have, and a second protocol means a second serialization, second server, second set of client stubs. If one producer later needs high-volume batch fan-out, add `POST /v1/notifications:batch` (bulk keyword at path end) before reaching for gRPC.

> Skipped: gRPC, GraphQL, WebSocket, a message-queue ingest. Add gRPC only if an internal producer's volume makes JSON the measured bottleneck; add a queue if producer spikes start dropping writes.

## 2. Resources & URLs

Plural nouns, version first, sub-resources for relationships:

```
POST   /v1/notifications              # internal: create a notification (fan-out target = a user)
GET    /v1/notifications              # mobile: list current user's notifications (paged)
GET    /v1/notifications/stream       # mobile: SSE stream of new notifications
GET    /v1/notifications/{id}         # mobile: fetch one
PATCH  /v1/notifications/{id}         # mobile: mark read  {"status":"read"}
POST   /v1/notifications/read-all     # mobile: bulk mark-read (keyword at path end)
DELETE /v1/notifications/{id}         # mobile: dismiss
```

Reads carry a query language: `?status=unread`, `?sort_by=created_at`, `?limit=50&cursor=…`.
The mobile endpoints scope to the authenticated user server-side (from the token `sub`) — a client can never pass someone else's user_id. `POST` takes an explicit `user_id` (that IS the producer's job) but only internal callers can reach it (see auth).

## 3. Pagination

**Keyset (cursor) on `(created_at, id)`.** The feed is time-ordered and grows fast; deep-offset would scan skipped rows. Cursor is an opaque base64 of the last-seen `(created_at, id)`; the DB query is `WHERE (created_at, id) < (:ts, :id) ORDER BY created_at DESC, id DESC LIMIT :n`, backed by a composite index on `(user_id, created_at, id)`. This is also the exact key SSE reconnect uses via `Last-Event-ID`, so stream-resume and list-pagination share one cursor definition — no missed inserts on reconnect.

## 4. Idempotency + method set

`POST /v1/notifications` is not idempotent — a producer retry after a timeout would duplicate a notification. **Enforcement, not vocabulary:**

- Client sends `Idempotency-Key: <uuid>` header (one per logical event).
- Table column `idempotency_key`, with `UNIQUE (producer_id, idempotency_key)`.
- Insert path: `INSERT … ON CONFLICT (producer_id, idempotency_key) DO NOTHING RETURNING id`. Conflict → look up and return the existing row with `200` instead of `201`. The DB constraint makes the duplicate physically impossible; the app doesn't "try to be careful."

Method set kept small: `GET / POST / PATCH / DELETE`. PATCH is used deliberately and only for the one partial mutation that exists — status transitions.

**Notification state machine** (the only lifecycle entity):
```
unread ──(PATCH status=read)──▶ read
unread ──(DELETE)────────────▶ dismissed  (terminal)
read   ──(DELETE)────────────▶ dismissed  (terminal)
```
Invalid transitions (e.g. dismissed→read) → `409 Conflict`. Enforced by `UPDATE … SET status='read' WHERE id=:id AND status='unread'`; 0 rows affected → 409.

## 5. Status codes + versioning

Small standard set: `200` ok, `201` created, `204` no content (DELETE), `400` bad input, `401` unauthenticated, `403` wrong scope, `404`, `409` bad state transition, `422` semantic validation fail, `429` rate limited (with `Retry-After`), `500`. No joke codes.

Error body is one consistent shape (clean errors are themselves a security control — no stack traces to clients):
```json
{ "error": { "code": "invalid_status_transition", "message": "cannot mark a dismissed notification read" } }
```

**Versioning: SemVer, MAJOR in the path (`/v1/`).** Additive fields/endpoints = MINOR, no URL change. Breaking change (rename/remove field, change auth) = `/v2/`. Version early — `/v1/` from day one.

## 6. Front door

`NLB (L4) → API gateway → service`.

- **Gateway** centralizes what would otherwise be duplicated in the service: TLS termination, authN (validate mobile JWT, validate producer credentials), per-consumer rate limiting, routing. At 3 internal callers + one service this is small, but the gateway earns its place because auth and rate-limit differ per consumer and SSE needs long-lived-connection handling best kept out of business code.
- One caveat for SSE: configure the gateway/LB idle-timeout **above** the stream heartbeat interval (send an SSE `:keep-alive` comment every ~25s) or it will kill live streams. `# ponytail: heartbeat 25s vs gateway idle 60s — tune both together if you change either.`
- Skipped: a separate reverse proxy and an L7 ALB. The gateway already does TLS + routing; add an ALB only if path-based routing to multiple services appears.

## 7. Auth (per consumer — different trust boundaries)

- **Mobile → JWT bearer token** (short-lived access + refresh). Untrusted device, horizontally-scaled stateless read service → no per-request session store lookup. Access token TTL ~15 min; refresh token rotates. Payload is *signed not encrypted* — it carries `sub` (user id) and `scope`, no secrets. Algorithm pinned server-side (`RS256`), asymmetric so the service verifies with the public key but cannot mint tokens (the auth server holds the private key). Revocation-before-expiry: short TTL + a refresh-token denylist, not per-request checks.
- **Internal producers → HMAC-signed requests** (or OAuth2 **Client Credentials** if an IdP already exists). HMAC over `method + path + body + timestamp + nonce`, signed with each producer's private key; server recomputes and compares. Timestamp + nonce kill replay. This binds each `POST` to its exact body without transmitting the secret — right for machine-to-machine. Each producer gets its own key pair so one leaked key is revocable and traceable to one service.
- The `POST /v1/notifications` route accepts **only** HMAC/client-credentials auth; mobile JWTs are rejected there by scope. Read/stream routes accept only mobile JWTs. That split is the guardrail that stops a phone from forging notifications for other users.
- No Basic auth anywhere.

## 8. Security controls (compounding)

- HTTPS everywhere (TLS at the gateway; nothing internal on plain HTTP).
- **Rate limiting at the gateway**, per-consumer: per-user cap on mobile reads/stream-opens; per-producer cap on writes. Missing rate limits = the biggest DDoS gap, so this is not optional. `429 + Retry-After`.
- Input validation on every write: headers, `Idempotency-Key` format, body schema (max lengths, allowed `type` enum). Reject, don't coerce.
- **RBAC / scopes**: `notifications:read` (mobile), `notifications:write` (producers). Enforced at the gateway and re-checked in the service.
- Monitoring that **never logs** tokens, HMAC secrets, or full PII bodies (log the notification id + type, not the payload text).
- Encrypt at rest (DB-level) since bodies carry PII; measure the surface against the **OWASP API Security** list, not this doc alone.

## Checklist
- [x] Protocol: REST (mobile r/w + internal writes) + SSE (mobile stream) — matched to untrusted mobile clients, one-way real-time, simple read shape
- [x] Plural-noun, version-first URLs; sub-resources; query language for filter/sort/page
- [x] Keyset/cursor pagination (shared with SSE reconnect) on the growing feed
- [x] POST carries `Idempotency-Key` enforced by a `UNIQUE` constraint; small method set; PATCH used only for status
- [x] Small standard status set; `429` for rate limit; one consistent error shape; SemVer `/v1/`
- [x] NLB → gateway → service; gateway owns TLS/auth/rate-limit; SSE idle-timeout tuned
- [x] Auth per boundary: mobile JWT (short TTL, RS256, refresh) / producers HMAC or client-credentials; no Basic
- [x] HTTPS + per-consumer rate limits + input validation + RBAC scopes + no-secret logging + encrypt-at-rest; check vs OWASP

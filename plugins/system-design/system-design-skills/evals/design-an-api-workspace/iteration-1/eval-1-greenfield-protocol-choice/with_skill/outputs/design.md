# Notifications Microservice — API Design Decision Record

## Inputs gathered (drive every decision below)
1. **Consumers** — (a) a mobile app (read-heavy, needs near-real-time delivery of new notifications), (b) 3 internal services calling server-to-server.
2. **Who controls both ends?** Internal calls: yes (we own all 3 callers). Mobile: we own the client but it ships over public networks to app-store devices.
3. **Read shape** — simple resource CRUD ("list my notifications", "mark read"). No cross-service aggregation, no rapidly-churning frontend graph.
4. **Real-time?** One-way server→client push (new notification arrives → show it). No client→server messaging on the same channel.
5. **Data scale** — a per-user notification feed that grows over time and is time-ordered.
6. **Trust boundary** — mobile is first-party user login; internal callers are machine-to-machine.
7. **Compliance** — notification payloads may carry PII (names, message text) but no PCI/card data.

---

## 1. Protocol choice (+ why)

**Decision: one REST/JSON API over HTTPS, with SSE for the real-time stream. No gRPC, no GraphQL, no WebSocket.**

- **REST** for all request/response — the default for resource-shaped, uniform CRUD, and it serves *both* consumers from one surface. Mobile gets HTTP-native caching; the 3 internal services get a plain HTTP client with no toolchain. The one REST cost (multiple round-trips to assemble related data) doesn't bite here — there's no cross-service aggregation to do.
- **SSE** (not WebSocket) for the near-real-time stream. The need is strictly one-way server→client; SSE delivers that cheaply over plain HTTP and works through standard proxies. WebSocket's full-duplex is capability we'd carry and never use — pick the least-capable transport that meets the need. If a client can't hold an SSE connection, it falls back to `GET /v1/notifications?after=<cursor>` polling; same endpoint shape.
- **GraphQL** rejected — its wins are precise field selection and aggregating many services for a fast-changing frontend. This is one service, one feed, fixed shape. It would add caching pain and abusive-query risk for no gain.
- **gRPC** considered for the 3 internal callers (we control both ends; Protobuf is ~5x smaller/faster than JSON) — **not adopted now.** Those callers do low-volume "enqueue a notification" writes, not a high-throughput binary hot path. Standing up a second protocol, a proto build step, and a gRPC gateway for 3 low-traffic callers is cost without payoff. **Add gRPC as an internal-only transport later if fan-out volume makes JSON serialization measurably the bottleneck** — it slots in behind the same gateway without touching the mobile surface.

> One protocol, two entry shapes (REST + SSE). Skipped gRPC/GraphQL/WebSocket; add gRPC when internal write volume proves JSON is the bottleneck.

---

## 2. Resources & URLs (version-first, plural nouns, sub-resources)

```
GET    /v1/users/{userId}/notifications          # list feed (paginated, filterable)
GET    /v1/users/{userId}/notifications/{id}      # single notification
POST   /v1/users/{userId}/notifications:markRead  # bulk action, verb at end of path
GET    /v1/users/{userId}/notifications/stream     # SSE — server pushes new events
POST   /v1/notifications                           # internal: enqueue/send a notification
```

- Nouns, plural, **version first** (`/v1/...`, never `/notifications/v1/`).
- Feed is a sub-resource of the user: `/users/{id}/notifications`.
- Read query language on the list endpoint:
  `?filter=status:unread` · `?sort_by=created_at` · `?after=<cursor>&limit=50`.
- Headers designed deliberately, not just paths: `Authorization` (auth), `Accept`/`Content-Type` (JSON; `text/event-stream` on the stream endpoint), `ETag`/`Cache-Control` (feed caching), `Retry-After` + `X-RateLimit-*` (rate-limit signaling), `Idempotency-Key` (see §4).

---

## 3. Pagination

**Cursor-based**, with the cursor encoding a timestamp+id keyset. The feed is time-ordered and grows unbounded — offset/page-based would incur deep-offset scan cost as users accumulate history. A time-ordered cursor also **won't miss notifications inserted** while the client paginates, which matters for a live feed. The SSE `Last-Event-ID` reconnect token reuses the same cursor, so a client that drops the stream resumes exactly where it left off.

---

## 4. Idempotency + HTTP method set

- Restricted method set: **GET** (reads, stream), **POST** (`:markRead`, enqueue). Avoiding **PATCH** on purpose — its partial-update semantics are a recurring team-confusion source and mark-read is better modeled as an explicit action.
- `POST /v1/notifications` (internal enqueue) is **not idempotent** — a retry after a network blip would duplicate a notification. Require an **`Idempotency-Key` header** (request-unique); the server dedupes on it so retries are safe. This is the highest-value idempotency point since all 3 internal services will retry.

---

## 5. Status codes + versioning

- Small, standard status surface: `200` (read ok), `201`/`202` (enqueue accepted), `400` (validation), `401`/`403` (auth/authz), `404`, `409` (idempotency-key conflict), **`429`** (rate limit — not the deprecated 420), `5xx` (server). No joke codes.
- Consistent JSON error envelope (`{ "error": { "code", "message", "requestId" } }`) — clean error handling is itself a security control, and never leak internals/secrets in messages.
- **SemVer** as the contract; MAJOR breaking change → `/v1/` → `/v2/`. MINOR/PATCH are backward-compatible and stay on `/v1/`. Version early (already `/v1/` from day one).

---

## 6. Front door topology

**NLB (L4) → API gateway → service.** Stack, don't duplicate:
- **NLB** at ingress for IP-level traffic distribution and TLS pass-through/termination.
- **API gateway** centralizes the cross-cutting concerns so they live in one place, not in every consumer path: authN/authZ, **rate limiting**, routing, request validation, observability, circuit breaking toward the backend.
- The gateway also cleanly splits the two auth regimes (user JWT vs machine credential — §7) at one boundary.
- At this scale (one service) a gateway + one LB is plenty; no GraphQL federation / composition layer needed. Note: SSE connections are long-lived — configure the gateway/LB idle timeout above the stream heartbeat interval so it doesn't kill live streams.

---

## 7. Auth per consumer (match the trust boundary)

- **Mobile app (first-party user login): JWT.** Stateless, no per-request session-store lookup, scales horizontally — the right fit for mobile where cookies are awkward. **Short expiry + refresh token** (JWTs aren't cleanly revocable before expiry). Payload is **signed, not encrypted** — no secrets in it; **pin the signing algorithm** (block `alg` confusion). Sign asymmetrically (private key mints, gateway verifies with the public key) so the edge can validate without minting.
- **3 internal services (machine-to-machine): OAuth 2.0 Client Credentials**, or **HMAC-signed requests** if we want per-request integrity. Client Credentials (Client ID + Secret → token) is the standard M2M flow, no user context. HMAC (sign URL + query + body + timestamp + nonce with a per-service private key) is the stronger option — it binds each request to its contents and resists replay via timestamp+nonce without transmitting the secret; worth it for the enqueue write path. Scope each service its own key pair.
- **No Basic auth**, ever. Avoid Implicit / Password grants.

---

## 8. Security controls (compounding layers, measured vs OWASP API Security)

- **HTTPS everywhere** (TLS terminates at LB/gateway).
- **Rate limiting & throttling** at the gateway, keyed by user (mobile) and by client-id (internal) — missing rate limits is the single biggest DDoS gap. Per-user stream-connection caps too, since SSE holds connections open.
- **Input validation** on headers, query params, and payload at the gateway edge.
- **RBAC** — a mobile user reads only their own feed (`{userId}` must match the token subject); internal service roles are scoped (`notifications:write` for enqueue, no read-others).
- **Monitoring** that never logs secrets or full PII payloads (tokens, message bodies scrubbed); alerting on 4xx/5xx and rate-limit spikes.
- **PII at rest**: encrypt the notification store; PII in transit is covered by TLS. No card/PCI data here, so no tokenization needed. Any service credentials live in a secrets manager, never in the repo.

---

## Summary of decisions
| Concern | Decision |
|---|---|
| Protocol | REST/JSON + SSE (one-way stream); gRPC deferred, GraphQL/WebSocket rejected |
| URLs | `/v1/users/{id}/notifications`, plural nouns, version-first, action verbs at path end |
| Pagination | Cursor (timestamp+id keyset); reused as SSE `Last-Event-ID` |
| Idempotency | `Idempotency-Key` header on internal `POST /v1/notifications` |
| Methods | GET + POST only; PATCH avoided |
| Status/versioning | Small standard set, 429 for rate limit; SemVer, `/vN/` for MAJOR |
| Front door | NLB (L4) → API gateway → service |
| Auth | Mobile = JWT (short expiry + refresh, pinned alg); internal = OAuth Client Credentials / HMAC |
| Security | HTTPS, gateway rate limiting, input validation, RBAC, scrubbed logs, encrypted-at-rest PII |

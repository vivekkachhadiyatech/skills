---
name: design-an-api
description: 'Use when a user is designing or building a new API, endpoint, or service surface and needs a design decision made — not just a concept explained. Triggers on: "designing/planning/building a new endpoint (set), API, or service contract", picking a protocol/style (REST vs gRPC vs GraphQL vs SOAP, websockets, webhooks), pagination (cursor vs offset vs keyset), versioning, idempotency, status codes and error formats, whether to put an API gateway / reverse proxy / load balancer at the edge, and which auth + security model fits. Fires even when only one of these choices is on the table (e.g. "cursor or offset for this new feed?", "gateway or just a load balancer?", "GraphQL or REST for this mobile backend?"). Covers greenfield endpoints, public APIs, and edge-layer topology. Do NOT use for debugging or refactoring an existing API, deploying one, or explaining a single web/HTTP concept in the abstract.'
---
# Design an API

## When to use / when not to
- **Use** when you're designing a new API or a major new surface: picking the protocol, shaping resources/URLs, deciding pagination/versioning/idempotency, standardizing status codes and errors, choosing a gateway/proxy/LB, and locking down auth + security.
- **Not** for: looking up a single concept (read `../knowledge/api-web-development.md` directly), debugging an existing API, or generic HTTP trivia. Also skip if the "API" is really an SDK — an SDK wraps an API for one platform (concept: *API vs SDK*), design the API first.

## Inputs to gather first
Answer these before choosing anything — they drive every decision below:
1. **Consumers** — browsers/SPAs, mobile, third parties, or internal services only? (Drives protocol + auth.)
2. **Who controls both ends?** Internal-only vs public. (gRPC/Protobuf needs both ends.)
3. **Read shape** — simple CRUD, or clients aggregating related data across services / rapidly-changing frontend needs? (REST vs GraphQL.)
4. **Real-time?** One-way pushes, full-duplex, or request/response only? (SSE / WebSocket / webhooks.)
5. **Data scale** — small tables vs large/fast-growing feeds/logs? (Pagination method.)
6. **Trust boundary for auth** — first-party login, third-party delegated access, or machine-to-machine?
7. **Compliance / sensitivity** — PII, PCI, regulated data? (Encryption, tokenization, logging rules.)

## Decision procedure
Work top to bottom. Each step lists the OPTIONS and the criteria to pick between them. Cited concepts live in `../knowledge/api-web-development.md` unless marked (sec) → `../knowledge/security.md`.

**1. Choose the protocol/style.** (Concept: *API architectural styles & protocols compared*.)
- **REST** — default for public, resource-shaped, simple/uniform CRUD. Easy, large community, HTTP-native caching. Cost: multiple round-trips to assemble related data.
- **GraphQL** — clients need precise field selection or aggregate data across many services / microservices, or the frontend changes fast. One endpoint, strong type system. Cost: harder caching, server-side over-fetch, abusive-query risk.
- **gRPC** — high-throughput internal service-to-service where **you control both ends**. Protobuf + HTTP/2, streaming, ~5x smaller/faster than JSON. Not for browsers (needs HTTP/2 + Protobuf).
- **SOAP / RPC** — only when forced into enterprise/legacy/XML-contract territory (worst learning curve, smallest community).
- **Real-time transports** (concept: *Real-time transport*): **SSE** for cheap one-way server→client streams, **WebSocket** for full-duplex (chat, collab), **Webhook** for async event delivery to third parties (concept: *Polling vs webhooks* — build retries, missed-delivery risk). Pick the least-capable option that meets the need.

**2. Design resources & URLs** (REST/GraphQL over HTTP). (Concept: *REST API design best practices*.)
- Nouns, **plural**: `/carts/123` not `/querycarts/123` or `/cart/123`.
- Sub-resources for relationships: `/carts/123/items/321`, not `?item=321`.
- **Version first**: `/v1/carts/123`, not `/carts/v1/123`.
- Query language for reads: filtering (`?filter=color:red`), sorting (`?sort_by=time`), pagination params; `batch`/`bulk` as a keyword at the **end** of the path.
- Design HTTP headers deliberately too (auth, content negotiation, caching, rate-limit signaling) — good design is "not just URL path design" (concept: *HTTP headers*).

**3. Pick a pagination method.** (Concept: *API pagination techniques*.)
- **Offset/page-based** — simple, but slow at large offsets (scans skipped rows). Small datasets / admin tables only.
- **Cursor-based** — encoded pointer, efficient on large datasets; slightly complex. Default for feeds/logs.
- **Keyset-based** — filter by indexed key (PK); efficient, needs a unique indexed key.
- **Time-based** — timestamp windows; best for time-ordered data, won't miss inserts.
- **Hybrid** (cursor + time) — when no single strategy covers ordering + efficiency; most complex.

**4. Set idempotency + HTTP methods.** (Concepts: *HTTP request methods*, *REST design best practices*.)
- GET/PUT/DELETE are idempotent → safe to retry. **POST is not** — attach an idempotency/request key (`POST /carts {requestId: 4321}`) so retries don't duplicate.
- Restrict your method set. **PATCH's** partial semantics are a recurring team-confusion source — use deliberately.

**5. Standardize status codes + versioning.** (Concepts: *HTTP status codes*, *Semantic versioning*.)
- Keep the status-code surface **small and standard** across 2xx/3xx/4xx/5xx. Use **429** for rate limiting (not the deprecated 420); 451 for legal blocking. Don't build behavior on joke codes (418/218).
- Clean, consistent error handling is itself a security control (concept: *API security*).
- Version with **SemVer**: MAJOR = breaking (reflect as `/v1/`→`/v2/`), MINOR = backward-compatible feature, PATCH = fix. Version early.

**6. Choose the front door: gateway vs load balancer vs reverse proxy.** (Concepts: *Reverse proxy vs API gateway vs load balancer*, *Load balancer vs API gateway*.) These stack; use together as needed.
- **Reverse proxy** — hide/protect origin servers, TLS termination, static caching.
- **Load balancer** — distribute traffic. **NLB (L4)** routes by IP, sits before the gateway; **ALB (L7)** routes by HTTP header/URL.
- **API gateway** — centralize cross-cutting concerns: authN/authZ, rate limiting, routing, API composition, caching, circuit breaking, observability. Prefer over duplicating these in every service.
- Tradeoff (option a vs b): **ALB-only** pushes rate-limit/auth into each service (flexible, more work); **gateway** centralizes them (less per-service work, less flexible). Small scale → one LB is enough. (LinkedIn's counterexample: skip the gateway via a query registry to avoid the extra hop + SPOF.)

**7. Choose the auth method.** (Concepts: *REST API authentication*, *Secure web API access — Token vs HMAC*; (sec) *Session vs JWT*, *OAuth 2.0 flows*.)
- **Session-cookie** (sec) — first-party browser login, server-side control, instant revocation; costs a per-request store lookup + shared session storage at scale. Set `Secure`/`HttpOnly`/`SameSite`.
- **JWT/token** (sec) — SPAs, mobile, stateless/horizontal scale; no store lookup but revocation-before-expiry is hard → short expiry + refresh tokens. Payload is signed **not encrypted** — no secrets in it; pin the algorithm. (PASETO removes JWT's algorithm foot-guns.)
- **OAuth 2.0** (sec) — third-party delegated access ("let App B read my data on Service A" without sharing a password). Default to **Authorization Code + PKCE** for user-facing apps; **Client Credentials** for machine-to-machine; avoid Implicit / Password grant for new designs.
- **API keys** — small/internal/low-stakes; scope keys by permission (separate read-only vs read-write pairs).
- **HMAC signatures** — server-to-server / machine clients: sign URL + query + body + timestamp + nonce with a private key. Binds each request to its contents and resists replay (timestamp + nonce) without transmitting the secret.
- **Never** use Basic auth in production.

**8. Layer in API security** (compounding, not alternatives). (Concept: *API security (defense-in-depth)* — the "Top 12 tips" + secure-API cheatsheet.)
- HTTPS everywhere; rate limiting & throttling (missing rate limits = the biggest DDoS pitfall); input validation (headers, params, payload); authN/authZ + **RBAC** for granular per-role permissions; API versioning; whitelisting; centralize authN + rate limiting at the **gateway**; monitoring that **never logs secrets** (cards, passwords, credentials). Measure against the **OWASP API Security** list, not an ad-hoc checklist.
- Sensitive data (sec): encrypt in transit + at rest; **tokenize** card/PCI data to shrink compliance scope; salt+hash passwords with bcrypt/scrypt/Argon2.

## Checklist
- [ ] Protocol chosen against consumer type + who-controls-both-ends + read shape + real-time need
- [ ] Plural-noun, version-first URLs; sub-resources for relationships; query language for filter/sort/page
- [ ] Pagination method matches data scale (cursor/keyset for large/growing)
- [ ] POST carries an idempotency key; method set restricted; PATCH used deliberately
- [ ] Small standard status-code set; 429 for rate limit; clean error handling; SemVer + `/vN/`
- [ ] Front door decided (reverse proxy / L4+L7 LB / gateway) with cross-cutting concerns centralized
- [ ] Auth method matches trust boundary; no Basic auth; cookies flagged / tokens short-lived / OAuth code+PKCE
- [ ] HTTPS + rate limiting + input validation + RBAC + monitoring (no secret logging); checked vs OWASP API list
- [ ] Sensitive data encrypted/tokenized; passwords salted+hashed

## Common pitfalls
- **Missing rate limits** → DDoS exposure. The single biggest safety gap called out in the docs.
- **POST without an idempotency key** → duplicate creation on retry.
- **JWT treated as revocable like a session** → stale access; use short expiry + refresh.
- **Secrets in JWT payload / logs** → payload is signed not encrypted; scrub logs.
- **Deep-offset pagination on big tables** → scan cost; use cursor/keyset.
- **Version buried in the path** (`/carts/v1/`) → put version first (`/v1/carts/`).
- **gRPC for a browser-facing public API** → needs HTTP/2 + Protobuf; use REST/GraphQL.
- **Session stickiness to fake statefulness** → undermines even load distribution; prefer stateless services.

## Deeper reference
- Protocols, REST design, pagination, methods, status codes, versioning, gateways/proxies/LBs → `../knowledge/api-web-development.md`, esp. §3 (styles compared), §5 (REST design best practices), §9 (pagination), §10 (API security — Top 12 / secure cheatsheet), §13–16 (gateway, gateway vs LB, LB types), §22–23 (methods, status codes), §27 (SemVer).
- Auth method choice → `../knowledge/security.md`, esp. §1 (identity evolution), §4 (session vs JWT), §5 (JWT internals/signing), §8–9 (OAuth concept + flows), §13 (password storage), §16 (encoding vs encryption vs tokenization), §24 (RBAC + secure-system design).

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output
Produce a short API design decision record: chosen **protocol** (+ why), **URL/resource** conventions, **pagination** method, **versioning** scheme, **idempotency + method** set, **status-code/error** conventions, **front-door** topology (proxy/LB/gateway), **auth** method per consumer, and the **security** controls in place — each line tied back to the criteria above.

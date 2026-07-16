# API & Web Development

Deep-dive reference for the ByteByteGo "API & Web Development" domain: API architectural styles and protocols, REST/GraphQL/gRPC mechanics, API security and auth, gateways/proxies/load balancers, HTTP fundamentals, real-time transport, networking basics, and browser/front-end plumbing. Audience: developers making architecture decisions. Grounded strictly in the 50 source guides and their diagrams; several tables/flows below were pixel-read from the diagram where the prose only pointed at the image (noted inline).

## Concept index

30 concepts covering 50 source guides:

1. Production web application architecture
2. API vs SDK
3. API architectural styles & protocols compared
4. REST API mechanics, constraints & authentication
5. REST API design best practices (effective & safe APIs)
6. GraphQL fundamentals & REST vs GraphQL
7. GraphQL adoption patterns (incl. LinkedIn case study)
8. gRPC
9. API pagination techniques
10. API security (defense-in-depth)
11. Secure web API access (Token vs HMAC auth)
12. API signature / key generation cheat sheet
13. API gateway (functions, request flow, use cases)
14. Reverse proxy vs API gateway vs load balancer
15. Load balancer vs API gateway
16. Load balancers (what, types, use cases)
17. Proxy vs reverse proxy
18. API testing (9 types)
19. The ultimate API learning roadmap
20. Real-time transport: short/long polling, SSE, WebSocket
21. Polling vs webhooks
22. HTTP request methods
23. HTTP status codes (incl. quirky ones)
24. HTTP headers
25. HTTP/1 → HTTP/2 → HTTP/3 evolution (why HTTP/2 is faster)
26. URL / URI / URN and URL components
27. Semantic versioning
28. Networking fundamentals: ports, NAT, network types, routing policies, cast types
29. Browser rendering pipeline
30. Front-end languages: JavaScript & CSS

---

## 1. Production web application architecture

**What it is.** The set of components a real-world web app needs beyond just "a server," and how a request flows through them.

**How it works.** From the source, the ordered pipeline is:
1. CI/CD pipelines deploy code to server instances (Jenkins, GitHub).
2. User requests originate in the browser; after DNS resolution they reach the app servers.
3. Load balancers and reverse proxies (Nginx, HAProxy) distribute requests evenly across app servers.
4. A CDN can also serve requests.
5. The web app talks to backend services via APIs.
6. Backend services read/write database servers or distributed caches.
7. Resource-intensive / long-running tasks go to job workers through a job queue.
8. A full-text search service (Elasticsearch, Apache Solr) powers search.
9. Monitoring tools (Sentry, Grafana, Prometheus) store logs and analyze data.
10. Alerting services notify developers via Slack on issues.

**Architecture guidance.** Use this as a checklist of layers that must exist in production (deploy, ingress/LB, CDN, service tier, data + cache, async workers, search, observability, alerting). The async job queue is the key decision cue: any long-running or CPU-heavy task should be pushed off the request path to workers. Search is a separate service, not a `LIKE` query. Observability + alerting are first-class components, not afterthoughts.

Diagram: https://assets.bytebytego.com/diagrams/0395-typical-architecture-of-a-web-application.png

## 2. API vs SDK

**What it is.** Two complementary building blocks. An API is a set of rules/protocols letting software components communicate; an SDK is a package of tools, libraries, sample code, and docs for building on a specific platform.

**How it works.**
- **API:** defines how components interact; facilitates data exchange and functionality access; typically consists of endpoints, requests, and responses.
- **SDK:** offers higher-level abstractions that simplify development for a platform; tailored to a specific platform/framework for compatibility and performance; exposes advanced platform-specific features that would be hard to implement from scratch.

**Architecture guidance.** Choose based on development goals. Reach for an API when you need raw, cross-language interoperability over a wire protocol; reach for (or ship) an SDK when you want to reduce integration friction for consumers on a specific platform. An SDK usually wraps one or more APIs.

Diagram: https://assets.bytebytego.com/diagrams/0071-api-vs-sdk.png

## 3. API architectural styles & protocols compared

*Merges: `a-cheatsheet-on-comparing-api-architectural-styles.md`, `soap-vs-rest-vs-graphql-vs-rpc.md`, `the-evolving-landscape-of-api-protocols-in-2023.md`.*

**What it is.** A comparison of the dominant API styles and their tradeoffs. The core six: SOAP, REST, GraphQL, gRPC, WebSocket, Webhook. The 2023 protocols post covers REST, Webhooks, GraphQL, SOAP, WebSocket, gRPC.

**How it works (comparison table, pixel-read from the timeline diagram `0126` and cheatsheet `0092`).** API style timeline: CORBA 1991, XML-RPC 1998, RDA 1993, SOAP 1999, REST 2000, JSON-RPC 2005, ODATA 2007, GraphQL 2015, gRPC 2016.

| Style | Organized around | Format | Learning curve | Community | Use cases |
|---|---|---|---|---|---|
| **SOAP** | Enveloped message structure | XML only | Difficult | Small | Payment gateways, identity management, CRM, financial/telecom, legacy support |
| **REST** | Compliance with six architectural constraints | XML, JSON, HTML, plain text | Easy | Large | Public APIs, simple resource-driven apps |
| **GraphQL** | Schema & type system | JSON | Medium | Growing | Mobile APIs, complex systems, microservices |
| **RPC/gRPC** | Local procedure call | JSON, XML, Protobuf, Thrift, FlatBuffers | Easy | Large | Command/action-oriented APIs, high-performance comms in massive microservice systems |
| **WebSocket** | Full-duplex over a single connection | — | Medium | — | Real-time comms (e.g. chat) |
| **Webhook** | Asynchronous (register + async callback) | JSON | Easy | — | Payment gateways, CI/CD processes |

The broader 2023 protocols diagram (`0077`, pixel-read) shows the landscape is wider than six — it also includes **EDA** (Event-Driven Architecture), **EDI** (Electronic Data Interchange), **SSE** (Server-Sent Events, one-way server→client over HTTP), **AMQP** (open-standard message-queue protocol for message-oriented middleware), and **MQTT** (lightweight publish-subscribe for IoT / low-bandwidth or unreliable networks).

**Architecture guidance.** Decision cues from the tables: SOAP only when you're forced into enterprise/legacy/XML-contract territory (its learning curve is the worst and community smallest). REST is the default for public, resource-shaped APIs. GraphQL when clients need flexible, aggregated reads over complex/microservice data. gRPC for high-throughput internal service-to-service calls (Protobuf + HTTP/2). WebSocket for bidirectional real-time. Webhook for async event delivery to third parties. MQTT/AMQP for messaging/IoT; SSE for cheap one-way streams.

Diagrams: https://assets.bytebytego.com/diagrams/0126-api-style-compare.jpg · https://assets.bytebytego.com/diagrams/0092-cheatsheet-on-comparing-api-architectural-styles.png · https://assets.bytebytego.com/diagrams/0077-api-protocols.png

## 4. REST API mechanics, constraints & authentication

*Merges: `how-does-rest-api-work.md`, `rest-api-cheatsheet.md`.* (Both guides are prose-thin and defer to the diagrams; the substance below is pixel-read from `0040` and `0317`.)

**What it is.** REST (Representational State Transfer) is an architectural style using standard HTTP; a REST API exposes resources addressed by URLs and manipulated with HTTP methods.

**How it works — the six REST constraints (from cheatsheet diagram `0040`):**
1. **Client-Server** — separate the user-interface concerns (client) from data storage/processing (server) to improve portability and scalability.
2. **Stateless** — each request from a client must contain all information needed; no client session context is stored on the server between requests.
3. **Cacheable** — responses must declare themselves cacheable or non-cacheable so clients can reuse cached responses and reduce load.
4. **Layered System** — architecture may have multiple layers; a client can't tell whether it's connected to the end server or an intermediary.
5. **Code-on-Demand** — servers can temporarily extend/customize a client by transferring executable code (e.g. JavaScript).
6. **Uniform Interface** — a consistent, decoupled interface simplifies and decouples interactions, letting parts evolve independently.

The cheatsheet also anchors REST practice to URL anatomy: always use HTTPS; version the API; use clear sub-domains (e.g. `api.`); use **nouns** for endpoints; support filtering and pagination; use HTTP methods (GET retrieve, POST create, PUT update, PATCH partial, DELETE delete). Example: `GET https://api.example.com/v1/users?age=25&gender=male&page=2&limit=10`.

**How it works — REST authentication methods (from diagram `0317`, four sequence flows):**
- **Basic Authentication** — client sends username/password (plaintext credentials). Diagram flags: *not recommended for production*.
- **Token Authentication** — client logs in, server creates a token, client stores it and sends auth requests with the token; server validates. Good for SPAs / mobile apps.
- **OAuth Authentication** — authorization request → grant → access token → resource, involving a separate Auth Server and Resource Server. Ideal when apps need user data from Google/Facebook/Twitter or any external source.
- **API Key Authentication** — client creates/stores a key, sends it to the API server, which authorizes the resource. Good for small projects or internal use.

**Architecture guidance.** REST is the default for simple, uniform, resource-oriented interfaces between services; caching is straightforward. Its main cost: assembling related data may require multiple round-trips to separate endpoints. Pick the auth method by consumer type: Token/JWT for first-party SPAs and mobile, OAuth for third-party delegated access, API keys for internal/low-stakes, and avoid Basic auth in production.

Diagrams: https://assets.bytebytego.com/diagrams/0040-rest-api-cheatsheet.png · https://assets.bytebytego.com/diagrams/0317-rest-api-authentication-methods.png

## 5. REST API design best practices (effective & safe APIs)

*Merges: `8-tips-for-efficient-api-design.md`, `how-do-we-design-effective-and-safe-apis.md`, `a-cheat-sheet-for-api-designs.md` (design portions).*

**What it is.** Concrete do/don't rules for designing effective, safe REST APIs. `how-do-we-design-effective-and-safe-apis` is prose-thin ("the diagram shows typical API designs with a shopping cart example") — the rules below are pixel-read from diagram `0180`.

**How it works — do/don't table (shopping-cart example, from `0180`):**

| Concern | Avoid | Prefer |
|---|---|---|
| Resource names | `GET /querycarts/123` | `GET /carts/123` (nouns) |
| Plurals | `GET /cart/123` | `GET /carts/123` |
| Idempotency | `POST /carts` | `POST /carts {requestId: 4321}` |
| Versioning | `GET /carts/v1/123` | `GET /v1/carts/123` (version first) |
| Query after soft delete | `GET /carts` | `GET /carts?includeDeleted=true` |
| Pagination | `GET /carts` | `GET /carts?pageSize=xx&pageToken=xx` |
| Sorting | `GET /items` | `GET /items?sort_by=time` |
| Filtering | `GET /items` | `GET /items?filter=color:red` |
| Secure access | `X-API-KEY=xxx` | `X-API-KEY` + `X-EXPIRY` + `X-REQUEST-SIGNATURE` = hmac(URL + QueryString + Expiry + Body) |
| Resource cross-reference | `GET /carts/123?item=321` | `GET /carts/123/items/321` |
| Add item to cart | `POST /carts/123?addItem=321` | `POST /carts/123/items:add {itemId:"items/321"}` |
| Rate limit | none (DDoS risk) | rate-limit rules based on IP, user, action group |

**How it works — the 8 efficiency tips (`8-tips`):** Domain-model-driven paths; choose proper HTTP methods (PATCH is often a team-level problem); implement idempotence deliberately (GET is idempotent, POST must be designed for it); use a limited set of HTTP status codes; version early; use semantic paths; use `batch`/`bulk` as a keyword placed at the *end* of the path; design a query language (pagination, sorting, filtering).

**Architecture guidance.** These are cheap-to-adopt conventions with high downstream payoff: version-first URLs, plural noun resources, sub-resource paths for relationships, idempotency keys on POST, and signature-based secured access. The single biggest safety pitfall called out is missing rate limits (DDoS exposure). PATCH is flagged as a recurring source of team confusion — restrict your method set.

Diagrams: https://assets.bytebytego.com/diagrams/0180-effective-apis.jpeg · https://assets.bytebytego.com/diagrams/0385-top-8-tips-for-restful-api-design.png · https://assets.bytebytego.com/diagrams/0137-cheat-sheet-for-api-design.png

## 6. GraphQL fundamentals & REST vs GraphQL

*Merges: `what-is-graphql.md`, `rest-api-vs-graphql.md`.*

**What it is.** GraphQL is a query language for APIs plus a runtime for executing those queries against a type system you define. Developed at Meta in 2012, public in 2015. It is not a strict REST replacement — it sits between client and backend services and can aggregate multiple REST requests into one query, organizing resources as a graph.

**How it works.** GraphQL supports **queries** (reads), **mutations** (data modifications), and **subscriptions** (real-time notifications on changes). Clients request exactly the fields they need in nested queries; the server returns an optimized payload with just those fields. The REST-vs-GraphQL diagram (`0036`, pixel-read) makes the round-trip difference concrete: REST needs `GET /users/123` then a second `GET /orders/456` (two round-trips across User Service and Order Service). GraphQL sends one `POST /graphql` with a nested `user(id 123){ name gender order{ product quantity price }}` and the GraphQL server fans out to both User and Order services, returning a single combined response.

**Architecture guidance.**
- **REST strengths:** standard HTTP CRUD, simple uniform contracts between services, straightforward caching. Downside: multiple round-trips to assemble related data.
- **GraphQL strengths:** single endpoint, precise field selection (no over/under-fetching on the wire), great for aggregating multiple sources and rapidly evolving frontends, strong type system reduces errors, good for complex microservices.
- **GraphQL costs:** increased complexity, "over-fetching by design" at the server, caching is harder than REST, and it shifts complexity to the client and can allow abusive queries if not safeguarded.
- **Decision cue:** GraphQL for complex/frequently-changing frontend needs; REST where simple, consistent contracts are preferred.

Diagrams: https://assets.bytebytego.com/diagrams/0055-what-is-graphql.png · https://assets.bytebytego.com/diagrams/0036-rest-vs-graphql.png

## 7. GraphQL adoption patterns (incl. LinkedIn case study)

*Merges: `graphql-adoption-patterns.md`, `how-does-graphql-work-in-the-real-world.md`.*

**What it is.** The evolution paths teams take with GraphQL, plus how LinkedIn runs it at scale. Teams typically start basic: one client querying one GraphQL server.

**How it works — four adoption patterns:**
- **Client-based GraphQL:** the client wraps existing APIs behind a single GraphQL endpoint. Improves developer experience, but the client still pays the performance cost of aggregating data.
- **GraphQL with BFFs:** a Backend-for-Frontends layer gives each client a dedicated BFF service; GraphQL is a natural fit for this client-focused intermediary. Better performance and DX, but you must build and maintain the BFFs.
- **Monolithic GraphQL:** multiple teams share one GraphQL server codebase used by several clients (or a single team owns an API accessed by many client teams).
- **GraphQL Federation:** consolidate multiple graphs into a supergraph. A Federated Gateway routes requests to downstream subgraph services, each owning part of the schema. Keeps data ownership with the domain team while avoiding duplicated effort.

**How it works — LinkedIn workflow (three parts):**
1. *Edit and test a query* (steps 1–2): client-side dev develops a query and tests against backend services.
2. *Register a query* (steps 3–4): dev commits the query and publishes it to a query registry.
3. *Use in production* (steps 5–9): the query is released with the client code; routing metadata bundled with each registered query is used at the traffic-routing tier to route requests to the correct service cluster; registered queries are cached at service runtime; the sample query hits the identity service first (members) then the organization service (company info).

Notably, **LinkedIn does not deploy a GraphQL gateway** — to (1) prevent an additional network hop and (2) avoid a single point of failure.

**Architecture guidance.** Match the pattern to org shape: single team/client → monolithic or client-based; per-client teams with distinct needs → BFFs; many domain teams with independent schemas → Federation. LinkedIn's choice shows a valid alternative to the standard gateway: a query registry + routing metadata avoids the gateway's hop and SPOF at the cost of a build-time registration workflow.

Diagrams: https://assets.bytebytego.com/diagrams/0208-graphql-adoption-patterns.png · https://assets.bytebytego.com/diagrams/0209-graphql-linkedin.jpeg

## 8. gRPC

*Merges: `what-is-grpc.md`, `how-does-grpc-work.md`.*

**What it is.** gRPC is a high-performance, open-source universal RPC framework from Google. RPC ("remote procedure call") lets remote services communicate as if calling a local function — useful across servers in a microservice architecture.

**How it works.** Key features: **Protocol Buffers** as the default IDL (proto files), making messages smaller/faster than JSON or XML; **HTTP/2** transport; **multi-language** support; **bi-directional streaming** for real-time apps (e.g. chat). End-to-end data flow (order service → payment service example):
- Step 1: a REST call is made from the client (body usually JSON).
- Steps 2–4: the order service (gRPC client) receives it, transforms it, and makes an RPC call; gRPC encodes the client stub into binary and hands it to the low-level transport.
- Step 5: gRPC sends packets over the network via HTTP/2 — binary encoding + network optimizations make it "5X faster than JSON."
- Steps 6–8: the payment service (gRPC server) receives, decodes, and invokes the server application.
- Steps 9–11: the result is returned, encoded, and sent to the transport layer.
- Steps 12–14: the order service receives, decodes, and returns the result to the client application.

**Architecture guidance.** Use gRPC for efficient internal service-to-service communication in microservices where you control both ends and want binary throughput, streaming, and strong contracts. It relies on Protobuf and HTTP/2, so it's less suited to browser-facing public APIs (where REST/GraphQL over plain HTTP are friendlier). The 5X-vs-JSON figure is the headline tradeoff driver.

Diagrams: https://assets.bytebytego.com/diagrams/0054-what-is-grpc.png · https://assets.bytebytego.com/diagrams/0210-grpc.png

## 9. API pagination techniques

**What it is.** Six techniques for returning large datasets in chunks to keep APIs performant.

**How it works.**
- **Offset-based** (`GET /orders?offset=0&limit=3`): simple to implement/understand; inefficient for large offsets (must scan and skip rows).
- **Cursor-based** (`GET /orders?cursor=xxx`): an encoded pointer to a specific record; efficient for large datasets (no scanning skipped records); slightly more complex.
- **Page-based** (`GET /items?page=2&size=3`): easy to use; same large-page performance issues as offset-based.
- **Keyset-based** (`GET /items?after_id=102&limit=3`): filters by an indexed key (often the PK); efficient and avoids large-offset problems; requires a unique indexed key and is more complex.
- **Time-based** (`GET /items?start_time=xxx&end_time=yyy`): paginate by timestamp; good for time-ordered data, won't miss newly added records; needs a reliable consistent timestamp.
- **Hybrid** (`GET /items?cursor=abc&start_time=xxx&end_time=yyy`): combines techniques (e.g. cursor + time) for best performance/flexibility on complex datasets; most complex to implement.

**Architecture guidance.** Default to offset/page-based only for small datasets or admin tables. For large or fast-growing datasets (feeds, logs) prefer cursor/keyset to avoid the deep-offset scan cost, and time-based when data is naturally time-ordered and you must not miss inserts. Hybrid when a single strategy can't satisfy both ordering and efficiency.

Diagram: https://assets.bytebytego.com/diagrams/0076-api-pagination-101.png

## 10. API security (defense-in-depth)

*Merges: `a-cheatsheet-to-build-secure-apis.md`, `top-12-tips-for-api-security.md`.*

**What it is.** A layered set of controls; an insecure API can compromise the whole application.

**How it works — cheatsheet controls:**
- **HTTPS** — encrypts data in transit, protects against MITM, ensures data isn't tampered with.
- **Rate limiting & throttling** — prevents DoS by limiting requests per IP/user; ensures fairness.
- **Input validation** — defends against injection and bad formats; validate headers, inputs, and payload.
- **Authentication & authorization** — don't use basic auth; use JWTs (random hard-to-guess secret, short expiration) for authN; use OAuth for authZ.
- **RBAC** — role-based access control gives granular per-role permissions and reduces unauthorized-action risk.
- **Monitoring** — detect issues/threats early (Kibana, CloudWatch, Datadog, Slack); never log sensitive data (credit cards, passwords, credentials).

**How it works — Top 12 tips (checklist):** Use HTTPS, OAuth2, WebAuthn, leveled API keys, authorization, rate limiting, API versioning, whitelisting, check OWASP API Security Risks, use an API gateway, error handling, input validation.

**Architecture guidance.** Treat these as compounding layers, not alternatives — HTTPS + authN/authZ + rate limiting + input validation + monitoring together. Concrete cues: JWT secrets must be high-entropy and tokens short-lived; centralize rate limiting/authN at an API gateway; keep the status-code and error-handling surface clean; scrub logs of secrets; measure yourself against the OWASP API Security list rather than an ad-hoc checklist.

Diagrams: https://assets.bytebytego.com/diagrams/0064-a-cheatsheet-to-build-secure-apis.png · https://assets.bytebytego.com/diagrams/0027-12-tips-for-api-security.png

## 11. Secure web API access — Token vs HMAC authentication

**What it is.** Two common ways to authenticate every API call so the caller is provably who they claim to be.

**How it works — Token-based:**
- Step 1: user enters password in client; client sends it to the Authentication Server.
- Step 2: Auth Server validates credentials and generates a token with an expiry time.
- Steps 3–4: client sends requests with the token in the HTTP header; valid until the token expires.

**How it works — HMAC-based:**
- Steps 1–2: server generates two keys — a public APP ID (public key) and an API Key (private key).
- Step 3: client generates an HMAC signature (hmac A) using a hash function (SHA256 or MD5) over a set of attributes. Per the diagram (`0325`), the signature-generation inputs are: public app ID, request URI, request content, HTTP method, request timestamp, and nonce (signed with the API/private key).
- Step 4: client sends the request with hmac A in the HTTP header.
- Step 5: server extracts the attributes and uses its stored API key to generate hmac B.
- Steps 6–7: server compares hmac A and hmac B; if they match, it returns the resource.

**Architecture guidance.** Token-based is simpler and fits interactive/user login flows; the token in the header is a bearer credential, so HTTPS + short expiry matter. HMAC binds each request to its contents (URI, method, body, timestamp, nonce) so it resists tampering and replay without transmitting the secret — better for server-to-server and machine clients. Timestamp + nonce are the replay-prevention mechanism.

Diagram: https://assets.bytebytego.com/diagrams/0325-secure-api.png

## 12. API signature / key generation cheat sheet

**What it is.** How to structure API keys, request signatures, and request parameters for a secured API (the `a-cheat-sheet-for-api-designs` guide; its "Security guidelines" prose just says "adhere to these" — the guideline list is pixel-read from diagram `0137`).

**How it works.**
- **API key generation:** generate one unique app ID per client, then generate different public/private key pairs per authorization scope (e.g. one read-only pair, one read-write pair). Diagram shows this as "Issue Multiple Pairs of Keys": read-only keys (Access Key ID + Secret Access Key) and read-write keys.
- **Signature generation:** verify authenticity and integrity using the secret key: collect parameters → create a string to sign → hash it (HMAC + SHA-256) with the secret key → send the request. Diagram inputs to the signature: App ID, Request URL, Request Content, HTTP Method, Timestamp, Nonce + Secret Access Key → Signature.
- **Request parameters to include:** authentication credentials, a timestamp (prevent replay), request-specific data (user IDs, transaction details, queries), and nonces (unique per request, prevent replay).
- **Security guidelines (from diagram `0137`):** use HTTPS; use nonce; validate timestamp and nonce and set an expiry time; add rate limit; set an IP allow-list; log API requests; encrypt sensitive data. Other guidelines: be careful with idempotency, use API versioning, define request/response format, standardize HTTP status codes.

**Architecture guidance.** Scope keys by permission (separate read vs write pairs) so a leaked read key can't mutate data. Always fold timestamp + nonce + expiry into the signature to kill replay attacks, and pair with an IP allow-list and rate limiting for machine clients.

Diagram: https://assets.bytebytego.com/diagrams/0137-cheat-sheet-for-api-design.png

## 13. API gateway — functions, request flow & use cases

*Merges: `api-gateway-101.md`, `what-does-api-gateway-do.md`, `top-3-api-gateway-use-cases.md`.*

**What it is.** A server that acts as the API front-end: it receives API requests, enforces throttling/security policies, passes requests to the backend, and returns results. A middleman between client and server that manages and optimizes API traffic.

**How it works — key functions:** request routing, load balancing, security (authN/authZ, encryption), rate limiting & throttling, API composition (combine multiple backend calls into one frontend response), caching.

**How it works — request flow (`what-does-api-gateway-do`):**
1. Client sends an HTTP request to the gateway.
2. Gateway parses and validates the request attributes.
3. Gateway performs allow-list / deny-list checks.
4. Gateway talks to an identity provider for authN/authZ.
5. Rate-limiting rules are applied; over-limit requests are rejected.
6–7. After basic checks pass, the gateway finds the relevant service by path matching.
8. Gateway transforms the request to the appropriate protocol and sends it to backend microservices.
9–12. Gateway handles errors, applies circuit-breaking for slow-to-recover faults, uses the ELK (Elasticsearch-Logstash-Kibana) stack for logging/monitoring, and sometimes caches data.

**How it works — top 3 strategic use cases:** build an ecosystem (users access a wider toolset; partners collaborate on integrations); build an API marketplace (host functionality, let developers/businesses innovate and sell APIs); provide compatibility across multiple platforms and complex architectures.

**Architecture guidance.** Use a gateway to centralize cross-cutting concerns (auth, rate limiting, routing, caching, circuit breaking, observability) instead of duplicating them in every service. The circuit-breaker at step 9–12 is the resilience cue: it isolates slow/failing backends. The marketplace/ecosystem use cases show the gateway is also a productization/monetization boundary, not just infrastructure.

Diagrams: https://assets.bytebytego.com/diagrams/0074-api-gateway-101.png · https://assets.bytebytego.com/diagrams/0072-what-does-api-gateway-do.png · https://assets.bytebytego.com/diagrams/0073-top-3-api-gateway-use-cases.png

## 14. Reverse proxy vs API gateway vs load balancer

**What it is.** Three middlebox roles that overlap but solve different problems.

**How it works.**
- **Reverse proxy** ("change identity"): fetches data on behalf of servers, keeping them hidden; shields sensitive websites from attacks and prying eyes.
- **API gateway** ("postman"): delivers requests to the right services; ideal for busy apps with many intercommunicating services.
- **Load balancer** ("traffic cop"): directs traffic evenly across servers to prevent bottlenecks; essential for high-traffic sites.

**Architecture guidance.** Choose a reverse proxy for stealth/protection, an API gateway for organized service-to-service routing + policy, and a load balancer for traffic distribution. They're not mutually exclusive — the source explicitly recommends using all three together as a "super team" for a safe, efficient architecture.

Diagram: https://assets.bytebytego.com/diagrams/0320-reverse-gateway-lb.png

## 15. Load balancer vs API gateway

**What it is.** The precise distinction between the two, since they overlap on "routing traffic."

**How it works.**
- **NLB (Network Load Balancer):** usually deployed *before* the API gateway; routes based on IP; does **not** parse HTTP requests (Layer 4).
- **ALB (Application Load Balancer):** routes based on HTTP header or URL, enabling richer routing rules (Layer 7).
- **API gateway:** operates more at the application level, with different responsibilities than the LB.

Two integration options:
- **Option a — ALB distributes requests among services:** each service implements its own rate limiting, authentication, etc. More flexible, but more work at the service level.
- **Option b — API gateway handles authN, rate limiting, caching, etc.:** less work at the service level, but less flexible than the ALB approach.

**Architecture guidance.** For simple, smaller-scale services, one load balancer is enough. Combine NLB (IP-level ingress) + ALB or API gateway for scalable, secure architectures. The a-vs-b tradeoff is centralization vs flexibility: gateway centralizes cross-cutting concerns (less per-service work), ALB-only pushes those concerns into each service (more flexible, more work).

Diagram: https://assets.bytebytego.com/diagrams/0252-lb-api-gateway.png

## 16. Load balancers — what, types & use cases

*Merges: `what-is-a-load-balancer.md`, `key-use-cases-for-load-balancers.md`, `load-balancer-realistic-use-cases-you-may-not-know.md`.*

**What it is.** A device or software application that distributes network/application traffic across multiple servers. Core jobs: distribute traffic, ensure availability/reliability, improve performance, scale applications.

**How it works — types:** hardware LBs (physical devices); software LBs (installed on standard hardware/VMs); cloud-based LBs (AWS ELB, Google Cloud Load Balancing, Azure Load Balancer); Layer 4 LBs (transport layer — forward by IP address and TCP/UDP ports); Layer 7 LBs (application layer); GSLB (Global Server Load Balancing — distributes across geographic locations for redundancy and global performance).

**How it works — use cases (top 6 + realistic set):** traffic distribution; high availability (reroute away from unhealthy servers); SSL termination (offload TLS encrypt/decrypt from backends); session persistence / user stickiness (keep a user's session on one server); scalability (horizontal scaling — add servers to the pool); health monitoring / instance health checks (remove failed servers). The "realistic" guide adds: failure handling, platform-specific routing (route mobile vs desktop to specialized backends), and cross-zone load balancing (spread across geographic/network zones for resilience).

**Architecture guidance.** Pick L4 for pure IP/port throughput and L7 when routing must inspect HTTP (headers, URL, device type). Use GSLB/cross-zone for multi-region resilience. SSL termination at the LB offloads backend CPU. Watch the tradeoff: session persistence/stickiness simplifies stateful apps but undermines even distribution — prefer stateless services where possible.

Diagrams: https://assets.bytebytego.com/diagrams/0261-what-is-a-load-balancer.png · https://assets.bytebytego.com/diagrams/0046-top-6-load-balancer-use-cases.png · https://assets.bytebytego.com/diagrams/0232-http-status-code-shouldnt-exist.png (note: the realistic-use-cases guide references this image, which appears mismatched to its content)

## 17. Proxy vs reverse proxy

**What it is.** Forward proxy vs reverse proxy — which side of the connection they protect.

**How it works.**
- **Forward proxy:** sits between user devices and the internet. Used to protect clients, avoid browsing restrictions, and block access to certain content.
- **Reverse proxy:** accepts a request from the client, forwards it to web servers, and returns the result as if it had processed the request itself. Used to protect servers, load-balance, cache static content, and encrypt/decrypt SSL.

**Architecture guidance.** Forward proxy = client-side control/anonymity (corporate egress, content filtering). Reverse proxy = server-side protection and offload (hide origin, TLS termination, static caching, LB). If you're shielding backends and offloading TLS/caching, that's a reverse proxy; if you're controlling outbound client access, that's a forward proxy.

Diagram: https://assets.bytebytego.com/diagrams/0196-forward-proxy-vs-reverse-proxy.png

## 18. API testing — 9 types

**What it is.** The distinct testing categories an API needs across its lifecycle.

**How it works.**
- **Smoke testing:** after development, validate the APIs work and nothing breaks.
- **Functional testing:** test plan from functional requirements; compare actual vs expected results.
- **Integration testing:** combine several API calls for end-to-end tests; verifies intra-service communication and data transmission.
- **Regression testing:** ensure bug fixes / new features don't break existing behavior.
- **Load testing:** simulate different loads to calculate application capacity.
- **Stress testing:** deliberately create high load to check the API still functions normally.
- **Security testing:** test against possible external threats.
- **UI testing:** test UI interactions with the APIs to ensure data displays properly.
- **Fuzz testing:** inject invalid/unexpected input to try to crash the API and surface vulnerabilities.

**Architecture guidance.** Sequence them: smoke → functional → integration for correctness; load/stress for capacity planning; security + fuzz for robustness against hostile input; regression continuously to guard existing behavior. Fuzz and security testing are the ones most often skipped and the ones that catch the expensive failures.

Diagram: https://assets.bytebytego.com/diagrams/0017-9-types-of-api-testing.png

## 19. The ultimate API learning roadmap

**What it is.** A staged curriculum of the topics every API developer should learn (10 stages).

**How it works.** (1) **Introduction to APIs** — protocols/tools; public, private, partner API types. (2) **API Terminologies** — HTTP versions, cookies, caching. (3) **API Styles** — REST, SOAP, GraphQL, gRPC, WebSockets. (4) **API Authentication** — Basic Auth, Token, JWT, OAuth, Session Auth. (5) **API Documentation** — Swagger, Postman, Redoc, DapperDox. (6) **API Features** — pagination, parameters, idempotency, versioning, HATEOAS, content negotiation. (7) **API Performance** — caching, rate limiting, load balancing, pagination, DB indexing, scaling, performance testing. (8) **API Gateways** — Amazon API Gateway, Azure API Services, Kong, Nginx. (9) **API Implementation Frameworks** — Node.js, Spring, Flask, Django, FastAPI. (10) **API Integration Patterns** — gateways, event-driven, webhook, polling, batch processing.

**Architecture guidance.** Useful as a skills-coverage map when evaluating a team or planning an API platform: the stages double as a checklist of concerns (auth, docs, features, performance, gateway, framework, integration patterns) that a production API program should have an answer for.

Diagram: https://assets.bytebytego.com/diagrams/0361-the-ultimate-api-learning-roadmap.png

## 20. Real-time transport: short/long polling, SSE, WebSocket

**What it is.** Four ways to get real-time updates from an HTTP server to a browser, given that an HTTP server cannot initiate a connection to a browser (the browser is always the initiator).

**How it works.** Two families:
- **Browser does the heavy lifting — short/long polling.** *Short polling:* the browser retries repeatedly until it gets the latest data. *Long polling:* the HTTP server holds the request open and doesn't return until new data arrives.
- **Server + browser cooperate — WebSocket / SSE.** After the connection is established, the server can push the latest data directly to the browser. *SSE* is uni-directional (browser can't send new requests over it). *WebSocket* is full-duplex (browser can keep sending requests).

**Architecture guidance.** Short polling is simplest but wasteful; long polling reduces empty round-trips but ties up connections. SSE fits one-way server→client streams (notifications, feeds) cheaply over plain HTTP. WebSocket fits truly bidirectional real-time (chat, collaborative editing). Pick the least-capable option that meets the need — full-duplex WebSocket only when you actually need client→server messaging on the same channel.

Diagram: https://assets.bytebytego.com/diagrams/0337-short-long-polling-sse-websocket.jpeg

## 21. Polling vs webhooks

**What it is.** Two patterns for consuming updates from an external service (e.g. payment processor, shipping vendor).

**How it works.**
- **Polling:** repeatedly check the external endpoint at fixed intervals ("Do you have something new?" even when there's nothing). Resource-intensive and inefficient; you only get updates when you ask, so you miss real-time info; but you have more control over when/how data is fetched.
- **Webhooks:** a built-in notification system. You create an endpoint on your server and register it as a callback with the external service; when something happens, the external service calls your endpoint with the data. Ideal for real-time — data is pushed as soon as it's available.

**Architecture guidance.** Webhooks for instant delivery and efficiency in high-throughput environments. Polling when infrastructure constraints prevent webhooks, or when you need explicit control over fetch timing. Key pitfall: webhooks risk missed notifications due to network issues, so build proper retry mechanisms.

Diagram: https://assets.bytebytego.com/diagrams/0057-pooling-vs-webhook.png

## 22. HTTP request methods

**What it is.** The nine common HTTP verbs and their idempotency semantics.

**How it works.**
- **GET** — retrieve a resource; idempotent (identical requests return the same result).
- **PUT** — update or create a resource; idempotent.
- **POST** — create new resources; **not** idempotent (two identical POSTs duplicate creation).
- **DELETE** — delete a resource; idempotent.
- **PATCH** — apply partial modifications to a resource.
- **HEAD** — like GET but without the response body.
- **CONNECT** — establish a tunnel to the server identified by the target resource.
- **OPTIONS** — describe the communication options for the target resource.
- **TRACE** — perform a message loop-back test along the path to the target.

**Architecture guidance.** Idempotency drives safe retries: GET/PUT/DELETE can be retried safely; POST needs an idempotency key (see §5) to avoid duplicate creation. HEAD for cheap existence/metadata checks; OPTIONS underpins CORS preflight. PATCH's partial semantics are the common source of team confusion (echoing §5's warning).

Diagram: https://assets.bytebytego.com/diagrams/0371-top-9-http-request-methods.png

## 23. HTTP status codes (including quirky ones)

*Merges: `http-status-code-you-should-know.md`, `5-http-status-codes-that-should-never-have-been-created.md`.*

**What it is.** The five HTTP status code categories, plus notable oddball codes.

**How it works — categories:** Informational (100–199), Success (200–299), Redirection (300–399), Client Error (400–499), Server Error (500–599).

**Quirky codes:** 451 Unavailable for Legal Reasons (access denied for legal issues); 218 "This is Fine" (meme-inspired, bypasses server error overrides); 420 Enhance Your Calm (Twitter's old rate-limit code, now 429); 530 Site Frozen (Pantheon, locked sites, often unpaid bills); 418 I'm a Teapot (April Fool's joke).

**Architecture guidance.** Keep your API's status-code surface small and standard (echoing §5's "limited number of status codes"). Use 429 (not the deprecated 420) for rate limiting; 451 has a legitimate legal-blocking use. Treat 418 and 218 as non-serious — don't build behavior on them.

Diagrams: https://assets.bytebytego.com/diagrams/0233-http-status-code.png · https://assets.bytebytego.com/diagrams/0232-http-status-code-shouldnt-exist.png

## 24. HTTP headers

**What it is.** Extra key-value metadata attached to HTTP requests and responses.

**How it works.** A **request header** carries extra info the client includes when making a request (what kind of data is being sent, who the caller is). A **response header** carries info from the server about the response (what type of data you're receiving, special instructions). Headers are central to client-server communication when building RESTful applications — you need them to send the right info and interpret responses correctly.

**Architecture guidance.** Headers are where content negotiation, auth (bearer tokens, HMAC signatures per §11/§12), caching directives, and rate-limit signaling live. Design them deliberately alongside paths and status codes — the source stresses that good API design is "not just URL path design" but equally about HTTP header fields.

Diagram: https://assets.bytebytego.com/diagrams/0231-http-header.png

## 25. HTTP/1 → HTTP/2 → HTTP/3 evolution (and why HTTP/2 is faster)

*Merges: `http1-http2-http3.md`, `what-makes-http2-faster-than-http1.md`.*

**What it is.** The evolution of the HTTP protocol and the mechanics behind HTTP/2's speed. Timeline: HTTP/1 (1996), HTTP/1.1 (1997), HTTP/2 (2015), HTTP/3 (2019).

**How it works.**
- **HTTP/1:** persistent connections, pipelining, headers; built on TCP; still widely used after 25+ years.
- **HTTP/2:** multiplexing, stream prioritization, server push, HPACK header compression; still on TCP.
- **HTTP/3:** uses Google's QUIC, built on **UDP** — moves away from TCP entirely.

**Why HTTP/2 is faster:** **Binary framing layer** (messages encoded to binary, split into smaller units called frames for efficient processing); **multiplexing** (interleave frames of multiple requests/responses over one TCP connection and reassemble on the other side); **stream prioritization** (weight requests so the server sends more frames for higher-priority streams); **server push** (send additional resources along with the requested page); **HPACK header compression** (shrink repeated headers to save bandwidth).

**Architecture guidance.** HTTP/2 is a near-free win for many small requests over one connection (multiplexing kills HTTP/1 head-of-line blocking at the app layer). But the source cautions HTTP/2 can still be slow in specific scenarios — test and tune. HTTP/3/QUIC over UDP further avoids TCP-level head-of-line blocking; consider it for lossy/mobile networks. gRPC (§8) rides on HTTP/2, so these gains carry into it.

Diagrams: https://assets.bytebytego.com/diagrams/0101-http-1-http-2-http-3.png · https://assets.bytebytego.com/diagrams/0421-why-http2-is-faster-than-http1.png

## 26. URL / URI / URN and URL components

*Merges: `url-uri-urn-do-you-know-the-differences.md`, `do-you-know-all-the-components-of-a-url.md`.*

**What it is.** The identifier hierarchy for web resources and the anatomy of a URL.

**How it works.**
- **URI** (Uniform Resource Identifier): identifies a logical or physical resource. URL and URN are both subtypes of URI. General form: `scheme:[//authority]path[?query][#fragment]`.
- **URL** (Uniform Resource Locator): the *address* of a unique resource; the key concept of HTTP; also usable with FTP, JDBC, etc.
- **URN** (Uniform Resource Name): *names* a resource using the `urn` scheme; cannot locate it. Composed of a namespace + namespace-specific string.
- **URL components:** protocol/scheme (http, https, ftp); domain name and port (separated by `.`); path to the resource (separated by `/`); parameters (start with `?`, key-value pairs like `a=b&c=d`); fragment/anchor (starts with `#`, bookmarks a section).

**Architecture guidance.** URL locates, URN names — use URNs when you need a persistent, location-independent identifier and URLs when you need something dereferenceable. Knowing the component boundaries matters for API design (query params for filtering/pagination per §5) and for correct parsing/encoding.

Diagrams: https://assets.bytebytego.com/diagrams/0401-url-uri-urn.png · https://assets.bytebytego.com/diagrams/0116-structure-of-url.png

## 27. Semantic versioning

**What it is.** SemVer — a versioning scheme conveying meaning about the changes in a release, using `MAJOR.MINOR.PATCH`.

**How it works.** **MAJOR** — incompatible API changes; **MINOR** — backward-compatible new functionality; **PATCH** — backward-compatible bug fixes. Example workflow: start `0.1.0` → first stable `1.0.0` → bug fix `1.0.1` → new backward-compatible feature `1.1.0` → breaking change `2.0.0`. Pre-releases: `1.0.0-alpha`, `1.0.0-beta`, `1.0.0-rc.1`. Build metadata: `1.0.0+20130313144700`.

**Architecture guidance.** SemVer is the contract behind API versioning (§5, §19): a MAJOR bump signals consumers must adapt, MINOR/PATCH are safe to adopt. Reflect MAJOR in the URL (`/v1/`, §5). Use pre-release tags to ship unstable builds without misleading consumers about stability.

Diagram: https://assets.bytebytego.com/diagrams/0415-what-do-version-numbers-mean.png

## 28. Networking fundamentals: ports, NAT, network types, routing policies, cast types

*Merges: `18-common-ports-worth-knowing.md`, `how-nat-made-the-growth-of-the-internet-possible.md`, `what-are-the-differences-between-wan-lan-pan-and-man.md`, `internet-traffic-routing-policies.md`, `unicast-vs-broadcast-vs-multicast-vs-anycast.md`.*

**What it is.** The networking substrate under APIs and web apps.

**How it works.**

*Common ports (18):* FTP 21/TCP, SSH 22/TCP, Telnet 23/TCP, SMTP 25/TCP, DNS 53/UDP+TCP, DHCP server 67/UDP, DHCP client 68/UDP, HTTP 80/TCP, POP3 110/TCP, NTP 123/UDP, NetBIOS 139/TCP, IMAP 143/TCP, HTTPS 443/TCP, SMB 445/TCP, Oracle DB 1521/TCP, MySQL 3306/TCP, RDP 3389/TCP, PostgreSQL 5432/TCP.

*NAT (Network Address Translation):* multiple devices share one router with a single public IP. (1) devices share the router; (2) a device sends a request containing its private IP; (3) NAT replaces the private IP with the router's public IP; (4) the modified request goes to the internet; (5) on the response, NAT looks up its record and swaps the public IP back to the correct private IP, delivering to the right device. Uses: conserves public IPv4 addresses (delayed IPv4 exhaustion), allows IP sharing, acts as a basic firewall (hides internal IPs), eases large-network management.

*Network types by scale:* **PAN** (personal, a few meters — Bluetooth headsets, device sync); **LAN** (home/office/building — shared printers/file servers, internet access); **MAN** (city/large campus — connect university campuses, city-wide internet, government offices); **WAN** (country/continent — the Internet itself, multinational branch offices, global data exchange).

*Internet traffic routing (DNS) policies:* **Simple** (all traffic to one endpoint); **Failover** (primary, auto-switch to secondary if primary is down); **Geolocation** (route by requester location for localized content); **Latency** (route to lowest-latency endpoint); **Multivalue Answer** (return multiple IPs, client picks — not a load-balancer replacement); **Weighted** (proportional distribution by assigned weights).

*Cast types:* **Unicast** (one sender, one receiver — HTTP, FTP, SMTP); **Broadcast** (one sender, all receivers — ARP, DHCP, NTP); **Multicast** (one sender to a specific group; specialized broadcast — IPTV, video conferencing); **Anycast** (one sender to the nearest of a group — DNS querying, CDNs).

**Architecture guidance.** Know ports for firewall/security-group rules (443 for HTTPS ingress, DB ports must not be public). NAT explains why servers behind it need reverse proxies/gateways for inbound traffic. Routing policies are your DNS-level HA and geo/latency levers (Failover for DR, Latency/Geolocation for global UX, Weighted for canary/blue-green). Anycast is why CDNs and DNS scale globally — the same IP resolves to the nearest node.

Diagrams: https://assets.bytebytego.com/diagrams/0030-18-common-ports-you-must-know.png · https://assets.bytebytego.com/diagrams/0231-http-header.png (NAT guide references this image, which appears mismatched to its NAT content) · https://assets.bytebytego.com/diagrams/0405-wan-lan-pan-man-explained.png · https://assets.bytebytego.com/diagrams/0106-internet-traffic-routing-policies.png · https://assets.bytebytego.com/diagrams/0125-unicast-vs-broadcast-vs-multicast-vs-anycast.png

## 29. Browser rendering pipeline

**What it is.** The steps a browser takes to turn HTML/CSS into pixels on screen.

**How it works.**
1. **Parse HTML → DOM tree.** On receiving HTML, the browser parses it into a Document Object Model tree.
2. **Parse CSS → CSSOM tree.** CSS files are loaded and parsed into the CSS Object Model.
3. **Combine DOM + CSSOM → Render Tree.** The render tree maps all DOM structures except invisible elements (`<head>`, `display:none;`) — a visual representation of the DOM.
4. **Layout.** Compute geometric info (position, size) for each render-tree element.
5. **Painting.** Transform the render tree into actual on-screen content; the browser computes absolute pixels.
6. **Display.** Send the absolute pixels to the GPU for display.

**Architecture guidance.** This pipeline is why render-blocking CSS and large DOMs hurt perceived performance: CSSOM must be built before the render tree, and layout/paint cost scales with tree size. Minimize/critical-path CSS and avoid deep DOMs to reach first paint faster. `display:none` elements are excluded from the render tree (no layout/paint cost) but remain in the DOM.

Diagram: https://assets.bytebytego.com/diagrams/0090-browser-render-page.jpg

## 30. Front-end languages: JavaScript & CSS

*Merges: `how-does-javascript-work.md`, `what-is-css-cascading-style-sheets.md`.*

**What it is.** The two core client-side languages: JavaScript (behavior) and CSS (presentation).

**How it works — JavaScript characteristics.** Interpreted (executed by the browser/JS engine, not precompiled — highly portable; modern engines like V8 use JIT to compile to machine code); functions are first-class citizens (stored in variables, passed as args, returned); dynamic/loosely typed (no ahead-of-time type declaration; types can change at runtime); supports asynchronous programming (background I/O with callbacks/promises); prototype-based OOP (inheritance via prototypes, not classes); automatic garbage collection (reclaims memory from unused objects, preventing leaks). TypeScript is a superset that adds type annotations — any valid JS is valid TS. Popular frameworks: React (flexible, large plugin ecosystem), Vue (clean, intuitive, responsive), Angular (strict specs for enterprise JS).

**How it works — CSS.** A markup language describing how page elements are rendered; separates structure (HTML) from style (CSS) so a color-scheme change is a single CSS edit. Rules are a **selector** (locates elements, e.g. `p`) plus **properties** (style declarations, e.g. `color: blue`). **Cascading** resolves conflicting rules: the browser picks the highest-weight rule, weight determined by selector type and source order. Layout modules **Flexbox** and **Grid** handle responsive/precise layouts (replacing table/float hacks). CSS3 adds animation (`@keyframes`, `transition`) without JavaScript. Responsive design adapts layout/style to different screen sizes.

**Architecture guidance.** JS's dynamic typing is flexible but error-prone at scale — adopt TypeScript for large codebases (superset, incremental). JS async model is what keeps the single-threaded browser responsive during I/O. On CSS, lean on the cascade + specificity rather than fighting it; use Flexbox/Grid over legacy float/table layouts; prefer CSS animations/transitions over JS where possible for GPU-accelerated, cheaper motion.

Diagrams: https://assets.bytebytego.com/diagrams/0241-javascript-js-explained.png · https://assets.bytebytego.com/diagrams/0408-what-is-css-cascading-style-sheets.png

---

## Sources

All 50 guide files from `/tmp/cats/api-web-development.txt`, mapped to sections above:

1. 10-essential-components-of-a-production-web-application.md → §1
2. 18-common-ports-worth-knowing.md → §28
3. 5-http-status-codes-that-should-never-have-been-created.md → §23
4. 8-tips-for-efficient-api-design.md → §5
5. a-cheat-sheet-for-api-designs.md → §5, §12
6. a-cheatsheet-on-comparing-api-architectural-styles.md → §3
7. a-cheatsheet-to-build-secure-apis.md → §10
8. api-gateway-101.md → §13
9. api-vs-sdk.md → §2
10. do-you-know-all-the-components-of-a-url.md → §26
11. explaining-9-types-of-api-testing.md → §18
12. graphql-adoption-patterns.md → §7
13. how-do-we-design-effective-and-safe-apis.md → §5
14. how-do-we-perform-pagination-in-api-design.md → §9
15. how-does-graphql-work-in-the-real-world.md → §7
16. how-does-grpc-work.md → §8
17. how-does-javascript-work.md → §30
18. how-does-rest-api-work.md → §4
19. how-does-the-browser-render-a-web-page.md → §29
20. how-nat-made-the-growth-of-the-internet-possible.md → §28
21. how-to-design-secure-web-api-access-for-your-website.md → §11
22. http-status-code-you-should-know.md → §23
23. http1-http2-http3.md → §25
24. important-things-about-http-headers-you-may-not-know.md → §24
25. internet-traffic-routing-policies.md → §28
26. key-use-cases-for-load-balancers.md → §16
27. load-balancer-realistic-use-cases-you-may-not-know.md → §16
28. polling-vs-webhooks.md → §21
29. proxy-vs-reverse-proxy.md → §17
30. rest-api-cheatsheet.md → §4
31. rest-api-vs-graphql.md → §6
32. reverse-proxy-vs-api-gateway-vs-load-balancer.md → §14
33. shortlong-polling-sse-websocket.md → §20
34. soap-vs-rest-vs-graphql-vs-rpc.md → §3
35. the-evolving-landscape-of-api-protocols-in-2023.md → §3
36. the-ultimate-api-learning-roadmap.md → §19
37. top-12-tips-for-api-security.md → §10
38. top-3-api-gateway-use-cases.md → §13
39. top-9-http-request-methods.md → §22
40. unicast-vs-broadcast-vs-multicast-vs-anycast.md → §28
41. url-uri-urn-do-you-know-the-differences.md → §26
42. what-are-the-differences-between-a-load-balancer-and-an-api-gateway.md → §15
43. what-are-the-differences-between-wan-lan-pan-and-man.md → §28
44. what-do-version-numbers-mean.md → §27
45. what-does-api-gateway-do.md → §13
46. what-is-a-load-balancer.md → §16
47. what-is-css-cascading-style-sheets.md → §30
48. what-is-graphql.md → §6
49. what-is-grpc.md → §8
50. what-makes-http2-faster-than-http1.md → §25

---

## Code First vs. API First  _(recovered from pre-migration README, Dec 2023 — dropped, no current guide)_

**What it is** — Two development-sequencing philosophies. Code-first: write the service code, then derive the API from it. API-first: design and agree the API contract *before* writing implementation code.

**How it works** — API-first establishes a contract between frontend and backend up front (e.g. Postman or OpenAPI). Requests/responses are mocked to validate the design before any code is written. Because the contract is fixed early, tests can be designed while code is developed — effectively TDD (Test Driven Design) applied to APIs.

**Architecture guidance** — Prefer API-first under microservices: it forces you to reason about system complexity and service boundaries before coding; gives decoupled functional teams a shared language; reduces late-lifecycle surprises; and improves software quality + developer productivity (devs focus on functional development instead of negotiating sudden contract changes).

Diagram (historical): `images/api_first.jpg`

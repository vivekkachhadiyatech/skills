# Notifications Microservice — API Design

## 1. Protocol choice

Two distinct consumers with different needs → two protocols, one service.

| Consumer | Traffic shape | Protocol | Why |
|---|---|---|---|
| Mobile app | Read-heavy fetch + near-real-time stream | **REST/JSON over HTTP** for CRUD, **SSE** for the live stream | REST is trivial for any mobile HTTP client, plays nicely with CDNs/gateways, easy to cache. For the stream, SSE (server-sent events) over plain HTTP beats WebSocket here: notifications are one-directional (server→client), SSE auto-reconnects with `Last-Event-ID`, and it rides the same HTTP/auth/proxy stack as the REST endpoints. No bidirectional traffic → no WebSocket. |
| 3 internal services | Server-to-server, "send this notification" | **gRPC** | Typed contract (`.proto`), codegen for callers, low latency, back-pressure, and internal-only so no browser/CDN concerns. If the callers are polyglot but you'd rather not run gRPC infra, a small internal REST endpoint is the acceptable fallback. |

**Why not one protocol for everything:**
- GraphQL: solves over/under-fetching we don't have (notifications are a flat, uniform list). Adds a resolver/schema layer for no payoff. Skip.
- WebSocket everywhere: bidirectional cost with no bidirectional need.
- gRPC to mobile: gRPC-web needs a proxy, tooling is heavier on mobile, and it buys nothing over REST for a simple list feed.

Net: **REST + SSE for mobile, gRPC (REST fallback) for internal.** Both fronted by one API gateway that terminates TLS and does auth.

## 2. Endpoints

### Mobile (REST/JSON, base `/v1`)

```
GET  /v1/notifications?cursor=<opaque>&limit=50&status=unread
        → paginated feed, newest-first. Cursor (keyset) pagination, not offset.
GET  /v1/notifications/{id}
POST /v1/notifications/{id}/read           → mark one read (idempotent)
POST /v1/notifications/read-all            → mark all read up to a cursor/timestamp
GET  /v1/notifications/unread-count        → cheap badge count, cacheable a few sec
DELETE /v1/notifications/{id}              → dismiss

GET  /v1/notifications/stream              → SSE. Streams new notifications.
        Client sends Last-Event-ID header on reconnect to resume.
        event: notification\n data: {json}\n id: <cursor>\n
```

Feed responds with `{ "items": [...], "next_cursor": "..." }`. `next_cursor: null` = end.

### Internal (gRPC — `notifications.v1.NotificationService`)

```proto
service NotificationService {
  rpc Send(SendRequest) returns (SendResponse);        // one recipient
  rpc SendBatch(SendBatchRequest) returns (SendBatchResponse);
}

message SendRequest {
  string idempotency_key = 1;   // caller-supplied, dedupes retries
  string user_id        = 2;
  string type           = 3;    // "order_shipped", etc.
  string title          = 4;
  string body           = 5;
  map<string,string> data = 6;  // deep-link payload
  Channel channel       = 7;    // IN_APP | PUSH | BOTH
}
```

`idempotency_key` is mandatory — server stores it (dedupe window ~24h) so a retried RPC never double-sends. This is the one non-negotiable correctness feature for server-to-server.

REST fallback if gRPC is off the table: `POST /internal/v1/notifications` with an `Idempotency-Key` header, same fields as JSON.

## 3. Versioning

- **URI-prefix versioning** (`/v1/...`) for REST and package-name versioning (`notifications.v1`) for gRPC. Explicit, visible in logs, trivial to route at the gateway.
- Additive changes (new optional field) are **not** a new version — only breaking changes bump to `/v2`. Run v1 and v2 side-by-side during migration; deprecate v1 with a `Sunset` header and a date.
- Skipped header/content-negotiation versioning: harder to see, harder to route, no upside for a service with two known consumer classes.

## 4. Auth

**One gateway terminates TLS and authenticates before anything hits the service.**

- **Mobile:** short-lived **JWT access token** (~15 min) from your existing auth/OIDC provider, refreshed via refresh token. Gateway validates signature + expiry; service reads `sub` (user_id) from the verified claims and scopes every query to that user. The SSE stream authenticates the same way — token in the initial request; on 401 the client refreshes and reconnects (SSE handles the reconnect).
- **Internal services:** **mTLS** between service and gateway/mesh (each caller has its own client cert) **plus** a service identity. mTLS gives you mutual auth and transport encryption; the cert CN / SPIFFE ID identifies which of the 3 callers it is for authz (e.g. only `billing` may send `payment_*` types). No user JWTs server-to-server.
- **Authorization:** users can only read/mutate their own notifications (enforced by `sub`). Internal callers are allowed by service identity + notification-type allowlist.

### One-glance summary

- Mobile: REST/JSON for CRUD + SSE for the live stream, JWT auth, `/v1` URI versioning, keyset-paginated feed.
- Internal (3 services): gRPC with mandatory idempotency keys and mTLS + service-identity authz; REST fallback if gRPC infra isn't wanted.

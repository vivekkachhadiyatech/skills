# Notifications Microservice — API Design

## 1. Protocol choice

Two consumer profiles with different needs → use the protocol that fits each, not one forced compromise.

| Consumer | Traffic shape | Protocol | Why |
|---|---|---|---|
| Mobile app | Read-heavy, needs live stream of new notifications | **REST/JSON over HTTP** for CRUD + **Server-Sent Events (SSE)** for the live stream | REST is the lowest-friction thing every mobile HTTP stack already speaks; SSE gives one-way server→client push over plain HTTP/2 with auto-reconnect and last-event-id resume built in. No custom framing, no extra client lib. |
| 3 internal services (server-to-server) | Fire notifications, low latency, typed contracts | **gRPC** | Internal callers benefit from typed schemas, codegen clients, streaming, and lower serialization overhead. Contracts are enforced by `.proto` at compile time. |

### Why not the alternatives
- **WebSocket instead of SSE for mobile:** WebSocket is bidirectional and heavier (custom protocol, load-balancer/proxy quirks, manual reconnect/heartbeat). The mobile need is *one-way* push (server → client). SSE covers it with less code and native browser/mobile reconnect. Adopt WebSocket only if the client later needs to push high-frequency data up the same channel — sending a "mark read" is a normal REST POST, not a reason for a socket.
- **Long-polling:** works, but wastes connections and adds latency vs SSE. SSE is strictly better where available. Keep long-poll only as a documented fallback for clients/proxies that choke on SSE.
- **GraphQL:** the read model here is a flat, well-known notification list — GraphQL's flexible-query value doesn't pay for its complexity. Skip.
- **gRPC to the mobile app:** gRPC-web needs a proxy and gives a worse mobile DX than plain REST. Not worth it for external clients.
- **REST for the internal callers too:** viable and simpler to operate, but you lose typed contracts and streaming. If the org has zero gRPC infra and doesn't want to run it, fall back to REST + OpenAPI for the internal side — the endpoint shapes below map 1:1. gRPC is the recommendation, REST is the acceptable downgrade.

**Summary:** REST (+ SSE) at the public edge for mobile, gRPC internally. One service, two front doors.

---

## 2. Endpoints

### Mobile (REST, base path `/v1`)

```
GET  /v1/notifications?cursor=&limit=&status=unread|all
     → paginated list, newest first. Cursor-based (opaque cursor), not offset.
     → { items: [...], next_cursor: "…" }

GET  /v1/notifications/{id}
     → single notification

POST /v1/notifications/read          body: { ids: [...] }        → bulk mark read
POST /v1/notifications/read-all                                   → mark all read
GET  /v1/notifications/unread-count   → { count: 123 }            → for the badge

DELETE /v1/notifications/{id}         → dismiss

GET  /v1/preferences                  → user notification prefs
PUT  /v1/preferences                  → update prefs
```

### Live stream (SSE)

```
GET /v1/notifications/stream
    Accept: text/event-stream
    Last-Event-ID: <id>        (client sends on reconnect to resume; server replays gap)

    → event: notification
      id: <notification_id>
      data: { ...notification... }

    → event: unread-count
      data: { count: 124 }

    Server sends a comment ": keepalive\n\n" every ~20s to hold the connection.
```
Mobile flow: on app open, `GET /v1/notifications` for the backlog, then open the SSE stream for new ones. `Last-Event-ID` closes the gap on reconnect so nothing is missed.

### Internal (gRPC)

```proto
service Notifications {
  // Called by the 3 internal services to emit a notification.
  rpc Send(SendRequest) returns (SendResponse);
  rpc SendBatch(SendBatchRequest) returns (SendBatchResponse);

  // Optional: internal read/query if a service needs to inspect delivery.
  rpc GetStatus(GetStatusRequest) returns (NotificationStatus);
}

message SendRequest {
  string user_id       = 1;
  string type          = 2;   // e.g. "order.shipped"
  string title         = 3;
  string body          = 4;
  map<string,string> data = 5;
  string dedup_key     = 6;   // idempotency: same key = no duplicate send
}
```
`dedup_key` makes `Send` idempotent — a retrying caller can't double-notify.

---

## 3. Versioning

- **REST:** version in the **URL path** (`/v1/…`). Simple, cache-friendly, obvious in logs and dashboards. Bump to `/v2` only on breaking changes; add fields backward-compatibly within `v1`.
- **gRPC:** version via the **proto package** (`notifications.v1`). Never renumber or reuse field tags; only add new optional fields. New major → `notifications.v2` service, run both during migration.
- **SSE:** rides the same `/v1` path. Add new `event:` types without breaking clients — unknown event types are ignored by clients, so this is naturally forward-compatible.

Rule: additive changes are free; removals/renames force a major bump.

---

## 4. Auth

### Mobile (REST + SSE)
- **OAuth2 / OIDC bearer JWT** in `Authorization: Bearer <token>`, issued by the org's existing identity provider. Short-lived access token (~15 min) + refresh token.
- SSE can't set custom headers in some clients — the browser/mobile SSE client *can* set `Authorization` on native fetch-based EventSource; where it can't, pass the access token as a short-lived query param on the stream URL over TLS. Validate the same JWT either way.
- Every request is scoped to the token's `sub` (user id). A user only ever sees their own notifications — enforced server-side, never trust a `user_id` from the client.

### Internal (gRPC)
- **mTLS** between services (each service has a client cert) — this is the primary trust boundary.
- Plus a **service identity token** (short-lived JWT from an internal issuer, or SPIFFE/workload identity) so the service can authorize *which* internal caller may send *which* notification types.
- Internal callers pass `user_id` explicitly (that's the point — they notify on a user's behalf); authorization is at the service level, not user level.

### Transport
- TLS everywhere. HTTP/2 for both the SSE stream (multiplexing) and gRPC.

---

## 5. What I'd defer (YAGNI)

- WebSocket, long-poll fallback, GraphQL — only if a concrete client need appears.
- Per-notification-type authz matrix on the internal side — start with "any authenticated internal service may send," tighten when a second team abuses it.
- A separate read-replica / fan-out infra — the SSE + cursor-paginated list is enough until traffic proves otherwise.

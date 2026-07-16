# Real-Time Notifications — Reference-Architecture Design Brief

## 1. Problem characterization

**Fan-out-bound**, mixed latency: one event must reach up to millions of recipients,
delivered **near-instantly to online clients** (hard real-time, WebSocket push) and
**store-and-forward to mobile/offline devices** (best-effort, seconds). Consistency is
**eventual** — a notification may arrive slightly late or out of order; it must not be
*lost* for an offline user, but it need not be strongly consistent or transactional.

The problem is really three sub-problems, each with a different proven analog:

| Sub-problem | Dominant axis | Latency |
|---|---|---|
| A. Real-time delivery to *online* users | fan-out, connection-bound | hard real-time |
| B. Delivery to *offline* / mobile users | store-and-forward | seconds |
| C. High-volume-event fan-in before fan-out | write-throughput | interval-bufferable |

Match on shape, not industry — a chat message and a notification are the same
online/offline fan-out problem.

---

## 2. Reference matches (closest shape, per sub-problem)

- **A — Online real-time delivery → Slack "Journey of a Message" + Chat App (HIW #9).**
  Persistent bidirectional WebSockets pushed from servers holding the subscriptions;
  **presence check gates online-WebSocket vs. offline-push** (HIW #9 is the exact
  online/offline branch we need). Slack adds the regional-edge and consistent-hashing
  structure for spreading connections.

- **B — Offline / mobile push → Push-notification system (HIW #5) + Netflix push messaging.**
  Per-device **registration token as routing key**, **store-and-forward queue** for
  offline devices, **one transport layer** abstracting APNs / FCM / Web Push. Netflix
  shows the same shape at 220M-device scale with **priority queues** ahead of dispatch.

- **C — Absorbing event spikes before fan-out → Disney Hotstar (5B emojis).**
  **Queue-buffer the write spike (Kafka) → interval-aggregate → lightweight pub/sub
  fan-out (MQTT).** Only needed if a single event triggers a huge synchronous fan-out
  or events arrive faster than we can process them (e.g. a broadcast to all users).

Redis pub/sub chat (HIW #1) is the *laziest* realtime option and the correct **starting
rung** for sub-problem A before Slack-scale machinery is justified.

---

## 3. Transferable patterns (the techniques we lift)

1. **Presence-gated dual delivery (HIW #9).** On each notification, check recipient
   presence: **online → WebSocket push; offline → enqueue for mobile push.** One branch,
   two channels. This is the core of the whole design.

2. **Per-device token as routing key + store-and-forward (HIW #5, Netflix).** Store
   `(user_id, device_token, platform, updated_at)`; **prune stale tokens by timestamp** —
   the token set grows unbounded and dead tokens waste FCM/APNs quota. Offline device →
   the push provider's own message store holds it until the device reconnects.

3. **One transport abstraction over APNs / FCM / Web Push (HIW #5).** App code emits a
   platform-neutral payload; a channel-adapter layer formats per platform. New platform =
   new adapter, no change upstream.

4. **Priority queues before dispatch (Netflix).** A transactional "your payment failed"
   notification must not sit behind a marketing blast. Separate high/low priority queues
   feeding the dispatcher.

5. **Buffer + interval-aggregate for spiky broadcasts (Hotstar).** For fan-outs to
   millions, don't push synchronously in the request path: **Kafka absorbs the spike →
   worker fans out → pub/sub (MQTT/Redis) delivers.** The aggregation interval is the
   latency-vs-cost knob (Hotstar used ~2s).

6. **Consistent hashing to spread WebSocket connections (Slack).** When one box can't
   hold all the connections, hash users → gateway servers so adding a box reshuffles
   minimally. Edge regions (Gateway + proxy) near users cut push latency.

---

## 4. Does NOT transfer (company-specific machinery — drop it)

- **Netflix Zuul Push (homegrown persistent-connection push infra).** Built for TVs,
  Roku, FireStick where no APNs/FCM exists. For phones + web, use **APNs/FCM + a plain
  WebSocket gateway** — do not build your own device-push backbone.
- **Slack's multi-region Gateway + Envoy edge topology and per-region control/edge split.**
  That's global-latency machinery for a worldwide install base. Single-region WebSocket
  gateway until real geographic latency data forces edge regions.
- **Hotstar's full Kafka + Spark-streaming + MQTT stack.** That's for billions of events
  in minutes during a live match. At normal notification volumes a single queue + workers
  + Redis pub/sub is plenty; add Kafka/Spark only when write spikes actually overwhelm.
- **Netflix's "event priority-based processing cluster" + Cassandra notification store at
  220M-device scale.** Take the *priority-queue idea*, not a dedicated Cassandra cluster.
- **Consistent-hashing connection sharding (Slack).** Not needed until one gateway box
  can't hold the live connections — skip until then.

---

## 5. Starting rung (simplest version that meets real scale) + upgrade path

Start here, climb only when a named ceiling is hit:

```
                     ┌──────────────┐
  event source ────► │ notif service│  writes notification row, then:
                     └──────┬───────┘
                            │ 1. presence lookup (Redis: is user's WS connected?)
              ┌─────────────┴─────────────┐
        online│                           │offline / mobile
              ▼                           ▼
   ┌────────────────────┐        ┌─────────────────────┐
   │ WebSocket gateway  │        │ push dispatcher      │
   │ (Redis pub/sub     │        │ (token repo + APNs/  │
   │  fan-out to WS)    │        │  FCM adapters)       │
   └────────────────────┘        └─────────────────────┘
```

**Concrete shapes / enforcers:**

- **Delivery state machine per (notification, recipient):**
  `PENDING → SENT_WS | QUEUED_PUSH → DELIVERED | FAILED`.
  A recipient is never in two live-delivery states at once — presence check picks exactly
  one edge out of `PENDING`.

- **Idempotency / no-duplicate-delivery.** Enforce with
  `UNIQUE(notification_id, recipient_id, channel)` on the delivery-attempt table; a retry
  that re-inserts hits the constraint instead of double-sending. `notification_id` is a
  sortable ULID (ordered + idempotent).

- **Token table:** `UNIQUE(user_id, device_token)`, column `updated_at`; a daily job
  prunes `WHERE updated_at < now() - 60d` and any token APNs/FCM reports as invalid.

- **Presence:** Redis key `presence:{user_id}` = set of gateway node ids the user's live
  sockets are on, with a TTL refreshed by heartbeat; absence of the key ⇒ treat as offline
  ⇒ route to push. (Presence is best-effort: a stale "online" just falls back to push on
  WS delivery failure.)

- **Offline durability invariant:** a notification enqueued for an offline user is only
  marked `DELIVERED` after the push provider ACKs (or the user later fetches it over the
  in-app API on reconnect). Until then it stays `QUEUED_PUSH` — it is never dropped.

**Rungs (Redis-first, per the case studies' own evolution):**

| Ceiling hit | Add |
|---|---|
| One process can't hold all WebSockets | Multiple gateway nodes + **Redis pub/sub** as the cross-node fan-out bus (HIW #1) |
| Redis pub/sub fan-out saturates / need durability + replay | **Kafka** ingest + worker pool (Hotstar rung C) |
| Broadcast-to-all-users floods the request path | Kafka buffer → **interval-aggregate** → MQTT/Redis fan-out (Hotstar) |
| Transactional notifs starve behind marketing blasts | **Priority queues** before the dispatcher (Netflix) |
| One gateway box can't hold connections | **Consistent-hash** users → gateway nodes (Slack) |
| Real cross-region WS latency measured | **Edge gateways** near users (Slack) |

**Guarantees we actually keep:** eventual consistency; at-least-once delivery per channel
(dedup constraint makes re-delivery a no-op); no *loss* for offline users (store-and-forward
holds until ACK/fetch); near-real-time (WS) for online, seconds (APNs/FCM) for offline.
No global ordering guarantee across a user's devices — add a sequencing service (HIW #9)
only if strict per-user order becomes a requirement.

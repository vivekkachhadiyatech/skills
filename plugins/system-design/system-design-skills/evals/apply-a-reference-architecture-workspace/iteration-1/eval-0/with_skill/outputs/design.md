# Real-Time Notifications — Reference-Architecture Design Brief

## 1. Problem characterization
**Fan-out-bound**, near-real-time (WebSocket/push, not batch), **eventual consistency** (a notification is not money; at-least-once delivery with client-side dedup is fine). One write event must fan out to up to millions of recipients across two delivery surfaces: an **in-app channel** (open sessions get a live push; offline sessions read on reconnect) and a **mobile push channel** (APNs/FCM). Two sub-problems with different axes:

- **Sub-problem A — fan-out + delivery of a single logical notification to N recipients** (throughput/fan-out-bound).
- **Sub-problem B — multi-channel routing** (in-app vs push vs future email/SMS), per-user preferences, offline handling (correctness/config-bound, low volume per message).

Match each on shape, not on "we're a notifications product."

## 2. Reference match
No single company row covers the whole thing. Three, composed:

| Sub-problem | Closest case study | Why it's the closest shape |
|---|---|---|
| B — multi-channel routing, preferences, offline | **Generic Push Notification System** (RWCS "Generic Push Notification System") + **FCM design** (HIW #5) | Exactly this problem: gateway → distribution → channel adapters, template + channel-preference repos, per-device token routing, store-and-forward for offline. This is the backbone. |
| B (priority/scale variant) | **Netflix push messaging** (RWCS Netflix) | Same backbone at 220M-device scale: priority-based event queues → Cassandra store → dispatch to FCM/APNs/own web-push. Take the *priority-queue* idea, not the machinery. |
| A — live fan-out to in-app clients | **Slack message journey** (RWCS Slack) for the mechanism; **Hotstar emojis** (RWCS Hotstar) for the extreme-write / aggregate variant | Slack is fan-out to N subscribers over persistent WebSockets with consistent-hashed routing + edge regions. Hotstar is the pattern when *inbound* write volume spikes (buffer + interval-aggregate) — only relevant if a single event triggers a write storm, not just a read fan-out. |

Primary blueprint = **Generic Push Notification System backbone** (gateway / distribution / channel adapters), with the **in-app channel adapter built as a Slack-style WebSocket fan-out**.

## 3. Transferable pattern (what to lift)

**3a. Three-stage backbone** (RWCS Generic Push Notification System; HIW #5):
```
Producers (any service) 
   → Notification Gateway   (ingest; single + batch modes)
   → Distribution service   (validate, render template, resolve channel prefs, schedule, dedup)
   → Router (message queue per channel)
   → Channel adapters       (in-app / mobile-push / [email/SMS later])
   → Tracking & analytics    (delivery metrics, feedback loop)
```
- **Externalize two repos**: `template_repo` (message formats) and `channel_preference_repo` (per-user opt-in/opt-out per channel). Distribution reads both; producers never hard-code channels. (RWCS Generic PN.)
- **Support single AND batch ingest** at the gateway — the fan-out-to-millions case is a *batch* submission (one logical event + a recipient set), not a million single calls. (RWCS Generic PN.)

**3b. Mobile-push adapter = thin FCM/APNs wrapper** (HIW #5):
- **Per-device token is the routing key.** Store tokens **with a timestamp; prune stale ones** — the token set grows unbounded otherwise (a real, named operational cost).
- **Store-and-forward for offline**: FCM/APNs already queue for offline devices — do NOT rebuild that. Your queue only holds work *up to* the FCM/APNs handoff.
- Abstract APNs vs FCM vs WebPush behind one adapter interface.

**3c. In-app adapter = Slack-style WebSocket fan-out** (RWCS Slack):
- Persistent **WebSocket** for online delivery; **presence gates the channel**: online session → live WebSocket push; no live session → the notification is already persisted, delivered on reconnect (+ mobile push fires regardless of in-app presence).
- **Consistent hashing** maps recipients (or topics) → connection servers, so millions of connections spread across servers with minimal reshuffle on scaling. (RWCS Slack.)
- **Edge/gateway servers near users** hold the WebSocket subscriptions; a central service owns fan-out routing. (RWCS Slack: GS+Envoy edge vs central control region.)

**3d. Priority queues** (RWCS Netflix): separate queues by priority so a marketing blast can't starve a security/2FA alert. Netflix runs event → priority-based queues → store → dispatch. Lift the *priority tiering*, not their cluster.

**3e. Write-spike buffering — CONDITIONAL** (RWCS Hotstar): only if one event triggers an inbound write storm (e.g. everyone reacts at once). Then: buffer in a queue → interval-aggregate (the interval is an explicit latency-vs-cost knob) → lightweight pub/sub fan-out. For "one server emits an event that fans out to many readers," you do NOT have a write storm — skip this until you measure one.

## 4. What does NOT transfer (company-specific machinery — drop it)

- **Netflix Zuul Push** (homegrown persistent-connection push for web/TV) — use a managed WebSocket layer / hosted service; don't build custom push infra.
- **Netflix's Cassandra notification store + priority-processing cluster** — that's 220M-device machinery. A single Postgres table (or Redis Stream) is your rung-1 store.
- **Slack's five distinct server types + multi-region edge + Envoy mesh** — that topology is for global low-latency chat at Slack scale. You need *one* WebSocket tier with consistent hashing; regions/Envoy come later, if ever.
- **Hotstar's Kafka + Spark + MQTT pipeline** — three heavy systems justified by billions of emojis in seconds. Skip entirely unless you have a measured inbound write storm.
- **Twitter Heavy Ranker / ranking funnel** — notifications aren't a ranked feed; no ranking model transfers.
- **Building your own APNs/FCM** — never. The platform push networks ARE the store-and-forward layer for mobile.

## 5. Your starting rung (simplest thing that works) + upgrade path

Start at the lowest rung each case study itself passed through. Concrete rung-1:

**Ingest / Gateway**
- One `POST /notifications` endpoint, two shapes:
  - single: `{ recipient_id, type, payload }`
  - batch/fan-out: `{ recipient_query | recipient_ids[], type, payload }`
- Enqueue to a durable queue. Rung-1 = **Redis Streams** or a Postgres-backed queue; upgrade to Kafka only when throughput proves it (Discord/Hotstar evolution — queue after replicas, not first).

**Distribution (worker pool consuming the queue)**
- Resolve recipient set → for each recipient, read `channel_preference_repo`, render via `template_repo`, write one row to `notifications`, then enqueue per-channel delivery jobs.
- **Fan-out strategy**: expand the recipient set *inside the worker*, not at ingest — one logical event = one batch job that the worker explodes. (Twitter's fan-out lesson: fan-out-on-write for most, but for a "celebrity" event to millions, fan-out lazily / in chunks so one event can't block the queue.)

**In-app channel**
- Rung-1: **Redis pub/sub** (HIW #1 "laziest realtime option") + a single WebSocket gateway process. Publish `channel:user:<id>`; the user's open socket(s) subscribe.
- Persist every in-app notification in Postgres so offline users get it on reconnect (`GET /notifications?since=cursor`).
- Upgrade path when connection count outgrows one box → consistent-hashed WebSocket tier (Slack rung), or a managed realtime service. `# ceiling: single WS gateway process; shard by consistent hashing when concurrent connections exceed one node.`

**Mobile-push channel**
- Thin adapter → **FCM (Android) + APNs (iOS)** directly. Store device tokens in `device_tokens(user_id, token, platform, updated_at)`; prune rows older than N days on token-refresh failure.
- FCM/APNs handle offline store-and-forward — you don't.

**Priority**
- Rung-1: two queues, `high` (2FA, security, mentions) and `normal` (everything else); workers drain `high` first. Add tiers when a real starvation incident shows up (Netflix rung).

**Data model (rung-1, one relational DB)**
```
notifications(id, recipient_id, type, payload_json, channel_state_json,
              created_at, read_at NULL)              -- source of truth, in-app history
device_tokens(user_id, token, platform, updated_at)   -- UNIQUE(token); prune stale
channel_prefs(user_id, channel, enabled)              -- UNIQUE(user_id, channel)
templates(type, channel, body_template, version)      -- UNIQUE(type, channel, version)
```

**Guarantees actually kept**
- **Delivery = at-least-once**, so notifications carry a stable `id`; client dedups on `id` (in-app) and APNs/FCM collapse by `collapse_id`/`tag`. No exactly-once — not worth it for notifications.
- **Ordering**: per-recipient best-effort by `created_at`; no global order (don't copy Slack's sequencing service — you don't need total order).
- **Consistency**: eventual. The `notifications` row is the source of truth; live push is a fast path that may miss (offline/dropped socket) and is backfilled on reconnect.

**Upgrade triggers (when the rung breaks, climb — not before):**
- Queue can't keep up / need replay & multiple consumers → Redis Streams → **Kafka**.
- One WebSocket node saturates on concurrent connections → **consistent-hashed WS tier** (Slack) or managed realtime.
- Measured inbound write storm on a single event → insert **Hotstar buffer + interval-aggregate** in front of that path only.
- Priority starvation incidents → **Netflix-style multi-tier priority queues**.
- Notification volume/history outgrows one Postgres → shard `notifications` by `recipient_id` (Figma evolution: replicas → partition → shard).

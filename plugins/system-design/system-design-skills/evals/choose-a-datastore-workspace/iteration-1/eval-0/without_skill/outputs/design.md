# Activity-Feed + Audit-Log Datastore Design

## Workload profile (the constraints that decide everything)

- **High write volume** — every user action produces an event. Write-heavy, not read-heavy.
- **Append-only** — events are immutable once written. No updates, no in-place mutation.
- **Primary query** — `by user_id + time range` (e.g. "show me this user's activity last 30 days").
- **Retention** — 1 year, then drop. Predictable, time-bounded lifecycle.
- **Occasional full-text search** on the `message` field — secondary, not the hot path.
- **Audit-log** — implies durability and tamper-resistance matter more than sub-ms latency.

## Recommendation (short version)

**One primary store: a wide-column / time-series-friendly store keyed by `user_id`, partitioned by time.**

- **Best fit: Cassandra / ScyllaDB** (or DynamoDB if you're on AWS and want managed).
- **Acceptable if you're already running it: PostgreSQL with monthly partitions** — good enough until write volume actually forces you off it. Don't adopt Cassandra speculatively.
- **Secondary, only for the full-text part: Elasticsearch/OpenSearch**, fed async — and only build it when someone actually searches. Until then, `ILIKE`/`tsvector` or a `LIKE` scan on a filtered partition covers "occasional."
- **No cache.** Append-only + time-range reads don't benefit from one (see below).

## Data model

Single event record:

```
event_id      (time-ordered UUID / ULID — sortable, no coordination needed)
user_id       (partition key)
timestamp     (clustering / sort key, descending)
action_type   (e.g. "login", "delete_user", "update_billing")
message       (human-readable text — the full-text target)
metadata      (JSON blob: ip, resource_id, before/after, etc.)
```

**Partition by `user_id`, cluster/sort by `timestamp DESC`.** This makes the primary query — one user's events in a time window — a single-partition contiguous read, which is the cheapest thing these stores do. No scatter-gather, no cross-node fan-out for the common case.

Time-order the `event_id` (ULID/UUIDv7) so it doubles as a natural sort and you never need a separate sequence generator.

## Consistency needs

- **Writes: durable, but eventual consistency is fine.** An activity event landing a few hundred ms late in a replica is harmless — nobody blocks on it. Prioritize write availability and throughput (AP side of CAP for the feed).
- **Audit rows must not be lost or altered.** Use `QUORUM` (or `LOCAL_QUORUM`) writes so an ack means a majority of replicas have it — that's the durability line an audit log needs. Reads can be `ONE`/eventual.
- **Append-only = no update conflicts.** The hardest consistency problems (concurrent mutation, read-modify-write) simply don't exist here. This is why a wide-column AP store is a clean fit and you don't need ACID transactions.
- Enforce immutability at the boundary: no UPDATE/DELETE paths in the service, write-once. If regulatory tamper-evidence is required, add a hash chain (each row includes hash of previous) — but only if actually required, not by default.

## Sharding / partitioning

- **Shard key = `user_id`** (hash-partitioned). Natural, high-cardinality, matches the read pattern, spreads write load evenly across the ring.
- **Watch for hot partitions**: a handful of hyperactive users (or system/service accounts) can create fat partitions. If that shows up, bucket the key as `user_id + time_bucket` (e.g. `user_id:2026-07`) so one user's year of events splits across partitions instead of piling into one unbounded row.
- **Retention is free**: with time-based partitions (or DynamoDB TTL / Cassandra TTL-on-write), the 1-year drop is a partition/TTL expiry, not a giant `DELETE ... WHERE timestamp <` scan. Set TTL = 1 year at write time and the store reclaims it for you.

## Replication

- **RF = 3** across availability zones. Standard durability floor for an audit log.
- `LOCAL_QUORUM` writes + reads keeps you consistent within a region without paying cross-region latency on every op.
- Multi-region only if compliance/DR requires it — async cross-region replication, accept eventual convergence. Don't build multi-region speculatively.

## Cache — no

Skip it. Reasons:

- Reads are **time-range scans**, not repeated point lookups of the same key — low cache hit rate.
- Data is **append-only and recent-heavy**; the store's own memtable/row cache already serves hot recent data.
- A cache adds an invalidation/coherence surface for ~zero benefit here.

Add one only if a specific dashboard hammers the exact same `(user_id, last 24h)` query at high QPS — then a short-TTL Redis entry on that one query. Measure first.

## Full-text search — separate store, async, deferred

`message` full-text is the one thing the primary store does poorly. But it's "occasional," so:

- **Don't put Elasticsearch on the write path.** Stream events to it async (CDC / dual-write via a queue). If the search index lags, the audit log is still complete and correct — search is a convenience view, not the source of truth.
- **Defer building it.** Until search volume is real, filter to the user's partition (already cheap) and do a substring/`tsvector` match there. That covers "occasional" without a second cluster to operate.
- When you do add it: index `message`, `action_type`, `user_id`, `timestamp`; keep only the retention window; ES is the query engine, the wide-column store stays the system of record.

## Object store — no

Events are small structured rows, not blobs. No object store needed. (If `metadata` ever carries large attachments, put the blob in S3 and store the S3 key in the row — but that's not in scope here.)

## Summary of the stack

| Concern | Choice |
|---|---|
| System of record | Wide-column (Cassandra/ScyllaDB) or Postgres-partitioned if already running it |
| Model | Partition by `user_id`, sort by `timestamp DESC`, TTL = 1yr |
| Consistency | Durable QUORUM writes, eventual reads; append-only, no ACID needed |
| Sharding | Hash on `user_id`; bucket by time if hot partitions appear |
| Replication | RF=3 across AZs, LOCAL_QUORUM |
| Cache | None (add per-query Redis only if a hot dashboard proves it) |
| Search | Elasticsearch, async-fed, built only when search demand is real |
| Object store | None |

**The lazy path:** if you already run Postgres, start with monthly-partitioned Postgres + `tsvector` and TTL-drop old partitions. It handles the full spec today. Move to Cassandra/Dynamo only when write throughput measurably outgrows a partitioned Postgres — not before.

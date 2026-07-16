# Datastore Decision: Activity Feed + Audit Log

## 0. Workload characterization (the eight inputs)

| Input | Value |
|---|---|
| Read/write ratio | **Write-heavy.** One append per user action; reads are occasional (admin browses a user's feed, auditor investigates). |
| Access pattern | Append (write). Read = **range scan by `user_id` + time window**, newest-first. Plus **occasional full-text search on `message`**. |
| Data size (assumed) | ~500 bytes/event. At 2,000 events/sec sustained → ~86M rows/day, ~2.6B rows/month, **~31B rows/year ≈ ~15 TB/year** before compression. (Recompute from your real event rate — this is the sizing knob.) |
| Latency p99 | Writes must not block user actions → **write p99 ≤ 20 ms** (and off the request path; see §3). Reads are admin-facing, **p99 ≤ 200 ms** is fine. |
| Consistency | **Append-only, no updates.** Audit log needs durability + integrity, not cross-row transactions. Read-after-write matters only for the actor viewing their own just-logged action. |
| Durability | Audit = compliance artifact. **Cannot silently lose writes.** No write-back caching. `fsync`/quorum-acked writes. |
| Multi-DC | Assume single region unless compliance says otherwise. Not a driver here. |
| Query complexity | **No joins, no transactions across events.** Each event is independent. `user_id` is denormalized onto every row. |

The dominant pattern is a **time-stamped, append-only firehose queried by (partition key = user_id, range = time)** — plus a bolt-on text search. That is the wide-column / time-series shape, not the relational shape.

## 1. Chosen stores

- **Primary (system of record): Apache Cassandra** (or ScyllaDB, drop-in, C++ rewrite, cheaper per node).
- **Secondary (search): Elasticsearch** — index over the `message` field only, source of truth stays in Cassandra.
- **Buffer (durability + backpressure): Kafka** in front of both writers.
- **No cache.** No object store. (Justified in §6.)

## 2. Why — mapped to the decision criteria

**Why not the default (Postgres)?** The skill's default is relational, and I start there and name the reason to leave: this is a **write-heavy append firehose**, ~15 TB/year, well past the §2 relational thresholds (>1 TB → distributed SQL territory) and past what one Postgres node absorbs at thousands of writes/sec sustained. §5 tiebreaker: write-heavy ingestion → **LSM engine**, not Postgres's B-tree (in-place updates + consistent read latency is exactly what we *don't* need). Per §2 the model is **wide-column (Cassandra) for denormalized, high-volume, append-only records** with a natural partition-by-key + range access. Postgres+TimescaleDB was the real contender — see §5.

**Why Cassandra specifically (model + engine, §2 + §6):**
- Wide-column matches "denormalized big-data, one partition per entity." Our entity is `user_id`.
- **LSM storage engine** = append-optimized writes (sequential SSTable flushes), which is the whole workload. We accept read amplification + compaction I/O spikes (§6) because reads are occasional and admin-facing.
- Data model — one table, partition key groups a user's events, clustering key orders them newest-first so the range scan is a single contiguous read:

```
CREATE TABLE activity_by_user (
    user_id       uuid,
    bucket        int,          -- day bucket: keeps partitions bounded (see §4)
    event_time    timeuuid,     -- clustering: time-ordered + unique
    action        text,
    message       text,
    metadata      map<text,text>,
    PRIMARY KEY ((user_id, bucket), event_time)
) WITH CLUSTERING ORDER BY (event_time DESC)
  AND default_time_to_live = 31536000;   -- 365 days, enforces 1-year retention
```

- **Retention is a DB mechanism, not a cron job:** `default_time_to_live = 31536000` (365 days in seconds) — Cassandra tombstones + compacts expired rows automatically. This is the enforcer for the "retained 1 year" requirement. Use **TWCS (TimeWindowCompactionStrategy)** so an entire day's SSTable is dropped whole on expiry instead of tombstone-scanning.

**Why the `(user_id, bucket)` composite partition key:** a raw `user_id` partition would grow unbounded for a heavy user (Cassandra partitions should stay under ~100 MB / low-millions of rows). Bucketing by day caps partition size and keeps the common query — "this user, last 24h/7d" — hitting one or a few partitions. Cross-bucket reads for a wide window fan out to N day-partitions, still bounded and sequential.

## 3. Write path — off the request path (durability without write-back)

User action → **produce to Kafka** (acked, replicated topic) → consumers write to Cassandra (`QUORUM`) and to Elasticsearch. Kafka is the durable buffer that:
- Takes writes off the user's request path (write p99 target met — user waits only for a Kafka ack, single-digit ms).
- Absorbs bursts so a compaction spike or ES backpressure never drops an audit record.
- Lets the ES indexer lag independently without affecting the source of truth.

This is **not** a write-back cache (the forbidden pattern) — Kafka is durably persisted and replicated before ack, so a crash before the DB write replays from the log. No audit record is acknowledged to the user until it's durable in Kafka.

## 4. Consistency contract

- **Model: BASE / eventual**, reasoned via **PACELC, not CAP.** No partition in normal operation; the everyday question is Else-Latency-vs-Consistency. We choose **EL → latency**: write at `QUORUM`, read at `QUORUM` (RF=3 → W2+R2 > 3 gives read-your-writes for the source of truth without paying full consistency cost). Audit events are independent immutable rows, so there are no cross-row invariants to protect — ACID buys us nothing here.
- **Isolation:** N/A in the relational sense — single-row inserts, no read-modify-write, no anomalies possible on append-only independent rows. (Lowest level that kills our anomalies = none needed; §11.)
- **Read-after-write:** the actor viewing their own just-logged action reads at `QUORUM` from Cassandra → sees it. **Elasticsearch is eventually consistent** (indexer lag, seconds); full-text search results may trail the write by a few seconds. That is acceptable for "occasional search," and ES is never read as source of truth (§ pitfall: don't treat ES as source of truth).
- **Integrity of the audit log:** append-only enforced by the write path (consumers only `INSERT`, never `UPDATE`/`DELETE`; TTL is the only deletion). Tamper-evidence, if compliance requires it, is a hash-chain in `metadata` (prev-event hash) — flagged, not built, until asked.

## 5. Scaling plan

- **Replication now:** RF=3 within region. This is for durability + availability, not read scaling. Cassandra shards natively.
- **Sharding (partitioning) is built-in, chosen from day one** — this is the one case the skill's "shard last" ladder is pre-decided by the model: Cassandra uses **consistent hashing** over the partition key (§16), giving even distribution and minimal data movement when nodes are added (which we will do as data grows ~15 TB/yr). No manual resharding.
- **Partition key = `(user_id, bucket)`** distributes evenly (hash of user_id) **and** keeps the common query single-partition (or a small bounded fan-out across day buckets). This satisfies the checklist item "sharding key keeps common queries single-shard."
- **Growth lever:** add nodes; consistent hashing rebalances a minimal slice. Capacity is linear in node count.

## 6. Rejected alternatives (one line each)

- **Plain PostgreSQL** — B-tree in-place engine wrong for a write firehose; single node won't hold ~15 TB/yr at thousands of writes/sec; you'd be forced to shard it manually (the tax the ladder warns against).
- **Postgres + TimescaleDB** — genuinely viable and simpler to operate if volume is actually ≤ ~1–2 TB/yr; hypertables + native compression + retention policies fit. Rejected only at the *assumed* 15 TB/yr write rate. **If your real event rate is an order of magnitude lower, pick this instead** — one system, SQL, `pg_search`/`tsvector` for the text search, no Cassandra/ES/Kafka sprawl. (The lazy answer if you fit under the threshold.)
- **MongoDB** — document store is the "large immutable records" pick, but our access is range-by-time + a text bolt-on; wide-column's partition+clustering model fits the query better and ingests writes cheaper at this volume. Only if multi-DC document needs appeared (§2).
- **A cache (Redis) in front** — pointless: reads are occasional and non-repeating (an auditor pulls an arbitrary user/window once), so hit rate is ~0. Caching helps hot, repeated, slowly-changing reads; this is the opposite (§6 of the skill). Skipped.
- **Object store (S3)** — events are small structured rows queried by key+range, not large immutable blobs on a non-latency-sensitive path. S3 can't range-query by user_id. Wrong tool (§23). (S3 is fine as a *cold archive* target after the 1-year TTL if compliance wants >1yr retention — flagged, not built.)
- **Elasticsearch as primary** — it's an index, not a source of truth for a compliance log; using it as system of record violates the pitfall and risks silent loss on reindex. It stays a secondary over the `message` field only.

## Summary of enforcers (what makes the design hold)

- 1-year retention → `default_time_to_live = 31536000` + TWCS (DB-enforced, not cron).
- Bounded partitions → composite key `(user_id, bucket)`, day buckets.
- No lost audit writes → Kafka durable-acked buffer before DB ack; consumers write `QUORUM`.
- Append-only → consumers only `INSERT`; TTL is the sole deletion path.
- Even distribution + single-shard reads → consistent hashing on `user_id`, clustering on `event_time DESC`.

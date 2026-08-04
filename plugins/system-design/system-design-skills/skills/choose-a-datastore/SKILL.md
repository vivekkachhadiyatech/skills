---
name: choose-a-datastore
description: 'Use when a user is choosing or selecting a database / datastore for a new service or feature and needs a decision made — not just a concept explained. Triggers on: "which DB should we use for X", picking a model (relational vs document vs key-value vs wide-column vs graph vs time-series), evaluating consistency needs (CAP/PACELC, ACID vs BASE), whether/how to shard, replication and read-replica strategy, or when a cache or object store is the right answer instead. Fires even for one sub-decision (e.g. "Postgres or Mongo for this?", "do we need to shard yet?", "which sharding scheme?"). Do NOT use for explaining a DB concept in the abstract (use database-and-storage), tuning an existing query, or writing a migration.'
---

# Choose a Datastore

## When to use / when not to

Use when: standing up a new service/feature and picking its primary store, adding a
secondary store (cache, search, analytics), or deciding replication/sharding topology.

Not for: concept lookup ("what is MVCC / consistent hashing") — read
`../knowledge/database-and-storage.md` directly. Not for tuning an existing DB (index,
`EXPLAIN`, connection pool) — that's the §14 performance cheatsheet, not a store choice.

Default answer before you start: **relational (PostgreSQL)**. Per §1 and §4, relational
"solves almost anything" and is the broadest fit; Postgres + extensions (Citus, TimescaleDB,
pgVector, PostGIS, pg_search) covers OLAP/HTAP, time-series, vector, geo, and full-text. Only
leave it when a criterion below forces you off. "When in doubt, use PostgreSQL."

## Inputs to gather first

Do not pick on one axis. iQIYI (§2, 500M+ MAU) branches on **four**: data size, p99 latency,
data-structure complexity, multi-DC. Gather all of:

- **Read/write ratio** — read-heavy vs write-heavy (drives B-tree vs LSM §6, replica vs shard §14/§17).
- **Access pattern** — point lookup by key, range scan, join/relational, text search, aggregate-over-time, similarity/vector, graph traversal.
- **Data size now + growth** — the iQIYI thresholds are 300GB / 1TB / 20GB / 160GB (§2).
- **Latency target (p99)** — iQIYI splits at ~5ms vs ~20ms (§2); RAM ~100ns, SSD ~100µs, DB write ~1ms (caching §16).
- **Consistency need** — strong/ACID vs read-after-write vs eventual/BASE (§10, §17, §18).
- **Durability need** — can you lose the last N seconds? (replication §17, object-store durability §23).
- **Multi-DC / geo distribution** — forces distributed SQL or specific NoSQL (§2).
- **Query complexity** — cross-entity joins & transactions, or independent records?

## Decision procedure

### 1. Characterize the workload
Write down the eight inputs above. If you can't answer read/write ratio, access pattern, size,
and latency, stop and measure — everything downstream keys off them.

### 2. Pick the DB model/type by access pattern (§1, §2)
Match the dominant access pattern (from §1 "Database types & models" / "Top 6 models" and §2):

- **Relational / OLTP with joins & transactions** → relational (default). Handles many-to-many + complex transactions.
- **JSON-ish documents, large immutable records** → document store (MongoDB). ("Large immutable data" is the most mis-picked → document.)
- **Simple high-speed key lookup** → key-value (Redis, DynamoDB).
- **Denormalized big-data analytics/reporting** → wide-column (Cassandra, BigTable). ("Denormalized reporting" is the other mis-pick → wide-column.)
- **Highly connected data, relationship traversal** → graph (Neo4j).
- **Time-stamped firehose, aggregate-by-time-and-tag** → time-series (§8: TSDB stores per `[measurement,tag,field]` TSM — don't force it into relational rows).
- **Full-text / relevance search** → Elasticsearch (caching §14; it's an index over data owned elsewhere, not source of truth).
- **Vector / similarity** → pgVector or a vector DB.
- **Complex analytical queries (OLAP)** → columnar warehouse (Redshift/BigQuery/ClickHouse), star/snowflake schema (§1).

### 3. Size it against the iQIYI selection trees (§2)
Use their concrete thresholds as starting heuristics.

*Relational:*
- < 300GB → MySQL/Postgres with cold backup.
- 300GB–1TB → MySQL/Postgres, no cold backup.
- \> 1TB → distributed SQL (TiDB) if you need strong scalability; MySQL proxy for weak; TokuDB if none.

*NoSQL (key-value), by size + p99:*
- < 20GB, p99 ~5ms → Redis primary-secondary (read/write split).
- 20–160GB, p99 ~5ms → Redis cluster (multi-structure) or Couchbase (simple KV).
- 160GB–1TB, p99 ~5ms → Couchbase (in-memory, high cost).
- \> 1TB, p99 ~20ms → TiKV (SSD-backed, cheap scale). In-memory buys latency at high cost; SSD-distributed KV trades latency for cheap scale past 1TB.
- Document + multi-DC needed → MongoDB.

### 4. Fix the consistency contract (§18 CAP/PACELC, §10 ACID vs BASE)
- Financial/OLTP correctness → **ACID**, strong consistency (§10).
- High-availability, tolerate temporary staleness → **BASE / eventual consistency** (§19 patterns: event-based, saga, CQRS).
- Do **not** justify the choice on CAP alone (§18) — CAP only forbids perfect C+A *during* a partition, which is rare. The real everyday question is **PACELC's latency-vs-consistency tradeoff when there's no partition.** Reason about that plus the workload traits from §2, not "AP vs CP".
- Set the isolation level to the lowest that kills the anomalies you can't tolerate (§11): Serializable (no anomalies, low concurrency) → Repeatable Read → Read Committed → Read Uncommitted.

### 5. Match the storage engine to read/write balance (§6 B-tree vs LSM)
- **Read-heavy, in-place updates, consistent read latency** → **B-tree** engine (Postgres, MySQL, MongoDB).
- **Write-heavy ingestion (metrics, logs, events, time-series)** → **LSM-tree** engine (Cassandra, RocksDB, ScyllaDB, Elasticsearch); accept read amplification + compaction I/O spikes.
- This is usually implied by step 2's choice, but it's the tiebreaker when two models fit.

### 6. Decide when a cache or object store is the *real* answer (not a new DB)
Before adding a database, check if the need is actually caching or blob storage:

- **Read-heavy, slowly-changing, hot data** → put **Redis** in front, don't switch DBs (caching §5, §10). Pick a strategy (cache-aside default; write-through for consistency; write-back only for throughput you can afford to lose) and jitter TTLs to avoid thunder herd (caching §2, §4). Use the right Redis structure (ZSet leaderboard, Bitmap presence, Hash object) rather than a new store.
- **Large unstructured/immutable blobs, media, backups, archives, data-lake** → **object store** (S3), not a DB row (§23). It's slow + API-accessed — never on a latency-sensitive path; erasure coding gives 11 nines at 50% overhead vs 200% for replication.
- See `../knowledge/caching-performance.md` for the full cache-layer decision (strategies, eviction, failure modes).

### 7. Add read replicas only for read scaling (§17)
- Read-heavy → replicas scale reads cheaply. Write-heavy → replicas don't help (that's sharding, step 8).
- Decide read-after-write up front: route latency-sensitive / post-write reads to the primary, or use a replica-caught-up check. Replication lag is the whole problem.
- App-level routing = less infra, more coupling; middleware = clean app + migration ease, but a new HA-critical hop.

### 8. Shard only as the last lever (§14, §15, §16)
Climb §14's ladder cheapest-first: **index → query tuning → connection pooling → caching → replication → sharding**. Most "slow DB" problems die before sharding. **Replication scales reads; sharding scales writes** — shard only when write volume / data size can't fit one node and replication+cache are exhausted.

Pick the sharding algorithm by rebalancing tolerance (§15/§16):
- **Range-based** — range-query-friendly, simple; risk of hotspots/uneven distribution.
- **Hash-based** (`hash(key) % N`) — even distribution; painful resharding (changing N remaps almost everything).
- **Consistent hashing** — minimal data movement on add/remove nodes (DynamoDB, Cassandra); cost is virtual-node management (§16).
- **Virtual-bucket** — two-level map, rebalance moves bucket→shard mappings without rehashing data.
- Choose a sharding key that distributes evenly **and** keeps common queries in one shard — cross-shard joins/transactions are the biggest ongoing tax.

### 9. Consider serverless / managed (§3)
- **Spiky, unpredictable, pay-per-use** load → serverless DB (Aurora Serverless): millisecond auto-scale, usage billing via compute/storage decoupling.
- **Steady high throughput** → provisioned is usually cheaper.
- Use the §3 cloud cheat sheet to map the chosen type to a managed service on your cloud (+ its OSS escape hatch to avoid lock-in).

## Checklist

- [ ] All eight inputs recorded (read/write, access pattern, size+growth, p99, consistency, durability, multi-DC, query complexity)?
- [ ] Started from relational/Postgres and named the specific reason to leave it?
- [ ] Model matched to the *dominant* access pattern, not one convenient query?
- [ ] Sized against the iQIYI thresholds (300GB/1TB/20GB/160GB, 5ms/20ms)?
- [ ] Consistency reasoned via PACELC (no-partition latency/consistency), not CAP "2 of 3"?
- [ ] Lowest isolation level that kills your intolerable anomalies?
- [ ] Engine (B-tree vs LSM) matches read/write balance?
- [ ] Verified the need isn't actually a cache or object store before adding a DB?
- [ ] Sharding is genuinely last (index/tune/pool/cache/replicate exhausted first)?
- [ ] Sharding key keeps common queries single-shard?

## Common pitfalls

- **Picking on CAP alone** (§18) — necessary, not sufficient. Use it to open the tradeoff, close it with PACELC + workload traits.
- **Confusing ACID-Consistency (invariants) with CAP-Consistency (read sees latest write)** (§10) — different things.
- **Forcing a time-series firehose into relational rows** (§8) — the per-tag/field TSM layout is the point.
- **Adding a new DB when a cache/object store fits** (§23, caching §5) — Redis in front or S3 for blobs, not a store swap.
- **Sharding too early** (§14/§15) — highest-complexity lever; cross-shard joins + resharding are permanent taxes.
- **Optimistic locking without retry logic** (§13) — that just surfaces failures to users.
- **Write-back cache for data you can't lose** (caching §2) — cache death before flush = data loss.
- **Not setting read-after-write strategy for replicas** (§17) — replication lag surprises users immediately after a write.
- **Treating Elasticsearch as source of truth** (caching §14) — it's a search index over data owned elsewhere.

## Deeper reference

- `../knowledge/database-and-storage.md` — §1 types/models, §2 **selection trees** (iQIYI thresholds), §6 **B-tree vs LSM**, §8 TSDB, §10 ACID, §11 isolation/MVCC, §13 locking, §14 scaling ladder, §15 **sharding**, §16 consistent hashing, §17 read replicas, §18 **CAP/PACELC**, §19 eventual consistency, §23 storage/object stores.
- `../knowledge/caching-performance.md` — §2 cache strategies, §3 eviction, §4 failure modes, §5 when-to-cache checklist, §10/§11 Redis vs Memcached, §16 latency numbers.

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output

Produce a short decision record:
1. **Chosen store(s)** — primary + any secondary (cache, search, object store).
2. **Why** — the deciding inputs (size, p99, access pattern, consistency) and which doc criterion drove each.
3. **Consistency contract** — ACID/BASE, isolation level, read-after-write strategy.
4. **Scaling plan** — replicas now? sharding trigger (data size / write volume) and chosen algorithm/key for later.
5. **Rejected alternatives** — one line each on why not (esp. why not plain Postgres).

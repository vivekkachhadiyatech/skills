# Database & Storage — Deep Dive

Architecture-decision reference distilled from 47 ByteByteGo system-design-101 guides covering database types, internals, scaling, sharding, replication, consistency, transactions/locking, storage systems, and messaging/streaming. Every claim is grounded in a source guide or its diagram; thin source guides get short sections.

## Concept index

24 concepts:

1. Database types & models
2. Choosing a database (decision trees)
3. Cloud & serverless databases
4. PostgreSQL as a universal database
5. Popular open-source databases
6. Database storage engines: B-Tree vs LSM-Tree
7. Database index data structures
8. Time-series databases (TSDB)
9. How a SQL statement executes
10. ACID transactions
11. Isolation levels & MVCC
12. Database locks
13. Pessimistic vs optimistic locking
14. Scaling strategies (overview) & performance cheatsheet
15. Sharding & partitioning
16. Consistent hashing
17. Read replicas & replication
18. CAP theorem
19. Eventual consistency patterns
20. Data management patterns (CQRS, cache-aside, event sourcing, etc.)
21. Change Data Capture (CDC)
22. Schema evolution & data migration (Avro)
23. Storage systems, object stores & erasure coding
24. Message queues & Kafka

---

## 1. Database types & models

Merged from: `types-of-databases.md`, `understanding-database-types.md`, `top-6-database-models.md`, `how-do-you-decide-which-type-of-database-to-use.md`.

**What it is.** The landscape of database families and the conceptual data models beneath them.

**How it works.** Two orthogonal lenses:

*Database types* (from `types-of-databases.md`):
- **Relational** — data in normalized tables; the default, "well-behaved" choice.
- **OLAP** — optimized for reporting and analytical queries.
- **NoSQL**, in four flavors:
  - **Graph DB** — relationships-first (social networks, who-knows-whom).
  - **Key-value store** — each item keyed for O(1)-style lookup.
  - **Document DB** — JSON-like documents instead of tables.
  - **Column DB** — columnar layout for fast analytical slicing.

*Data models* (from `top-6-database-models.md`) — the structural paradigms:
- **Flat** — single table, spreadsheet-like; can't model complex relationships.
- **Hierarchical** — tree; each record one parent, many children; struggles with many-to-many.
- **Relational** — Codd, 1970; tables/rows/columns, keys + normalization, SQL; handles many-to-many and complex transactions; most widely used.
- **Star schema** — data-warehouse/OLAP model; central fact table + surrounding dimension tables; minimizes joins for fast analytical reads.
- **Snowflake** — star schema with normalized dimension tables; more joins but better storage efficiency and integrity.
- **Network** — graph; records have multiple parents and children; handles many-to-many.

`how-do-you-decide-which-type-of-database-to-use.md` adds a one-line-per-type usage summary: relational solves almost anything; in-memory stores for speed on limited data; time-series for time-stamped data; graph for complex relationships between unstructured objects; document stores for large immutable data; wide-column for big-data/analytics/reporting on denormalized data.

`understanding-database-types.md` is a thin index guide: it frames the exercise (compare key characteristics, popular options, and use cases per type) but carries its detail entirely in its diagram.

**Architecture guidance.**
- Start relational unless a specific characteristic forces otherwise — it is the broadest fit.
- Match the model to the access pattern: star/snowflake for warehousing, graph for relationship traversal, key-value/document for simple high-speed lookups, wide-column for denormalized analytics.
- "Large immutable data" → document store; "denormalized reporting" → wide-column; these are the two most commonly mis-picked.

Diagrams: https://assets.bytebytego.com/diagrams/0097-dbtypes.png · https://assets.bytebytego.com/diagrams/0369-top-6-database-models.png · https://assets.bytebytego.com/diagrams/0160-database-types.jpg · https://assets.bytebytego.com/diagrams/0394-understanding-database-types.png

---

## 2. Choosing a database (decision trees)

Merged from: `how-to-choose-the-right-database.md`, `iqiyi-database-selection-trees.md`.

**What it is.** Workload-driven database selection, plus a real production decision tree with concrete thresholds.

**How it works.**
`how-to-choose-the-right-database.md` classifies by workload:
- **OLTP** — transactional systems needing strong consistency.
- **OLAP** — complex queries and data analysis.
- **Full-text search** — fast, flexible text search.
- **Document stores** — JSON-like storage and querying.
- **Key-value stores** — high-speed, simple data models.
- **Graph** — highly connected data.
- **Embeddings** — vector representations (similarity search).
- **Geospatial** — location-based data and queries.

`iqiyi-database-selection-trees.md` is iQIYI's real selection tree (500M+ MAU). **Detail from the diagram:**

*Relational tree:*
- Data size < 1TB? → YES → data size < 300GB? → YES = **MySQL (with cold backup)**; NO = **MySQL (no cold backup)**.
- Data size < 1TB? → NO → branch on scalability need: NO = **TokuDB**; Weak = **MySQL proxy**; Strong = **TiDB** (HTAP distributed DB).

*NoSQL tree:*
- Want a document DB (supports multi-DC deployment)? → YES = **MongoDB**.
- Else branch on data size + p99 latency:
  - < 20GB, p99 ~5ms → **Redis primary-secondary** (separates reads/writes).
  - 20–160GB, p99 ~5ms → branch on data structure: multiple structures + multi-DC needed → **Smooth Jedis**; multiple structures, no multi-DC → **Redis cluster**; simple key-value → **Couchbase**.
  - 160GB–1TB, p99 ~5ms → **Couchbase** (scalable, pure in-memory, high cost).
  - > 1TB, p99 ~20ms → **TiKV** (scalable, SSD storage, low cost).

Their full stack: MySQL, Redis, TiDB, Couchbase, TokuDB, Hive/Impala, MongoDB, HiGraph, TiKV.

**Architecture guidance.**
- Don't pick on a single axis. iQIYI branches on **data size, p99 latency, data-structure complexity, and multi-DC needs** — replicate that discipline.
- The 1TB / 300GB / 20GB / 160GB thresholds and the ~5ms vs ~20ms latency splits are concrete starting heuristics for sizing an OLTP/NoSQL choice.
- In-memory (Redis/Couchbase) buys latency at high cost; SSD-backed distributed KV (TiKV) trades latency for cheap scale past 1TB.

Diagrams: https://assets.bytebytego.com/diagrams/0227-how-to-choose-the-right-database.png · https://assets.bytebytego.com/diagrams/0215-how-to-choose-db.png

---

## 3. Cloud & serverless databases

Merged from: `cloud-database-cheat-sheet.md`, `what-is-serverless-db.md`.

**What it is.** Mapping of database *type* to managed cloud service, and the serverless auto-scaling model.

**How it works.**
`cloud-database-cheat-sheet.md` — **detail from the diagram**, a matrix of DB type × provider (Structured / Semi-structured / Unstructured):
- **Relational** — AWS RDS · Azure SQL Database · GCP Cloud SQL · OSS Oracle/MySQL/PostgreSQL/SQL Server.
- **Columnar** — Redshift · Synapse Analytics · BigQuery · Snowflake/ClickHouse.
- **Key-Value** — DynamoDB · Cosmos DB · BigTable · Redis.
- **In-Memory** — ElastiCache · Azure Cache for Redis · Memorystore · Redis/Memcached.
- **Wide Column** — Keyspaces · Cosmos DB · BigTable · Cassandra/Scylla.
- **Time Series** — Timestream · Time Series Insights · BigTable · Influx/OpenTSDB.
- **Immutable Ledger** — Quantum Ledger DB · Confidential Ledger · BigQuery · Hyper Ledger Fabric.
- **Geospatial** — Keyspaces · Cosmos DB · BigTable · PostGIS/Geomesa.
- **Graph** — Neptune · Cosmos DB · CloudSpanner · OrientDB/Dgraph.
- **Document** — DocumentDB · Cosmos DB · Firestore · MongoDB/Couchbase.
- **Text Search** — OpenSearch · Cognitive Search · CloudSearch · Elasticsearch/Elassandra.
- **Blob** — S3 · Blob Storage · Cloud Storage · Ceph/OpenIO.

(The guide itself warns Google's use-case docs are limited, so GCP entries may be inexact.)

`what-is-serverless-db.md` — Amazon Aurora Serverless as the exemplar:
- Auto-scales capacity up/down on demand (e.g., an e-commerce site scales for a promotion in milliseconds); can start up and shut down automatically, unlike provisioned instances that must be pre-provisioned and administered.
- Decouples the compute layer from the storage layer, enabling more precise (usage-based) billing.
- Can mix provisioned and serverless instances — existing provisioned DBs can join the serverless pool.

**Architecture guidance.**
- Use the cheat sheet to translate "I need a wide-column store" into the concrete managed service on your cloud, plus its OSS escape hatch (portability / avoiding lock-in).
- Serverless DB fits spiky/unpredictable load and pay-per-use economics; the compute/storage decoupling is what makes both the millisecond scaling and precise billing possible. Steady high-throughput workloads may be cheaper on provisioned.

Diagrams: https://assets.bytebytego.com/diagrams/0146-cloud-dbs2.png · https://assets.bytebytego.com/diagrams/0329-serverlessdb.jpeg

---

## 4. PostgreSQL as a universal database

Merged from: `is-postgresql-eating-the-database-world.md`, `why-is-postgresql-voted-as-the-most-loved-database-by-stackoverflow-2022-developer-survey.md`.

**What it is.** The thesis that PostgreSQL + extensions can cover nearly every workload — "when in doubt, use PostgreSQL."

**How it works.** Extension ecosystem mapping to workloads:
- **OLTP** — native CRUD.
- **OLAP / HTAP** — Hydra, Citus, pg_analytics; PostgreSQL's HTAP architecture handles transactional and analytical in one engine.
- **Time-series** — TimescaleDB / PipelineDB (high-performance time-series aggregation for real-time reporting).
- **Machine learning / vectors** — pgVector, PostgresML (vector similarity search).
- **Geospatial** — PostGIS (geographic objects, location queries in SQL).
- **Full-text search** — pgroonga, ParadeDB, ZomboDB.
- **Federated queries** — Foreign Data Wrappers (FDW) integrate MongoDB, MySQL, Redis, Oracle, SQLite, Parquet, etc.
- **Graph** — Apache AGE, EdgeDB; pg_graphql adds GraphQL.
- **Distributed tables** — Citus distributes data and queries across nodes.
- **Derived/compatible databases** — DuckDB, FerretDB, CockroachDB, AlloyDB, YugabyteDB, Supabase speak or build on PostgreSQL.

**Architecture guidance.**
- Consolidating on PostgreSQL reduces operational surface (one engine, one skill set) versus a polyglot-persistence sprawl.
- Extensions cover most needs, but a purpose-built engine (dedicated TSDB, search cluster, graph DB) can still win at extreme scale/throughput — the guides make a versatility claim, not an "always fastest" claim.

Diagrams: https://assets.bytebytego.com/diagrams/0237-is-postgresql-eating-the-database-world.png · https://assets.bytebytego.com/diagrams/0303-postgres.png

---

## 5. Popular open-source databases

From: `top-10-most-popular-open-source-databases.md`.

**What it is.** A ranked awareness list (adoption, industry impact, community awareness), thin guide.

**How it works.** Top 10: MySQL, PostgreSQL, MariaDB, Apache Cassandra, Neo4j, SQLite, CockroachDB, Redis, MongoDB, Couchbase.

**Architecture guidance.** Spans the families above — relational (MySQL/PostgreSQL/MariaDB/SQLite), distributed SQL (CockroachDB), wide-column (Cassandra), graph (Neo4j), key-value/cache (Redis), document (MongoDB/Couchbase). Use as a shortlist of battle-tested, hire-able-for options per family.

Diagram: https://assets.bytebytego.com/diagrams/0282-top-10-most-popular-open-source-databases.png

---

## 6. Database storage engines: B-Tree vs LSM-Tree

From: `b-tree-vs.md`.

**What it is.** The two dominant on-disk index/storage engine designs and their read/write tradeoff.

**How it works.**
- **B-Tree** — the most widely used index in relational databases. Storage unit is a "page"; a lookup traces down the range of keys until the value is found. Updates happen in place. **Detail from the diagram:** a multi-level tree (Level 0 root → Level 1 → Level 2) where each node holds sorted `key: ref` pointers narrowing the search range; used by Oracle, MySQL, PostgreSQL, MongoDB, Azure Cosmos DB, Timescale.
- **LSM-Tree (Log-Structured Merge Tree)** — used by many NoSQL databases (Cassandra, LevelDB, RocksDB). Maintains key-value pairs persisted via **SSTables** (Sorted String Tables, keys sorted). **Detail from the diagram:** in-memory sorted Level 0 segments are periodically **merged** ("compaction") into sorted Level 1 segments on disk; used by Elasticsearch, Cassandra, SingleStore, ScyllaDB, RocksDB, InfluxDB.

The core difference:
- **B-Tree → faster reads.**
- **LSM-Tree → faster writes** (append-oriented, sequential writes; compaction defers the reorganization cost).

**Architecture guidance.**
- Read-heavy, consistent latency, in-place updates → B-Tree engine.
- Write-heavy ingestion (metrics, logs, event streams, time-series) → LSM-Tree engine; accept read amplification and background compaction I/O.
- Pitfall: LSM compaction consumes I/O and can cause latency spikes; B-Trees can suffer write amplification and page fragmentation under heavy random writes.

Diagram: https://assets.bytebytego.com/diagrams/0091-btree-lsm.png

---

## 7. Database index data structures

From: `8-data-structures-that-power-your-databases.md`.

**What it is.** The catalog of index structures underneath databases; the right one depends on data format, in-memory vs on-disk, and read- vs write-heaviness.

**How it works.** Popular structures:
- **Skiplist** — common in-memory index; used in Redis.
- **Hash index** — very common "Map"/collection implementation.
- **SSTable** — immutable on-disk "Map".
- **LSM tree** — Skiplist + SSTable; high write throughput.
- **B-tree** — disk-based; consistent read/write performance.
- **Inverted index** — document indexing; used in Lucene.
- **Suffix tree** — string pattern search.
- **R-tree** — multi-dimensional search (e.g., nearest neighbor).

**Architecture guidance.**
- In-memory + ordered → skiplist; exact-match lookups → hash index; write-heavy on disk → LSM/SSTable; balanced disk workload → B-tree; text search → inverted index; substring/pattern → suffix tree; geo/multi-dimensional → R-tree.
- This is the "why" behind engine choices in §6 and §8 — index structure is the primary driver of a database's read/write profile.

Diagram: https://assets.bytebytego.com/diagrams/0181-eight-ds-db.jpg

---

## 8. Time-series databases (TSDB)

From: `time-series-db-tsdb-in-20-lines.md`.

**What it is.** A database optimized for time-stamped data, physically stored very differently from what its relational-looking API suggests.

**How it works.** **Detail from the diagram:** a single logical "weather" table (columns Timestamp, Location tag, Wind Speed, Temperature) is *actually* stored as **4 separate TSMs (Time-Structured Merge Trees)**, one per `[Measurement, Tag, Field Name]` combination — e.g., `Weather, Location=New York, Wind Speed`; `Weather, Location=New York, Temperature`; and the two London equivalents. Each TSM holds just `(timestamp, value)` pairs. This physical split by tag+field is what enables fast aggregation and analysis by time and tag.

Typical uses: trades/market data, server metrics, application performance monitoring, network data, sensor data, events, click streams.

**Architecture guidance.**
- Reach for a TSDB when the dominant query is "aggregate this metric over this time window, filtered by these tags." The tag-partitioned physical layout makes those scans cheap.
- Don't force time-series firehoses into a row-oriented relational table — the per-tag/per-field TSM layout is the whole point.

Diagram: https://assets.bytebytego.com/diagrams/0364-time-series-db-tsdb-in-20-lines.jpeg

---

## 9. How a SQL statement executes

From: `how-is-a-sql-statement-executed-in-the-database.md`.

**What it is.** The internal pipeline a SQL statement travels through inside a database (common design; specifics vary by engine).

**How it works.**
1. **Transport layer** — statement arrives over a transport protocol (e.g., TCP).
2. **Command parser** — syntactic + semantic analysis; produces a query tree.
3. **Optimizer** — turns the query tree into an execution plan.
4. **Executor** — runs the plan, retrieving data.
5. **Access methods** — the data-fetching logic against the storage engine.
6. **Buffer manager** (read-only path) — if it's a SELECT, the buffer manager looks for data in cache or data files.
7. **Transaction manager** (UPDATE/INSERT path) — writes go here.
8. **Lock manager** — holds data in lock mode during the transaction, guaranteeing ACID properties.

**Architecture guidance.**
- The read path (buffer manager) and write path (transaction manager → lock manager) diverge after access methods — this is why `EXPLAIN` (the optimizer's plan) is the first tool for read tuning, while lock/isolation config governs write concurrency.
- Understanding the optimizer stage explains why query rewrites and index availability change plans and latency dramatically.

Diagram: https://assets.bytebytego.com/diagrams/0340-sql-execution-order-in-db.jpeg

---

## 10. ACID transactions

From: `what-does-acid-mean.md`.

**What it is.** The four guarantees of a database transaction.

**How it works.**
- **Atomicity** — all writes execute at once, indivisibly; on fault, all writes roll back. "All or nothing."
- **Consistency** — *note: different from CAP's consistency* — here it means preserving database invariants; every write must be valid per all defined rules, keeping the DB in a good state.
- **Isolation** — concurrent transactions are isolated from each other; strictest is serializability (each transaction acts as if alone), which is hard to implement, so weaker levels are commonly used (see §11).
- **Durability** — committed data survives system failure; in a distributed system, this means replication to other nodes.

**Architecture guidance.**
- ACID is the baseline expectation for OLTP/financial systems. Note the deliberate relaxation points: Isolation is routinely traded down for concurrency (§11), and Durability in distributed systems depends on replication config (see Kafka §24, replicas §17).
- Don't conflate ACID-Consistency (invariants) with CAP-Consistency (read sees latest write) — see §18.

Diagram: https://assets.bytebytego.com/diagrams/0407-what-does-acid-mean.png

---

## 11. Isolation levels & MVCC

From: `what-are-database-isolation-levels.md`.

**What it is.** The four standard isolation levels, the anomalies each prevents, and how MVCC implements them.

**How it works.** Isolation lets a transaction execute as if no others run concurrently. **Detail from the diagram — the anomaly matrix** (high → low isolation):

| Isolation level | Dirty read | Non-repeatable read | Phantom read | Read lock | Write lock |
|---|---|---|---|---|---|
| **Serializable** | Impossible | Impossible | Impossible | S Lock | X Lock |
| **Repeatable Read** | Impossible | Impossible | Possible | MVCC (read at txn start) | X Lock |
| **Read Committed** | Impossible | Possible | Possible | MVCC (read latest committed) | X Lock |
| **Read Uncommitted** | Possible | Possible | Possible | No Lock | X Lock |

Isolation is guaranteed by **MVCC (Multi-Version Consistency/Concurrency Control) and locks**.

**MVCC mechanism (from the diagram, Repeatable Read example):** each row carries two hidden columns, `transaction_id` and `roll_pointer`. When txn A starts it gets a Read View (`transaction_id=201`); txn B starts with Read View `202`. When A modifies balance 100→200, a new row version is created and its `roll_pointer` points back to the old version. Before A commits, B reads: it finds A's version (201) uncommitted, so it follows the pointer to the last committed record (200, balance=100). Even after A commits, B keeps reading against the Read View it had at its own start — so B always sees `balance=100`. That is how versioning delivers a repeatable read without blocking.

**Architecture guidance.**
- Pick the lowest level that eliminates the anomalies your app can't tolerate: Serializable removes all three (dirty/non-repeatable/phantom) at the cost of concurrency; Repeatable Read still allows phantoms; Read Committed additionally allows non-repeatable reads; Read Uncommitted allows dirty reads.
- MVCC gives readers a consistent snapshot without blocking writers — this is why most engines default to Read Committed or Repeatable Read rather than serializing everything.
- Note: writes always take an X lock regardless of level; isolation levels differ mainly in *read* behavior.

Diagram: https://assets.bytebytego.com/diagrams/0239-isolation-level.png

---

## 12. Database locks

From: `what-are-the-differences-among-database-locks.md`.

**What it is.** The lock types databases use to prevent concurrent access from corrupting data.

**How it works.** Nine common lock types:
- **Shared (S) lock** — multiple txns can read, none can modify while held.
- **Exclusive (X) lock** — holder can read and modify; no other lock of any type can be acquired concurrently.
- **Update (U) lock** — prevents a deadlock when a txn intends to update.
- **Schema lock** — protects the structure of database objects.
- **Bulk Update (BU) lock** — used during bulk inserts to reduce the number of locks (performance).
- **Key-Range lock** — on indexed data, prevents phantom reads (blocks inserts into an already-read range).
- **Row-Level lock** — locks one row; other rows stay concurrently accessible.
- **Page-Level lock** — locks a fixed-size data block (page).
- **Table-Level lock** — locks the whole table; simple but severely limits concurrency.

**Architecture guidance.**
- Granularity is the concurrency knob: row-level maximizes concurrency but costs more lock bookkeeping; table-level is cheap to manage but throttles throughput.
- Key-range locks are the mechanism behind phantom-read prevention at Serializable (ties to §11).
- Lock escalation (row → page → table) under pressure is a common hidden cause of contention.

Diagram: https://assets.bytebytego.com/diagrams/0022-9-types-of-database-locks.png

---

## 13. Pessimistic vs optimistic locking

From: `pessimistic-vs-optimistic-locking.md`.

**What it is.** Two concurrency-control strategies for multi-user writes.

**How it works.**
- **Pessimistic** — assumes conflicts will happen; locks data *before* changes, blocking other users until released.
- **Optimistic** — assumes conflicts are rare; lets everyone read concurrently and checks for conflicts *at commit*; on conflict, rolls back.

Best practices from the guide:
- Hold locks for the minimum time to reduce contention.
- Lock at the most granular level (rows, not tables).
- Implement retry logic for conflict-failed transactions.
- Pessimistic is better for data integrity but hurts performance.
- Optimistic is better for efficiency and performance.

**Architecture guidance.**
- High contention / correctness-critical (financial ledgers) → pessimistic.
- Low contention / read-heavy / high throughput → optimistic, but *you must build the retry path* — optimistic without retry logic just surfaces failures to users.
- Optimistic locking is typically implemented with a version column checked at commit (compatible with MVCC, §11).

Diagram: https://assets.bytebytego.com/diagrams/0301-pessimistic-vs-optimistic-locking.png

---

## 14. Scaling strategies (overview) & performance cheatsheet

Merged from: `7-must-know-strategies-to-scale-your-database.md`, `a-cheatsheet-on-database-performance.md`.

**What it is.** The menu of levers to scale and tune a database, in rough order of escalating cost/complexity.

**How it works.**
Scaling strategies (`7-must-know-strategies`):
1. **Indexing** — create indexes matching query patterns.
2. **Materialized views** — pre-compute complex query results.
3. **Denormalization** — reduce joins for read speed.
4. **Vertical scaling** — more CPU/RAM/storage on one server.
5. **Caching** — faster storage layer for hot data.
6. **Replication** — replicas scale *reads*.
7. **Sharding** — split tables across servers; scales *writes and reads*.

Performance cheatsheet (`a-cheatsheet-on-database-performance`) adds operational detail:
- **Indexing** — over-indexing slows writes; review/optimize regularly.
- **Query optimization** — use `EXPLAIN`, avoid `SELECT *`, write efficient `WHERE` clauses.
- **Connection pooling** — cuts connection-setup overhead, improves response times.
- **Caching** — application-level (Memcached/Redis) and database-level (query cache).
- **Sharding** — for large datasets and write performance.
- **Replication** — master-slave (read scaling) and master-master (HA).
- **Hardware** — enough RAM, fast SSD storage, adequate CPU.
- **Monitoring** — query response times, CPU, disk I/O.
- **Normalization/denormalization** — the redundancy-vs-read-speed tradeoff.
- **Partitioning** — horizontal and vertical; improves query performance and manageability.

**Architecture guidance.**
- Climb the ladder cheapest-first: index + query tuning + connection pooling + caching before touching topology. Most "slow database" problems die here.
- **Replication scales reads; sharding scales writes** — that distinction dictates which one your bottleneck needs.
- Denormalization and over-indexing both trade write cost for read speed — measure before committing.

Diagrams: https://assets.bytebytego.com/diagrams/0161-database-scaling-cheatsheet.png · https://assets.bytebytego.com/diagrams/0062-a-cheatsheet-on-database-performance.png

---

## 15. Sharding & partitioning

Merged from: `a-crash-course-in-database-sharding.md`, `key-concepts-to-understand-database-sharding.md`, `top-4-data-sharding-algorithms-explained.md`.

**What it is.** Horizontal partitioning: splitting one very large database into smaller independent shards on different servers, each holding a subset of the data, all shards together holding everything.

**How it works.** Solves: too much data on one machine, too many requests on one machine, rising query latency as data grows.

Core mechanics (`a-crash-course-in-database-sharding`):
- **Sharding key** — the column that determines data placement.
- **Sharding algorithm** — the logic (using the key) that decides which shard a row lands in.

The four algorithms (`top-4-data-sharding-algorithms-explained` + `key-concepts`) — **detail from the top-4 diagram**:
- **Range-based** — partition by value ranges (e.g., IDs 1–1000 → shard 1; or last-name alphabetical ranges routed via an API gateway). *Risk: uneven distribution / hotspots.*
- **Hash-based** — `shard_id = hash(key) % num_shards` (diagram shows `hash(user_id) % 3` routing to Order Services 1–3). *Distributes evenly but needs a well-chosen hash to avoid collisions/skew; resharding is painful because changing N remaps almost everything.*
- **Consistent hashing** — extension of hash-based that minimizes data movement when shards are added/removed (see §16). *Diagram: a ring over the 2^160 hash space with 32 partitions distributed across nodes 0–3; downside is virtual-node management complexity/overhead.*
- **Virtual bucket sharding** — two-level mapping: data → logical/virtual buckets → physical shards. *Diagram: with n=3 you need 2 bits to represent 10 buckets; logical buckets hold `ack ptr` entries that map to physical buckets holding the keys, so rebalancing moves bucket-to-shard mappings without moving/rehashing data.*

Approaches (`a-crash-course`): **application-level** (app decides the shard), **middleware** (a layer between app and DB handles it), **database-native** (the DB does it).

Challenges: increased complexity (infra + app code); getting even distribution depends on key+algorithm choice; **cross-shard joins and transactions** are hard (need distributed transaction management); **resharding** after the fact is complex and slow.

`key-concepts` frames the vertical-vs-horizontal distinction and gives the intuitive analogies (range = books by genre on shelves; key-based with %3 hash = cards by suit/number; directory-based = phone book lookup).

**Architecture guidance.**
- Shard only when replication + caching + vertical scaling are exhausted — it's the highest-complexity lever (§14).
- Choose the algorithm by rebalancing cost tolerance: range = simple + range-query-friendly but hotspot-prone; hash = even but rehash-on-resize; consistent hashing / virtual buckets = minimal movement on resize at the cost of mapping overhead.
- Pick a sharding key that both distributes evenly *and* keeps common queries within a single shard — cross-shard joins/transactions are the biggest ongoing tax.

Diagrams: https://assets.bytebytego.com/diagrams/0065-a-crash-course-on-database-sharding.png · https://assets.bytebytego.com/diagrams/0096-dbshards.png · https://assets.bytebytego.com/diagrams/0373-top-4-data-sharding-algorithms-explained.png

---

## 16. Consistent hashing

From: `consistent-hashing.md`.

**What it is.** A hashing technique that keeps almost all keys assigned to the same server even as the number of servers changes — the fix for the "storm of misses" that plain `hash(key) % N` causes on resize.

**How it works.** Plain hashing (`serverIndex = hash(key) % N`) works when N is fixed, but adding/removing a server changes N and remaps most keys. Consistent hashing instead:
- Hash each **server** (by name/IP) onto a ring, and hash each **object key** onto the same ring with the same function.
- To find a key's server, go **clockwise** from the key's position until you hit a server. **Detail from the diagram:** key0 sits at position k0 and maps to the first server clockwise; adding server s4 just left of s0 moves only k0 (from s0 to s4) — k1, k2, k3 are untouched.

Real-world use: DynamoDB and Cassandra (minimize data movement on rebalancing), Akamai and other CDNs (spread web content across edge servers), load balancers like Google Network Load Balancer (spread persistent connections across backends).

**Architecture guidance.**
- Use whenever the server set changes at runtime (autoscaling caches, distributed KV stores, CDN edges) and you can't afford a full remap on every change.
- Virtual nodes (multiple ring positions per physical server) even out distribution — the tradeoff is added management complexity (noted in §15).

Diagram: https://assets.bytebytego.com/diagrams/0151-consistent-hashing.png

---

## 17. Read replicas & replication

Merged from: `read-replica-pattern.md`, `how-to-implement-read-replica-pattern.md`.

**What it is.** A topology where all writes go to a primary DB and reads are served from replicas — the standard way to scale reads.

**How it works.**
Base pattern (`read-replica-pattern`): writes (insert/update/delete) → primary; data replicated to replicas; reads → replicas. Example flow: Order Service writes an order to the primary; Alice's order-details and order-history reads come from replicas.

The central problem: **replication lag.** Under network delay or server overload, replicas can be seconds or minutes behind. If Alice checks status immediately after ordering and the read hits a lagging replica, she may not see her order — she needs **read-after-write consistency**. Mitigations:
- Route latency-sensitive reads to the primary.
- Route reads that immediately follow a write to the primary.
- Use the DB's replica-caught-up check: if the replica is up to date, read it; otherwise fail or fall back to the primary.

Two implementation styles:
1. **Routing logic in application code** (baseline).
2. **Database middleware** (`how-to-implement-read-replica-pattern`) — a proxy between app and DBs that transparently routes; customizable rules by user/schema/statement; speaks the standard MySQL network protocol.
   - *Pros:* simpler app code (app is unaware of DB topology); better compatibility (any MySQL-compatible client connects; eases migration).
   - *Cons:* added system complexity — the middleware is itself a system needing HA to avoid a single point of failure; the extra hop adds network latency, so it must be high-performance.

**Architecture guidance.**
- Read-heavy workloads scale cheaply with replicas; write-heavy ones don't (that's sharding, §15).
- Decide the read-after-write strategy up front — sending only latency-sensitive / post-write reads to the primary is the usual compromise.
- App-level routing = less infra, more app coupling; middleware = clean app + migration ease, but a new HA-critical component in the path.

Diagrams: https://assets.bytebytego.com/diagrams/0312-read-replica-pattern.png · https://assets.bytebytego.com/diagrams/0162-database-middleware.png

---

## 18. CAP theorem

From: `cap-theorem-one-of-the-most-misunderstood-terms.md`.

**What it is.** The theorem that a distributed system can't simultaneously provide more than two of Consistency, Availability, and Partition tolerance — and why the "2 of 3" framing is misleading.

**How it works.**
- **Consistency** — all clients see the same data at the same time regardless of which node they hit.
- **Availability** — any request gets a response even if some nodes are down.
- **Partition tolerance** — the system keeps operating despite network partitions.

The nuance the guide stresses:
- Don't justify a database choice on CAP alone. Cassandra isn't chosen for chat just because it's "AP" — it has a list of other desirable traits. Dig deeper.
- Quoting "CAP Twelve Years Later": CAP only prohibits a tiny slice of the design space — perfect availability *and* consistency *during* partitions, which are rare.
- The theorem is about **100%** availability/consistency. The more realistic everyday question is the **latency-vs-consistency** tradeoff when there's *no* partition — see the **PACELC** theorem.

**Architecture guidance.**
- Use CAP to open the tradeoff conversation, not to close it. It's necessary but not sufficient for picking a database.
- For real decisions, reason about PACELC's latency/consistency tradeoff in the common (no-partition) case, plus the workload-specific traits from §2.

Diagram: https://assets.bytebytego.com/diagrams/0131-cap-theorem.jpeg

---

## 19. Eventual consistency patterns

From: `top-eventual-consistency-patterns-you-must-know.md`.

**What it is.** Four patterns to design applications on eventually-consistent distributed data (where updates eventually reach all nodes, often via async replication, but can be temporarily inconsistent).

**How it works.**
- **Event-based** — services emit events; other services listen and update their own DB. Loosely coupled, but consistency is delayed.
- **Background sync** — a scheduled background job reconciles data across databases. Slower eventual consistency (runs on a schedule).
- **Saga-based** — a sequence of local transactions, each updating data within one service; used to manage long-lived transactions that are eventually consistent.
- **CQRS-based** — separate read and write databases that are eventually consistent; each model optimized for its requirements.

**Architecture guidance.**
- Event-based fits real-time-ish cross-service updates with loose coupling; background sync fits batchy, latency-tolerant reconciliation.
- Saga is the go-to for distributed transactions spanning microservices (compensating actions replace a global rollback).
- CQRS-based consistency is the natural pairing with the CQRS data-management pattern (§20) — accept that reads lag writes.

Diagram: https://assets.bytebytego.com/diagrams/0100-eventual-consistency-patterns-you-must-know.png

---

## 20. Data management patterns

Merged from: `how-do-we-manage-data.md`, `differences-in-event-sourcing-system-design.md`.

**What it is.** Six recurring patterns for handling data, plus a deep contrast of event sourcing vs CRUD.

**How it works.** Top 6 patterns (`how-do-we-manage-data`):
- **Cache-aside** — app checks cache first; on miss, load from store, populate cache, return. Best for read-frequent, update-rare data.
- **Materialized view** — a stored, physically-computed query result; speeds up complex aggregations; key in warehousing/BI.
- **CQRS** — separate read and write models so each is optimized independently (performance, scalability, security); useful when reads and writes have very different requirements.
- **Event sourcing** — store state changes as a sequence of events (a log), not just current state; enables reconstructing past states, audit trails, rollback/replay.
- **Index table** — extra tables acting as secondary indexes to speed specific queries without full scans.
- **Sharding** — partition data across servers for horizontal scale (see §15).

**Event sourcing deep contrast** (`differences-in-event-sourcing-system-design`) — **detail from the diagram**, e-commerce order example:
- *Normal CRUD:* Order/Payment/Query services mutate rows in a shared DB. The Order Table stores versioned snapshots (OrderID 1001: v1 qty 5 NEW → v2 qty 6 MODIFIED → v3 PAID). The database holds the *states* but **not the source** of the changes.
- *Event sourcing:* services emit immutable events instead of mutating state — `NewOrderEvent`, `ModifyOrderEvent`, `OrderPaymentEvent`. A **Sequencer** assigns incremental sequence numbers and appends them to an **Event Log** in the **Event Store** (DB or file system). The Event Log rows are `(EventID, Event Type, Event Attributes)` — e.g., `2001 NewOrder {orderID=1001, productID=234, price=10.00, quantity=5}`, `2002 ModifyOrder {quantity=6}`, `2003 OrderPayment {payAmount=60}`. The Query Service builds the current **Order View** by replaying events. The event store is the single source of truth — the OrderView can always be rebuilt from it.

The paradigm is about **determinism** — replaying the same events always reproduces the same state, changing the philosophy of normal system design.

**Architecture guidance.**
- Cache-aside for read-heavy hot data; materialized views / index tables to accelerate expensive reads at storage cost.
- CQRS when read and write shapes diverge sharply — pairs with eventual consistency (§19).
- Event sourcing when you need auditability, time-travel, replay, or deterministic rebuilds (finance, ordering, ledgers). Cost: more storage, event-schema evolution, and rebuild logic — don't adopt it for simple CRUD.

Diagrams: https://assets.bytebytego.com/diagrams/0379-top-6-data-management-patterns.png · https://assets.bytebytego.com/diagrams/0188-event-sourcing.jpeg

---

## 21. Change Data Capture (CDC)

From: `change-data-capture-key-to-leverage-real-time-data.md`.

**What it is.** A technique that identifies and captures changes in a source database so they can be replicated/synced to other systems in real time — the fix for databases, data lakes, and warehouses drifting out of sync.

**How it works.**
1. **Data modification** — insert/update/delete on the source.
2. **Change capture** — a CDC tool monitors the DB **transaction logs** via a source connector.
3. **Change processing** — transform captured changes into a downstream-friendly format.
4. **Change propagation** — publish to a message queue; propagate to targets (data warehouses, analytics, distributed caches like Redis).
5. **Real-time integration** — a sink connector consumes the log and updates targets in real time, enabling conflict-free analysis.

Users only handle step 1; the rest is transparent. Canonical stack: **Debezium + Kafka Connect** streaming changes with Kafka as the broker; Debezium has connectors for MySQL, PostgreSQL, Oracle, etc.

**Architecture guidance.**
- Use CDC to keep search indexes, caches, warehouses, and microservice-owned replicas fresh without dual-writes or batch ETL lag.
- Reading the transaction log (rather than polling) is what makes it low-overhead and near-real-time — it's the backbone of event-driven data pipelines (ties to Kafka §24 and eventual consistency §19).

Diagram: https://assets.bytebytego.com/diagrams/0133-change-data-capture-key-to-leverage-real-time-data.png

---

## 22. Schema evolution & data migration (Avro)

From: `smooth-data-migration-with-avro.md`.

**What it is.** Using Apache Avro's dynamic schema to migrate data smoothly across schema changes.

**How it works.**
- Avro (started 2009 as a Hadoop subproject to address Thrift's limitations) is used for **data serialization** and **RPC**.
- Export data to **object container files** where the **schema sits alongside the data blocks**. Avro **dynamically** generates the schema from the columns, so when the schema changes a new schema is generated and stored with the new data.
- When those files load into another store (e.g., Teradata), anyone can read the embedded schema and know how to read the data — so old and new data both migrate successfully.
- Unlike gRPC/Thrift, which **statically** generate schemas, Avro's dynamic, self-describing files make migration easier.

**Architecture guidance.**
- Use Avro (and a schema registry, by extension) when data outlives the code that wrote it and schemas evolve over time — the self-describing container is what lets consumers read data written under an older schema.
- Static IDL codegen (Thrift/gRPC/protobuf) is fine for tightly-coupled RPC, but for long-lived data-at-rest and migrations, embedded/dynamic schemas reduce breakage.

Diagram: https://assets.bytebytego.com/diagrams/0080-avro.png

---

## 23. Storage systems, object stores & erasure coding

Merged from: `storage-systems-overview.md`, `types-of-memory.md`, `types-of-memory-and-storage.md`, `explain-the-top-6-use-cases-of-object-stores.md`, `how-to-upload-a-large-file-to-s3.md`, `erasure-coding.md`.

**What it is.** The full storage stack — from the memory hierarchy up through block/file/object storage — plus object-store use cases and the durability/upload mechanics behind object stores.

**How it works.**

*Memory hierarchy* (`types-of-memory`) — layered by speed/size/cost:
Registers (in-CPU, ultra-fast) → Caches (near-CPU) → Main Memory/RAM (executing programs) → SSD (fast, persistent, no moving parts) → HDD (mechanical, large, long-term) → Remote Secondary Storage (offsite backup/archive over network). `types-of-memory-and-storage.md` is a thin companion enumerating hardware specifics (RAM/ROM, DDR4/DDR5, firmware/BIOS, SRAM/DRAM, HDD/SSD/USB/SD) — detail lives in its diagram.

*Three storage categories* (`storage-systems-overview`):
- **Block storage** — oldest (1960s); HDD/SSD attached to a server. Presents raw blocks as a volume — most flexible; the server formats them or an app (DB, VM engine) manages blocks directly for max performance. Can be network-attached (Fibre Channel, iSCSI) but is always owned by a **single server**, not shared.
- **File storage** — built on block storage; hierarchical files/directories; accessible by many servers via SMB/CIFS, NFS; the common general-purpose choice for sharing files in an org; hides block-management complexity.
- **Object storage** — newest; deliberately **sacrifices performance for high durability, vast scale, low cost**; targets "cold" archival/backup data; flat namespace (no hierarchy); accessed via RESTful API; relatively slow. AWS S3, Google Cloud Storage, Azure Blob Storage.

*Object store use cases* (`explain-the-top-6-use-cases-of-object-stores`) — object stores keep metadata *with* the object (vs file storage's hierarchy or block storage's fixed-size blocks):
1. **Data archiving** — cost-effective cold storage for audit/statement data.
2. **Unstructured data** — music/video/text (Spotify, Netflix media); better than blobs in a relational DB.
3. **Cloud-native storage** — flexible, scalable, easy API access.
4. **Data lake** — dumping ground for analytics/ML; feeds ETL and warehouses.
5. **IoT** — store sensor/time-series data for later analytics/AI.
6. **Backup & recovery** — DB/filesystem backups for fast restore, improving availability.

*Multipart upload* (`how-to-upload-a-large-file-to-s3`) — for multi-GB files, uploading directly is slow and restarts from scratch on failure. Instead: (1) client initiates multipart upload; (2) store returns an `uploadID`; (3) client splits the file (e.g., 1.6GB → 8 parts of 200MB) and uploads each independently with the uploadID; (4) each part returns an **ETag** (md5 checksum) for verification; (5) client sends a complete request with uploadID + part numbers + ETags; (6) the store reassembles by part number and returns success. Benefits: parallel uploads and per-part retry instead of full restart.

*Erasure coding* (`erasure-coding`) — how object stores like S3 get durability cheaply vs replication. **Detail from the diagram (4+2):**
- Split data into 4 equal chunks d1–d4, on different servers.
- Compute 2 parities p1, p2 via a formula (simplified: `p1 = d1 + 2·d2 − d3 + 4·d4`, `p2 = −d1 + 5·d2 + d3 − 3·d4`).
- If d3 and d4 are lost to node crashes, reconstruct them from d1, d2, p1, p2 using the formula.
- **Storage overhead:** 4+2 = **50%** (one parity per two data chunks); 3-copy replication = **200%**. Diagram Figure 2: 1GB replicated 3× across 3 nodes vs the same data as 6×0.25GB spread across 6 nodes.
- **Durability:** with a 0.81% annual node failure rate (Backblaze calc), erasure coding reaches **11 nines** vs 3-copy replication's **6 nines**.

**Architecture guidance.**
- Match storage to access: block for a single high-performance owner (DB/VM), file for shared org-wide file access, object for cheap durable scale on cold/unstructured/archival data.
- Object storage is slow and API-accessed — don't put latency-sensitive hot paths on it; do use it for lakes, media, backups, IoT.
- Always use multipart upload for large objects (parallelism + resumable retries).
- Erasure coding beats replication on both cost (50% vs 200% overhead) *and* durability (11 vs 6 nines) — the tradeoff is CPU for encode/reconstruct and reconstruction latency, which is why it suits cold data, not hot transactional data.

Diagrams: https://assets.bytebytego.com/diagrams/0346-storage-system.png · https://assets.bytebytego.com/diagrams/0045-memory-types.png · https://assets.bytebytego.com/diagrams/0268-memory-storage.png · https://assets.bytebytego.com/diagrams/0117-explain-the-top-6-use-cases-of-object-stores.png · https://assets.bytebytego.com/diagrams/0284-multipart-upload.png · https://assets.bytebytego.com/diagrams/0187-erasure-coding.png

---

## 24. Message queues & Kafka

Merged from: `types-of-message-queue.md`, `explaining-the-4-most-commonly-used-types-of-queues-in-a-single-diagram.md`, `how-do-message-queue-architectures-evolve.md`, `the-ultimate-kafka-101-you-cannot-miss.md`, `why-is-kafka-fast.md`, `can-kafka-lose-messages.md`, `top-5-kafka-use-cases.md`, `delivery-semantics.md`.

**What it is.** Asynchronous messaging between decoupled services — queue data structures, message-queue products and their evolution, Kafka internals/performance/reliability, and delivery guarantees.

**How it works.**

*Queue data structures* (`explaining-the-4-most-commonly-used-types-of-queues`):
- **Simple FIFO** — insert at tail, remove at head; preserves order (e.g., email notifications in payment-response order).
- **Circular (ring buffer)** — last element links to first; in-memory and very fast (LMAX's low-latency ring buffer for trading).
- **Priority** — dequeue highest/lowest priority; backed by a max/min heap (ER triage by severity).
- **Deque** — double-ended; insert/delete at both ends; supports FIFO and LIFO (can implement a stack).

*Selecting a message queue* (`types-of-message-queue`) — key features: speed, scalability, reliability, durability, ease of use, ecosystem, integration, protocol support.

*MQ evolution* (`how-do-message-queue-architectures-evolve`):
- **IBM MQ** (1993, MQSeries → WebSphere MQ → IBM MQ) — dominant in finance, ~$1B revenue in 2020.
- **RabbitMQ** — producer publishes to an **exchange** (direct / topic / fanout type); the exchange routes to queues by message attributes + exchange type; consumers pick up accordingly.
- **Kafka** (LinkedIn, open-sourced early 2011) — distributed event streaming; optimized for **writing**; high-throughput, low-latency; unified event log; replaced AMQP-based queues in internet companies.
- **Pulsar** (Yahoo) — all-in-one messaging + streaming; more cloud-native (easier cluster scaling, partition migration); **two layers** (serving + persistent) and native **tiered storage** (offload to cheap object storage like S3 for long-term retention).

*Kafka fundamentals* (`the-ultimate-kafka-101`) — **detail from the 8-step diagram:**
- **Message** — basic unit; a record of headers, key, value.
- **Topic & partitions** — every message goes to a topic; a topic is split into **partitions**, each an ordered append log addressed by offset (diagram shows offsets 0–4).
- **Producer** — creates, batches, and sends messages; a **partitioner** balances messages across partitions.
- **Consumer** — consumers form a **consumer group**; the diagram shows partitions P0/P1/P3 each mapped to a consumer in the group.
- **Cluster** — multiple brokers; each partition is **replicated across brokers** for HA/redundancy (diagram: Partition 0 and Partition 1 mirrored across two brokers).
- **Advantages** — multiple producers/consumers, disk-based retention, high scalability.

*Why Kafka is fast* (`why-is-kafka-fast`) — two decisive choices:
- **Sequential I/O** — Kafka appends to disk sequentially, which is far faster than random I/O.
- **Zero copy** — **detail from the diagram:** *without* zero copy, a read copies data disk → OS cache → Kafka app → socket buffer → NIC (multiple app/kernel context copies). *With* zero copy, the OS cache copies directly to the NIC via the `sendfile()` syscall (disk → OS cache → NIC), skipping the app-context round trips.

*Can Kafka lose messages?* (`can-kafka-lose-messages`) — yes, at each stage; the design doesn't magically guarantee no loss:
- **Producer** — `producer.send()` doesn't hit the broker directly; it flows through an application thread → record accumulator (queue) → sender/IO thread. Configure proper `acks` and `retries` to ensure delivery.
- **Broker** — normally fine, but messages are flushed to disk **asynchronously** for throughput, so an instance crash before flush loses them; replicas must be configured correctly (deterministic synchronization) to hold valid copies.
- **Consumer** — auto-commit can acknowledge records *before* they're processed; if the consumer dies mid-processing, those records are never processed. Best practice: combine **async commits** in the processing loop (throughput) with **sync commits** in exception handling (guarantee the last offset is committed).

*Kafka use cases* (`top-5-kafka-use-cases`): built for massive log processing; retains messages until expiration; consumers pull at their own pace. Uses: log processing/analysis, data streaming in recommendations, system monitoring/alerting, CDC, system migration.

*Delivery semantics* (`delivery-semantics`):
- **At-most once** — never redelivered; messages may be lost. Fine for monitoring metrics where minor loss is acceptable.
- **At-least once** — never lost but may be redelivered; fine when duplication is tolerable or dedup is possible (e.g., a unique key lets the DB reject duplicate writes).
- **Exactly once** — hardest and costliest (performance + complexity); needed for financial/payment/trading/accounting where duplication is unacceptable and the downstream/third party isn't idempotent.

**Architecture guidance.**
- Pick the queue product by need: RabbitMQ for flexible routing (exchanges) and traditional messaging; Kafka for high-throughput event streaming, log/CDC pipelines, and replay (durable retention, pull-based consumers); Pulsar when you want cloud-native scaling + tiered storage; IBM MQ where it's already entrenched in finance.
- Kafka's speed comes from sequential I/O + zero copy — don't defeat it with tiny non-batched messages or per-message fsync.
- Message loss is a *configuration* outcome: tune producer `acks`/`retries`, broker replication + flush behavior, and consumer sync-vs-async commit deliberately.
- Choose delivery semantics by the cost of loss vs duplication: metrics → at-most once; most systems → at-least once + idempotent consumers (dedup on a unique key); money → exactly once, accepting the performance/complexity cost.
- Prefer at-least-once + idempotency over true exactly-once when you can make the consumer idempotent — it's cheaper and simpler.

Diagrams: https://assets.bytebytego.com/diagrams/0272-message-queues.png · https://assets.bytebytego.com/diagrams/0366-types-of-queues.png · https://assets.bytebytego.com/diagrams/0271-message-queue-evolve.png · https://assets.bytebytego.com/diagrams/0246-kafka-101-8-steps-to-learn-the-fundamentals-of-kafka.png · https://assets.bytebytego.com/diagrams/0424-why-is-kafka-fast.jpg · https://assets.bytebytego.com/diagrams/0130-can-kafka-lose-messages.png · https://assets.bytebytego.com/diagrams/0368-top-5-kafka-use-cases.png · https://assets.bytebytego.com/diagrams/0165-delivery-semantics.png

---

## Sources

All 47 guides covered (count = 47):

1. 7-must-know-strategies-to-scale-your-database.md — §14
2. 8-data-structures-that-power-your-databases.md — §7
3. a-cheatsheet-on-database-performance.md — §14
4. a-crash-course-in-database-sharding.md — §15
5. b-tree-vs.md — §6
6. can-kafka-lose-messages.md — §24
7. cap-theorem-one-of-the-most-misunderstood-terms.md — §18
8. change-data-capture-key-to-leverage-real-time-data.md — §21
9. cloud-database-cheat-sheet.md — §3
10. consistent-hashing.md — §16
11. delivery-semantics.md — §24
12. differences-in-event-sourcing-system-design.md — §20
13. erasure-coding.md — §23
14. explain-the-top-6-use-cases-of-object-stores.md — §23
15. explaining-the-4-most-commonly-used-types-of-queues-in-a-single-diagram.md — §24
16. how-do-message-queue-architectures-evolve.md — §24
17. how-do-we-manage-data.md — §20
18. how-do-you-decide-which-type-of-database-to-use.md — §1
19. how-is-a-sql-statement-executed-in-the-database.md — §9
20. how-to-choose-the-right-database.md — §2
21. how-to-implement-read-replica-pattern.md — §17
22. how-to-upload-a-large-file-to-s3.md — §23
23. iqiyi-database-selection-trees.md — §2
24. is-postgresql-eating-the-database-world.md — §4
25. key-concepts-to-understand-database-sharding.md — §15
26. pessimistic-vs-optimistic-locking.md — §13
27. read-replica-pattern.md — §17
28. smooth-data-migration-with-avro.md — §22
29. storage-systems-overview.md — §23
30. the-ultimate-kafka-101-you-cannot-miss.md — §24
31. time-series-db-tsdb-in-20-lines.md — §8
32. top-10-most-popular-open-source-databases.md — §5
33. top-4-data-sharding-algorithms-explained.md — §15
34. top-5-kafka-use-cases.md — §24
35. top-6-database-models.md — §1
36. top-eventual-consistency-patterns-you-must-know.md — §19
37. types-of-databases.md — §1
38. types-of-memory-and-storage.md — §23
39. types-of-memory.md — §23
40. types-of-message-queue.md — §24
41. understanding-database-types.md — §1
42. what-are-database-isolation-levels.md — §11
43. what-are-the-differences-among-database-locks.md — §12
44. what-does-acid-mean.md — §10
45. what-is-serverless-db.md — §3
46. why-is-kafka-fast.md — §24
47. why-is-postgresql-voted-as-the-most-loved-database-by-stackoverflow-2022-developer-survey.md — §4

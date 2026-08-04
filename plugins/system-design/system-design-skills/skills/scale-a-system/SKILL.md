---
name: scale-a-system
description: 'Use when a user is scaling a system or designing for high load / traffic growth and needs a plan — not just a concept explained. Triggers on: "how do we handle X requests", "our API falls over under load", "scale this to millions of users", and decisions about caching, CDN, load balancing, read replicas, sharding, partitioning, queues, or going stateless/horizontal. Fires even for one lever (e.g. "add a cache here?", "do we shard or add replicas?"). Do NOT use for explaining a scalability concept in the abstract (use caching-performance or cloud-distributed-systems), or debugging one specific slow query.'
---

# Scale a System

## When to use / when not to

Use when an existing or planned system must absorb more load — traffic growth, more users, slower response times under peak, a saturated database — and you need to decide *which lever to pull first*.

Do NOT use when: the system isn't actually saturated (premature scaling is over-engineering — measure first); the problem is a correctness bug, not load (diagnose it); or you only need to look up one concept (read `../knowledge/caching-performance.md` or `../knowledge/cloud-distributed-systems.md` directly).

The golden rule from the docs: **scale reactively at the layer that's actually saturated.** Each lever below adds complexity and usually a consistency cost — pull the cheapest one that clears the bottleneck, then re-measure.

## Inputs to gather first

- **Current bottleneck** — which resource is saturated (CPU, memory, DB, network)? Don't guess.
- **Read/write ratio** — read-heavy and write-heavy scale differently (replicas vs sharding).
- **Latency budget** — a concrete p99 target. Anchor it against the latency ladder (caching-performance §16): RAM ~100 ns, SSD ~100 µs, DB write ~1 ms, cross-continent ~100 ms.
- **Consistency tolerance** — can this data be stale/eventually consistent, or must reads see the latest write? This gates caching, replicas, and sharding.
- **Traffic shape** — steady, spiky, or bursty? (Drives autoscaling vs provisioned, serverless vs reserved.)
- **Scale targets** — QPS/TPS now and projected; state them as numbers (system-design cheat sheet, cloud-distributed-systems §22).

## Decision procedure

An **ordered playbook** — cheapest and safest lever first. This is the merge of the docs' "8 Must-Know Scalability Strategies" (cloud-distributed-systems §3), "7 strategies to scale your database" (database-and-storage §14), "Scaling websites for millions of users" (cloud-distributed-systems §4), and "A Crash Course on Architectural Scalability" (cloud-distributed-systems §3). Each lever names the criterion that triggers it and the cost it adds. **Stop at the first lever that clears your bottleneck.**

**0. Measure — identify the bottleneck.** You cannot scale what you haven't measured. Find the saturated resource and the slow path. The three canonical bottlenecks (cloud-distributed-systems §3): *centralized components* (single point of failure), *high-latency components* (slow operations), *tight coupling* (hard to scale independently). Anchor expectations on the latency ladder (caching-performance §16) — a "slow" 1 ms DB write is normal; a 100 ms local call is not. → *No cost; skip nothing else until this is done.*

**1. Tune before you add hardware (DB path).** If the DB is the bottleneck, exhaust the cheap in-place levers first (database-and-storage §14): **indexing** matched to query patterns, **query optimization** (`EXPLAIN`, avoid `SELECT *`), **connection pooling**, **materialized views** / **denormalization** for expensive reads. *"Most 'slow database' problems die here."* → *Cost: over-indexing slows writes; denormalization trades write cost for read speed.*

**2. Vertical scaling (scale up).** Add CPU/RAM/faster SSD to the one box. Fastest to apply, zero architectural change. → *Cost: a hard ceiling — you run out of bigger boxes, and it's a single point of failure. Use as a stopgap, not a strategy (cloud-distributed-systems §3, §4).*

**3. Make services stateless.** Before any horizontal move, remove server-specific state (no local session/memory reliance) — this is what *unlocks every horizontal technique* (cloud-distributed-systems §3; 12-Factor VI/VII, §35). Push session/state into a shared store (e.g. Redis session, caching-performance §10). → *Cost: an external state store; but without this, autoscaling and load balancing break (local session state defeats replication).*

**4. Horizontal scaling + load balancing (scale out).** Add a cluster of app servers behind a load balancer (cloud-distributed-systems §4 step 2–3). Choose the LB layer/algorithm from traffic shape (cloud-distributed-systems §28): **L4** for raw TCP/UDP throughput, **L7** for HTTP path/host routing and TLS; round-robin / least-connections / consistent-hash by backend affinity needs. Add **autoscaling** to track real-time traffic for spiky load (cloud-distributed-systems §3). → *Cost: requires statelessness (#3); LB itself needs HA.*

**5. Caching layers + CDN (offload reads).** The highest-leverage read win — serve from memory instead of the DB. Grounded in caching-performance:
   - **Cache as close to the consumer as correctness allows** (§1): browser → CDN → LB → distributed cache (Redis) → DB buffer pool / materialized views. Closer = cheaper per hit but harder to invalidate.
   - **CDN** for static assets and edge-computed content by default on any user-facing site (§12–13) — one of the biggest latency wins, plus DDoS protection.
   - **Read/write strategy** (§2): **cache-aside** (default for read-heavy, tolerates staleness) + **write-around**; **write-through** for consistency; **write-back** only for write throughput you can afford to lose on crash.
   - **Eviction** (§3) by access pattern: LRU/SLRU for temporal locality, LFU for skewed popularity, TTL for time-bounded data.
   - **Guard the failure modes** (§4): jitter TTLs (thunder herd), never expire hot keys unprotected (breakdown), Bloom filter + null-caching for penetration/cache-miss attacks, circuit breaker for cache crash.
   → *Cost: staleness and invalidation complexity, which compound at every layer. Only fits read-heavy, slowly-changing data.*

**6. Read replicas (scale reads).** When reads still saturate the DB after caching, add replicas: all writes → primary, reads → replicas (database-and-storage §17, cloud-distributed-systems §4 step 4, §6 primary-secondary). → *Cost: **replication lag**. Decide the **read-after-write** strategy up front — route latency-sensitive and just-wrote reads to the primary. **Replication scales reads, not writes.***

**7. Database sharding (scale writes).** The last-resort DB lever — split the table across servers, each holding a subset (database-and-storage §15, cloud-distributed-systems §19). Only when replication + caching + vertical scaling are exhausted.
   - **Vertical partitioning first** (split hot/cold *columns*) is the lighter step before committing to horizontal (cloud-distributed-systems §19).
   - **Horizontal (sharding)** algorithm by rebalancing tolerance (database-and-storage §15): **range-based** (range-query-friendly, hotspot-prone), **hash-based** (`hash(key) % N`, even but rehash-on-resize), **consistent hashing** (minimal movement on resize, database-and-storage §16), **virtual buckets**.
   - Pick a shard key with high cardinality and even access that keeps common queries **within one shard**.
   → *Cost: the highest-complexity lever — cross-shard joins/transactions and resharding are the ongoing tax.*

**8. Async processing via queues (offload the critical path).** Move heavy/non-critical work off the request path to background workers behind a queue (cloud-distributed-systems §3, §15–16; caching-performance §17). Kafka/RabbitMQ/SQS decouple producers from consumers, absorb bursts, and let the request return fast. Patterns: **async request-reply** (HTTP 202 + poll) for long tasks; **competing consumers** for throughput (no ordering guarantee); **pub/sub** for fan-out. → *Cost: eventual consistency, and delivery semantics you must choose (at-least-once + idempotent consumers is the cheap default; database-and-storage §24). Make consumers **idempotent** (cloud-distributed-systems §11) so retries don't double-apply.*

**Beyond the ladder.** If levers are exhausted, decompose into stateless services / microservices (cloud-distributed-systems §4 step 6), add **consistent hashing** for elastic cache/shard membership (§16), and apply **resiliency patterns** (§8 — timeout, retry-with-backoff, circuit breaker, bulkhead, load shedding, rate limiting) so scaling out doesn't turn one failure into a cascade.

## Checklist

- [ ] Measured the actual bottleneck (not guessed).
- [ ] Stated latency budget (p99) and QPS/TPS targets as numbers.
- [ ] Confirmed read/write ratio and consistency tolerance.
- [ ] Exhausted cheap DB tuning (index, query, pooling) before topology changes.
- [ ] Services made stateless before scaling out.
- [ ] Load balancer layer/algorithm chosen from traffic shape.
- [ ] Cache placed at the right layer; TTLs jittered; hot keys and failure modes guarded.
- [ ] Read-after-write strategy decided if using replicas.
- [ ] Sharding key keeps common queries single-shard (only if sharding).
- [ ] Async consumers are idempotent; delivery semantics chosen.
- [ ] Resiliency patterns (circuit breaker, backoff, load shedding) added when scaling out.

## Common pitfalls

- **Scaling before measuring** — adding a cache/shard for a bottleneck you never confirmed. Pre-applying step-7 sharding while a read replica still has headroom (cloud-distributed-systems §4).
- **Skipping statelessness** — local session state silently breaks autoscaling and load balancing (cloud-distributed-systems §35).
- **Using replicas to fix write load** — replication scales *reads*; write saturation needs sharding (database-and-storage §14, §17).
- **Ignoring replication lag** — reads immediately after a write hit a stale replica (database-and-storage §17).
- **Cache failure modes** — same-TTL mass expiry (thunder herd), unprotected hot-key expiry (breakdown), unbounded misses on nonexistent keys (penetration) — all stampede the DB (caching-performance §4).
- **Non-idempotent async consumers** — at-least-once redelivery double-applies effects (cloud-distributed-systems §11).
- **Retry without a circuit breaker** — amplifies an outage into a retry storm; always exponential backoff + jitter (cloud-distributed-systems §8, §9).
- **Cross-shard queries** — joins/transactions spanning shards push work into app code and negate the win (database-and-storage §15).

## Deeper reference

Progressive disclosure — pull the full concept when a lever needs detail:

- **`../knowledge/caching-performance.md`** — §1 caching layers, §2 read/write strategies, §3 eviction policies, §4 failure modes, §12–13 CDN, §16 latency numbers, §17 latency-reduction levers.
- **`../knowledge/cloud-distributed-systems.md`** — §3 8 scalability strategies + architectural scalability, §4 scaling to millions, §6 HA/redundancy, §8 resiliency patterns, §9 retry/backoff, §11 idempotency, §16 messaging/queues, §19 partitioning, §22 system-design cheat sheet, §28 load balancer selection.
- **`../knowledge/database-and-storage.md`** — §14 DB scaling strategies + performance cheatsheet, §15 sharding algorithms, §16 consistent hashing, §17 read replicas, §24 message queues & Kafka (delivery semantics).

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output

Deliver a **prioritized scaling plan**, not a pile of options:

1. The measured bottleneck and target numbers (p99, QPS).
2. The ordered levers to apply, cheapest-first, each with its trigger and the complexity/consistency cost it adds.
3. The one or two levers to apply *now* (stop at the first that clears the bottleneck), and what to re-measure before pulling the next.

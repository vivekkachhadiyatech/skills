# Caching & Performance

Deep-dive reference for the Caching & Performance domain of ByteByteGo's system-design-101, aimed at developers making architecture decisions: caching layers, read/write strategies, eviction policies, cache failure modes, Redis (speed, persistence, architecture, use cases), Memcached, CDNs, Elasticsearch/ELK, latency numbers, and API/frontend/website performance.

## Concept index

18 concepts (covering 29 source files):

1. Caching layers across the stack
2. Cache read/write strategies (5 strategies)
3. Cache eviction policies (TTL, LRU, LFU, MRU, SLRU, FIFO, RR, two-tiered)
4. Cache failure modes and mitigations (thunder herd, penetration, breakdown, crash, cache-miss attack)
5. Things to consider when using a cache (checklist)
6. Why Redis is fast
7. Redis persistence (AOF, RDB, mixed)
8. Big keys and Redis AOF persistence
9. Redis architecture evolution (standalone → cluster)
10. Redis use cases and fundamentals (Redis 101)
11. Memcached vs Redis
12. CDN — what it is and why popular
13. How a CDN works (request flow)
14. Elasticsearch — fundamentals and use cases
15. ELK Stack for log management
16. Latency numbers you should know
17. Strategies to reduce latency
18. Application performance — API, frontend, website metrics

---

## 1. Caching layers across the stack

**What it is.** Data is cached at nearly every tier between the client and the database, not just in one place. Understanding the full stack of caching layers helps you decide where a given cache belongs.

**How it works.** The layers, from client outward to storage:
- **Client apps** — browsers cache HTTP responses; servers send caching directives in headers, and browsers serve cached data on later requests if still fresh.
- **CDNs** — cache static content (images, CSS, JS) at edge locations near users, cutting latency and load times.
- **Load balancers** — some cache frequently requested data and answer without touching backend servers.
- **Message brokers** — systems like Kafka cache messages on disk per a retention policy; consumers pull on their own schedule.
- **Services** — check in-memory caches before hitting the DB, and may use disk caching for larger datasets.
- **Distributed caches** — systems like Redis cache key-value pairs across services, faster read/write than traditional DBs.
- **Full-text search engines** — Elasticsearch indexes are effectively a cache optimized for text-search retrieval.
- **Databases** — internal caching mechanisms:
  - **Buffer pool** — an in-DB cache of data pages for quick memory reads/writes, avoiding disk.
  - **Materialized views** — store results of expensive queries so precomputed results return quickly instead of being recalculated.

**Architecture guidance.** Cache as close to the consumer as correctness allows (edge/browser is cheapest per hit) but weigh staleness — the closer to the user, the harder invalidation becomes. Treat every layer as a candidate; a distributed cache like Redis is only one option among many, and DB-level buffer pools / materialized views may already give you wins with no new infrastructure.

Diagram: https://assets.bytebytego.com/diagrams/0418-cache-systems-every-developer-should-know.jpeg

---

## 2. Cache read/write strategies (5 strategies)

*(Merges: top-5-caching-strategies.md, what-are-the-top-caching-strategies.md)*

**What it is.** Once a cache sits alongside a database, the cache and DB must be kept in sync. There are 5 common strategies — 2 for reads, 3 for writes — that define who reads/writes what, and in what order.

**How it works.**

Read strategies:
- **Cache aside** — application manages the cache. On read: check cache; on a miss, read the DB, then update the cache. The update logic lives in the application (easy to implement), and the cache only holds what the app actually requests. Downside: each cache miss costs 3 trips (cache read → DB read → cache update), and data can go stale if the DB is updated directly.
- **Read through** — the cache sits inline and owns the read. Application queries the cache; on a miss the cache itself fetches from the DB, updates itself, and returns the data. Logic lives at the cache layer (often needs a plugin/provider). Only the cache queries the DB.

Write strategies:
- **Write around** — write goes straight to the DB; the cache is populated only on a subsequent read (read-from-cache if exists, else read-from-DB). Pros: DB is the single source of truth, lower read latency for cached items. Con: higher latency for data written then immediately read (it isn't cached yet), and the cache can be stale.
- **Write back (write-behind)** — write to the cache constantly and flush to the DB "once in a while" (async, batched). Pros: low write latency, low read latency, cache and DB eventually consistent. Con: data loss if the cache dies before flush; inconsistent data may sit only in the cache.
- **Write through** — write to the cache and the DB synchronously so both stay in sync. Pros: reads have lower latency (cache always current), cache and DB in sync. Con: writes have higher latency (must wait for both to finish); inconsistency window if one write fails.

**Architecture guidance.**
- Strategies combine. Write-around is commonly paired with cache-aside so the cache stays up to date.
- Cache-aside is the default for read-heavy workloads where you tolerate occasional staleness and want simple app-level control.
- Read-through hides cache-population logic from the app but requires cache-provider support.
- Write-back maximizes write throughput but trades durability — never use it alone for data you can't afford to lose.
- Write-through favors consistency over write speed; write-around favors write-heavy data that's rarely re-read immediately.

Diagram: https://assets.bytebytego.com/diagrams/0374-top-5-caching-strategies.png (also https://assets.bytebytego.com/diagrams/0129-caching-strategy.jpg)

---

## 3. Cache eviction policies

*(Merges: most-popular-cache-eviction.md, top-8-cache-eviction-strategies.md)*

**What it is.** When a cache fills up, it must evict entries to make room. The eviction policy directly affects hit rate, memory usage, and performance.

**How it works.**
- **TTL (Time-to-Live)** — each item is evicted after a fixed lifespan regardless of access pattern; on expiry the entry is marked eligible for eviction. Simple, but can prematurely evict hot data. Good for data valid only for a period (e.g. session info) and as a default fallback. (Not strictly an eviction algorithm.)
- **LRU (Least Recently Used)** — evict the least-recently-accessed item first. Works well under temporal locality (recently used → likely used again).
- **LFU (Least Frequently Used)** — evict the item with the lowest access count. Good when some items are far more popular than others; requires maintaining a per-item access counter.
- **MRU (Most Recently Used)** — evict the most-recently-accessed item first. Counterintuitive but useful when recently used items are unlikely to be needed again soon (e.g. OS buffer caches, streaming/batch processing).
- **SLRU (Segmented LRU)** — split the cache into a **probationary** segment and a **protected** segment, each running LRU. New items enter probationary; if accessed again they're promoted to protected, shielding frequently-used items from early eviction. Eviction happens in the probationary segment first.
- **FIFO (First In First Out)** — queue-like; evict the oldest inserted item regardless of access. Simplest.
- **RR (Random Replacement)** — randomly pick an item to evict. Simple, no access tracking needed.
- **Two-tiered caching** — layer an in-memory cache (L1) over a distributed cache (L2); frequently-used data in L1, less-frequent in L2.

**Architecture guidance.** No universal best — choice depends on access patterns:
- Temporal locality → LRU/SLRU.
- Skewed popularity → LFU.
- Anti-locality (recent = done) → MRU.
- Minimal bookkeeping / unknown pattern → FIFO or RR.
- Time-bounded validity → TTL (often combined with another policy).
- SLRU is a strong general-purpose upgrade over plain LRU because it resists cache pollution from one-off scans. LFU needs counter maintenance overhead; weigh that against the hit-rate gain.

Diagram: https://assets.bytebytego.com/diagrams/0059-top-8-cache-eviction-strategies.png (also https://assets.bytebytego.com/diagrams/0281-most-popular-cache-eviction.png)

---

## 4. Cache failure modes and mitigations

*(Merges: how-can-cache-systems-go-wrong.md, cache-miss-attack.md)*

**What it is.** Caches introduce their own failure modes where traffic bypasses the cache and overloads the database. Four classic cases plus a security-oriented variant.

**How it works.**
1. **Thunder herd problem** — many keys expire at the same time, so requests hit the DB directly and overload it. Mitigate by (a) not setting the same expiry for many keys — add a random jitter to TTLs, and/or (b) allowing only core-business data to reach the DB while blocking non-core data until the cache recovers.
2. **Cache penetration** — the key exists in neither cache nor DB, so the app can't populate the cache and every request pressures both cache and DB. Mitigate by (a) caching a null value for non-existent keys (with a short TTL) and (b) using a Bloom filter to check existence first and short-circuit missing keys.
3. **Cache breakdown** — a single *hot* key expires and a flood of requests hits the DB (a focused version of thunder herd). Since hot keys can serve ~80% of queries, don't set an expiration on them.
4. **Cache crash** — the cache is down, so all requests fall through to the DB. Mitigate with (a) a circuit breaker that stops services from hitting cache/DB when the cache is down and (b) a cache cluster for higher availability.

**Cache-miss attack (malicious penetration).** A specific abuse of penetration: an attacker sends many queries for keys that exist in neither cache nor DB, so every request reaches the DB and can overload it. Same two defenses: cache null values with a short TTL, and use a Bloom filter — a data structure that quickly reports whether an element is (probably) in a set; if the key isn't in the set, the query never touches cache or DB.

**Architecture guidance.** Jitter TTLs by default. Never let a hot key expire unprotected. Put a Bloom filter in front of any lookup exposed to untrusted/arbitrary keys. Add a circuit breaker so a cache outage degrades gracefully instead of stampeding the DB. Bloom filters have false positives (never false negatives), so a "maybe present" still proceeds to cache/DB — that's the intended safe direction.

Diagram: https://assets.bytebytego.com/diagrams/0038-how-caches-can-go-wrong.png (also https://assets.bytebytego.com/diagrams/0128-cache-miss-attack.png)

---

## 5. Things to consider when using a cache (checklist)

**What it is.** A practical checklist for when caching fits and what to tune.

**How it works.**
- **Suitable scenarios** — in-memory solution; read-heavy system; data not frequently updated.
- **Caching techniques** — cache aside, write-through, read-through, write-around, write-back (see concept 2).
- **Eviction algorithms** — LRU, LFU, FIFO, Random Replacement (see concept 3).
- **Key metrics to watch** — cache hit ratio, latency, throughput, invalidation rate, memory usage, CPU usage, network usage.
- **Other issues** — thunder herd on cold start; TTL tuning.

**Architecture guidance.** Caching pays off for read-heavy, slowly-changing data served from memory; it's a poor fit for write-heavy or rapidly-mutating data. Instrument hit ratio and invalidation rate first — a low hit ratio means the cache is adding cost without benefit. Plan for cold-start thunder herd before launch.

Diagram: https://assets.bytebytego.com/diagrams/0362-things-to-consider-when-using-cache.png

---

## 6. Why Redis is fast

**What it is.** Redis delivers sub-millisecond latency for three main reasons.

**How it works.**
1. **RAM-based** — Redis is an in-memory store; RAM access is at least ~1000× faster than random disk access.
2. **I/O multiplexing + single-threaded execution loop** — one thread handles command execution via I/O multiplexing, avoiding lock contention and context-switch overhead.
3. **Efficient low-level data structures** — Redis uses several optimized internal structures for its data types.

**Architecture guidance.** Redis is fast because the hot path stays in memory and single-threaded — don't put slow/blocking operations (e.g. large-key writes, expensive Lua) on that path or you serialize everyone behind them. The single execution loop is the reason for both its speed and its sensitivity to big keys (see concept 8).

Diagram: https://assets.bytebytego.com/diagrams/0422-why-is-redis-so-fast.png

---

## 7. Redis persistence (AOF, RDB, mixed)

**What it is.** Redis is in-memory, so on server crash the data is lost unless persisted. Two mechanisms persist to disk: AOF and RDB. Persistence runs off the critical path and does not block writes.

**How it works.**
- **AOF (Append-Only File)** — a *write-after* log (unlike a write-ahead log): Redis executes the command in memory first, then appends it to the AOF file. AOF records **commands**, not data. The event-based design simplifies recovery, and because it logs after execution, it doesn't block the write. Restriction: recovery must replay the whole log, so a large AOF is slow to recover.
- **RDB (Redis Database)** — point-in-time **snapshots** of the data; on recovery the snapshot loads directly into memory for fast recovery. Snapshotting uses copy-on-write via a forked subprocess:
  1. Main thread forks the `bgsave` subprocess, which shares the main thread's in-memory data. `bgsave` reads that data and writes it to the RDB file.
  2–3. If the main thread modifies data, a copy of the affected data is made (copy-on-write).
  4–5. The main thread operates on the data copy while `bgsave` continues writing to the RDB file.
- **Mixed approach** — in production, combine both: RDB snapshots periodically, plus AOF for the commands since the last snapshot.

**Architecture guidance.** AOF gives better durability but slower recovery and larger files; RDB gives fast recovery and compact files but can lose data written since the last snapshot. The mixed approach is the production default — RDB for a fast recovery baseline, AOF to fill the gap since the snapshot. Remember copy-on-write during `bgsave` can transiently increase memory usage on write-heavy workloads.

Diagram: https://assets.bytebytego.com/diagrams/0214-how-redis-presists-data.png

---

## 8. Big keys and Redis AOF persistence

**What it is.** A "big key" is a key holding a large payload (e.g. 5 MB). Big keys interact badly with AOF depending on the fsync mode.

**How it works.** Redis writes to memory, then `write()` pushes data into the kernel buffer cache, and `fsync()` flushes modified in-core file data to disk. AOF has three fsync modes:
- **Always** — `fsync()` synchronously on every data update. Updating a big key **blocks the main thread** until the write completes.
- **EverySec** — a background timer calls `fsync()` once per second, so big keys have **no impact** on the main thread.
- **No** — never calls `fsync()`; the OS decides when to flush. Big keys have **no impact** on the main thread.

**Architecture guidance.** If you must use `Always` for durability, avoid big keys — they will stall the single-threaded main loop and hurt every client. `EverySec` is the pragmatic default (bounded data-loss window of ~1s, no big-key blocking). `No` maximizes throughput but hands durability entirely to the OS. Split big keys into smaller ones where possible.

Diagram: https://assets.bytebytego.com/diagrams/0085-big-keys.png

---

## 9. Redis architecture evolution (standalone → cluster)

**What it is.** How Redis grew from a single-node cache into a distributed system, version by version.

**How it works.**
- **2010 — Standalone (Redis 1.0)** — simple single node used as a cache in front of a DB (e.g. MySQL). On restart all in-memory data is lost and traffic hits the DB.
- **2013 — Persistence (Redis 2.8)** — added RDB in-memory snapshots and AOF (each write command appended to the AOF file) to survive restarts.
- **2013 — Replication (Redis 2.8)** — a primary handles real-time reads/writes; replicas synchronize the primary's data to increase availability.
- **2013 — Sentinel (Redis 2.8)** — monitors instances and performs four tasks: monitoring, notification, automatic failover, and configuration provider.
- **2015 — Cluster (Redis 3.0)** — a distributed solution using **sharding**: data split into **16384 slots**, each node owning a portion of the slots.
- **2017 — Streams (Redis 5.0)** — added the Stream data type (with consumer groups tracking `last_id`, `entries_read`, `pel`, and `consumers`).
- **2020 — Multi-threaded I/O (Redis 6.0)** — Redis is split into a network module and a main processing module; the network module was becoming a bottleneck, so I/O was made multi-threaded. Command *reading/parsing* (Read Socket → Parse Command) is multi-threaded, but command *execution* stays single-threaded on the main thread, then Write Socket returns the response.

**Architecture guidance.** Pick the tier matching your failure/scale needs: standalone for a disposable cache; add persistence when a restart losing data is unacceptable; add replication + Sentinel for HA/automatic failover; move to Cluster (16384-slot sharding) only when a single node can't hold the data or serve the throughput. Note execution stays single-threaded even in 6.0+ — multi-threading only removed the network I/O bottleneck, so command-level serialization (and big-key sensitivity) still applies.

Diagram: https://assets.bytebytego.com/diagrams/0223-how-redis-architecture-evolve.png

---

## 10. Redis use cases and fundamentals (Redis 101)

*(Merges: how-can-redis-be-used.md, the-ultimate-redis-101.md)*

**What it is.** Redis (Remote Dictionary Server) is a multi-modal in-memory database with sub-millisecond latency; the core idea is that a cache can also be a full-fledged, durable database. Adopted by high-traffic sites like Airbnb, Uber, and Slack.

**How it works — fundamentals.**
- **Durable in-memory** — serves reads/writes from main memory while persisting to disk via RDB snapshots and AOF.
- **Data structures** — key-value with rich value types: strings, bitmaps, lists, sets, sorted sets (ZSet), hashes, JSON, etc.
- **Basic commands** — SET, GET, DELETE, INCR, HSET, and many more.
- **Modules** — add-ons extending core: RediSearch, RedisJSON, RedisGraph, RedisBloom, RedisAI, RedisTimeSeries, RedisGears, RedisML.
- **Pub/Sub** — event-driven publish-subscribe messaging.

**How it works — use cases** (data structure that fits each):
- **Session** — share user session data across services.
- **Cache** — cache objects/pages, especially hotspot data.
- **Distributed lock** — use a Redis string to acquire locks across distributed services.
- **Counter** — count likes/reads for articles.
- **Rate limiter** — throttle certain user IPs.
- **Global ID generator** — use Redis Int for global IDs.
- **Shopping cart** — use a Redis Hash for cart key-value pairs.
- **User retention** — use a Bitmap to mark daily logins and compute retention.
- **Message queue** — use a List.
- **Ranking / leaderboards** — use a ZSet (sorted set) to sort articles.

**Architecture guidance.** Reach for Redis when you need sub-ms latency plus a data structure that matches the problem (ZSet for leaderboards, Bitmap for presence/retention, Hash for objects, List for queues). Its rich types are what let it replace bespoke code — use the right structure rather than serializing blobs into strings. Because it can persist, it can serve as a high-speed primary store, not just a cache — but weigh memory cost and durability guarantees.

Diagram: https://assets.bytebytego.com/diagrams/0388-how-can-redis-be-used.png (also https://assets.bytebytego.com/diagrams/0009-steps-to-learn-the-fundamentals-of-redis-101.png)

---

## 11. Memcached vs Redis

**What it is.** The classic interview comparison; the practical takeaway is that Redis's data structures make it the richer choice.

**How it works — comparison (from the diagram's table):**

| Dimension | Memcached | Redis |
|---|---|---|
| Data structure | plain string values | strings, lists, sets, sorted sets, hashes, bitmaps, arrays, hyperloglogs |
| Architecture | multi-threaded | single thread for reading/writing keys |
| Transaction | ✗ | supports atomic operations |
| Snapshots / persistence | ✗ | keeps data on disk, supports RDB/AOF |
| Pub/sub messaging | ✗ | supports pub/sub with pattern matching |
| Geospatial support | ✗ | geospatial indexes storing longitude/latitude |
| Server-side scripts | ✗ | supports Lua scripting inside Redis |
| Supported cache eviction | LRU | noeviction, allkeys-lru, allkeys-lfu, allkeys-random, volatile-lru, volatile-random, volatile-ttl |
| Replication | ✗ | leader-follower replication |

Redis's data-structure advantages make it good for: recording clicks/comments per post (hash); sorting and deduping a commented-user list (zset); caching user-behavior history and filtering malicious behavior (zset, hash); storing boolean state of very large datasets compactly, e.g. login/membership status (bitmap).

**Architecture guidance.** Choose Memcached only for the simplest string-blob caching where its multi-threaded model helps on many-core boxes and you need nothing beyond GET/SET with LRU. Choose Redis whenever you need data structures, persistence, replication, transactions, pub/sub, geospatial, or scripting — which is most real systems. Redis's finer-grained eviction (volatile-* vs allkeys-*, LFU option) also gives more control than Memcached's single LRU.

Diagram: https://assets.bytebytego.com/diagrams/0267-memcached-redis.jpg

---

## 12. CDN — what it is and why popular

*(Merges: a-beginner's-guide-to-cdn-content-delivery-network.md, what-is-cdn-content-delivery-network.md, why-are-content-delivery-networks-cdn-so-popular.md)*

**What it is.** A CDN is a network of geographically distributed servers (edge servers) that deliver static and dynamic content fast by serving from a location near the user instead of the origin. The market is projected near $38 billion by 2028 (Akamai, Cloudflare, Amazon CloudFront).

**How it works.**
- Content (music, video, files, images, static pages) is cached at edge nodes worldwide; users fetch from the nearest node.
- **Request flow at the edge:** after DNS resolution the device hits the CDN edge server → edge checks its local cache → if found, serve it → if not, forward to the origin, cache the returned copy, then deliver to the user.
- **Edge/edge-computing extras:** edge servers sit closer to users, cutting latency; edge computing processes data near the user (useful for real-time work like video streaming and cloud gaming).
- **Architecture components:** origin server (source of truth); edge servers (cache and serve, distributed globally); DNS (resolves domain to nearest edge IP); control plane (configures/manages edge servers).
- **Request routing:** GSLB (routes by geographic proximity, server load, network conditions); Anycast DNS (many servers share one IP; routes to nearest data center); Internet Exchange Points (CDN presence at major IXPs to exchange traffic directly with ISPs).

**Benefits.** Reduced latency, reduced bandwidth (and bandwidth cost), improved availability, and improved security — notably DDoS protection.

**Architecture guidance.** Put static assets behind a CDN by default for any user-facing site — it's one of the highest-leverage latency wins (concept 17). CDNs also serve dynamic content and edge-computed results, not just static files. Use it as a DDoS/security layer as well as a performance layer. Follow best practices around security, caching optimization, and content optimization.

Diagram: https://assets.bytebytego.com/diagrams/0132-cdn.png (also https://assets.bytebytego.com/diagrams/0025-a-beginner-s-guide-to-cdn.png, https://assets.bytebytego.com/diagrams/0420-why-cdns-are-so-popular.png)

---

## 13. How a CDN works (request flow / DNS resolution)

**What it is.** The detailed end-to-end path a request takes when a CDN is in play, using the example of Bob in New York visiting an e-commerce site deployed in London.

**How it works.**
1. Bob types `www.myshop.com`; the browser checks the local DNS cache.
2. On a miss, the browser goes to the DNS resolver (usually in the ISP).
3. The resolver recursively resolves the name, ultimately asking the authoritative name server.
4. Without a CDN it returns the IP for `www.myshop.com`. With a CDN, the authoritative name server returns a CNAME/alias to `www.myshop.cdn.com` (the CDN's domain).
5. The resolver asks the authoritative name server (for the CDN) to resolve `www.myshop.cdn.com`.
6. It returns the domain of the CDN load balancer, `www.myshop.lb.com`.
7–8. The resolver asks the CDN load balancer to resolve `www.myshop.lb.com`; the LB picks an optimal edge server based on the user's IP, ISP, requested content, and server load, and returns that edge server's IP.
9. The resolver returns the IP to the browser.
10. The browser visits the CDN edge node (in NY) to load content. Edge servers cache **static** content (pages, images, videos) and **dynamic** content (edge-computing results).
11. On an edge cache miss, the request goes **up the CDN geo-hierarchy**: edge node → regional CDN node → central CDN node → and finally the origin (the London web server) if still not found. This tiered geographic deployment is the CDN distribution network.

**Architecture guidance.** The CNAME indirection is what lets the CDN's DNS/LB choose the nearest edge dynamically — your origin DNS just points at the CDN. Cache hierarchy (edge → regional → central → origin) means a cold edge doesn't necessarily pay full origin latency; tune TTLs and pre-warming so popular content stays hot at the edge. Both static and edge-computed dynamic content can be served from the edge.

Diagram: https://assets.bytebytego.com/diagrams/0230-how-cdn-works.png

---

## 14. Elasticsearch — fundamentals and use cases

*(Merges: how-do-we-learn-elasticsearch.md, top-6-elasticsearch-use-cases.md)*

**What it is.** Elasticsearch is a distributed, multitenant-capable full-text search engine built on the Apache Lucene library, with an HTTP web interface and schema-free JSON documents.

**How it works — fundamentals.**
- **Features** — real-time full-text search, an analytics engine, and distributed Lucene.
- **Core** — the heart of ES is its data structure and indexing: it builds a **term dictionary** using an **LSM Tree (Log-Structured Merge Tree)**. (An ES index is effectively a cache optimized for fast text retrieval — see concept 1.)

**How it works — use cases.**
- **Full-text search** — robust, scalable, fast search with complex queries at near-real-time; product search on e-commerce, full-text search on Wikipedia/StackOverflow.
- **Real-time analytics** — dashboards over live data (user activity, transactions, sensor outputs).
- **Machine learning** — with X-Pack, automatic anomaly/pattern/trend detection.
- **Geo-data applications** — geospatial indexing and search for mapping and location-based services.
- **Log and event data analysis** — aggregate, monitor, analyze logs; the core of the ELK stack (see concept 15).
- **SIEM (Security Information and Event Management)** — analyze security events in real time.
- Other: auto-completer, spell checker, business-intelligence analysis.

**Architecture guidance.** Use Elasticsearch when you need full-text relevance ranking, near-real-time search, or log/analytics aggregation that a relational DB does poorly. Understand the LSM-tree/term-dictionary model — it's write-optimized (append + merge) and drives indexing latency and disk behavior. Don't treat it as a source-of-truth database; it's a search/analytics index over data owned elsewhere.

Diagram: https://assets.bytebytego.com/diagrams/0182-elastic-search.jpeg (also https://assets.bytebytego.com/diagrams/0380-top-6-elasticsearch-use-cases.png)

---

## 15. ELK Stack for log management

**What it is.** ELK = **E**lasticsearch + **L**ogstash + **K**ibana, three open-source products that together form a popular, cost-reasonable log-analytics suite.

**How it works.**
- **Elasticsearch** — full-text search and analysis engine (Lucene core) that indexes and stores the data.
- **Logstash** — collects data from edge collectors, transforms it, and ships it to destinations.
- **Beats** — later-added lightweight agents installed on edge hosts to collect and ship logs (scales edge ingestion). Examples: Filebeat and Winlogbeat for logs, Packetbeat for network traffic.
- **Kibana** — visualization layer for search tools and dashboards.

**Workflow.**
1. Beats collects data from various sources.
2. Beats sends data to Logstash for aggregation and transformation; for massive data, add a message queue (Kafka) to decouple producers and consumers.
3. Logstash writes into Elasticsearch for indexing and storage.
4. Kibana builds on Elasticsearch to search and visualize the data.

**Architecture guidance.** ELK is the default open-source stack for centralized logging, troubleshooting, and monitoring. Use Beats (not Logstash directly) at the edge for lightweight collection. Insert Kafka between Beats/Logstash and downstream when volume is high, to buffer bursts and decouple producers from consumers so a slow indexer doesn't drop logs.

Diagram: https://assets.bytebytego.com/diagrams/0183-elk.jpg

---

## 16. Latency numbers you should know

**What it is.** Approximate order-of-magnitude latencies (based on Jeff Dean's numbers plus other benchmarks — not exact) that anchor performance intuition.

**How it works.**
- **L1 cache: 1 ns**, **L2 cache: 10 ns** — on the CPU chip; usually irrelevant unless working with hardware directly.
- **RAM access: 100 ns** — e.g. reading from Redis (in-memory) is ~100 ns.
- **Send 1KB over 1 Gbps network: 10 µs** — e.g. fetching 1KB from Memcached over the network.
- **Read from SSD: 100 µs** — e.g. RocksDB (disk-based K/V) read on SSD.
- **Database insert: 1 ms** — e.g. a PostgreSQL commit (store data, build index, flush logs).
- **HDD disk seek** — on the ladder between SSD read and cross-continent packet.
- **Send packet CA→Netherlands→CA: 100 ms** — e.g. a long-distance Zoom call.
- **Retry/refresh interval: 1–10 s** — e.g. monitoring refresh (~5–10 s default in Grafana).

Units: 1 ns = 10⁻⁹ s; 1 µs = 10⁻⁶ s = 1,000 ns; 1 ms = 10⁻³ s = 1,000 µs = 1,000,000 ns.

**Architecture guidance.** Memorize the ladder to reason about designs quickly: memory (~100 ns) is ~1000× faster than SSD (~100 µs), which is faster than a DB write (~1 ms), and cross-continent network (~100 ms) dwarfs everything local. This is why caching in RAM and putting content near users (CDN) matter, and why cross-region round trips should be minimized on any latency-sensitive path.

Diagram: https://assets.bytebytego.com/diagrams/0250-latency-numbers.jpg

---

## 17. Strategies to reduce latency

*(Merges: top-5-strategies-to-reduce-latency.md, low-latency-stock-exchange.md)*

**What it is.** General levers to cut latency in high-scale, user-facing systems — plus an extreme case study (a microsecond-latency stock exchange). Latency is revenue: Amazon found every 100 ms of latency cost ~1% in sales (~$5.7 billion in today's terms).

**How it works — general strategies.**
- **Database indexing** — speed up lookups.
- **Caching** — serve from memory instead of recomputing/re-fetching.
- **Load balancing** — spread load to avoid hotspots.
- **CDN** — serve content near users.
- **Async processing** — move non-critical work off the request path.
- **Data compression** — shrink payloads to cut transfer time.

**How it works — extreme case (stock exchange, microsecond latency).** Guiding principle: *do less on the critical path* — fewer tasks, less time per task, fewer network hops, less disk usage. The critical path is: order enters the order manager → mandatory risk checks → order matched and execution sent back → execution leaves the order manager. Everything non-critical is removed from that path. The design:
- Deploy all components in a single giant server (no containers).
- Use shared memory as an event bus between components (no hard disk).
- Key components (Order Manager, Matching Engine) are single-threaded on the critical path, each pinned to a CPU — so **no context switch** and **no locks**.
- The single-threaded application loop executes tasks one by one in sequence; other components listen on the event bus and react.

**Architecture guidance.** For typical web systems, apply the six general levers — indexing, caching, load balancing, CDN, async, compression — most give large wins cheaply. For ultra-low-latency systems, invert normal cloud practice: collapse network hops (single box, shared-memory bus), eliminate disk and locks, pin threads to CPUs to kill context switches, and ruthlessly strip anything non-essential off the critical path. Async processing is the general-purpose version of "get non-critical work off the path."

Diagram: https://assets.bytebytego.com/diagrams/0375-top-5-strategies-to-reduce-latency.png (also https://assets.bytebytego.com/diagrams/0265-low-latency-stock-exchange.jpg)

---

## 18. Application performance — API, frontend, and website metrics

*(Merges: top-5-common-ways-to-improve-api-performance.md, how-to-load-your-websites-at-lightning-speed.md, top-9-website-performance-metrics-you-cannot-ignore.md)*

**What it is.** Concrete techniques and metrics for API, frontend, and overall website performance.

**How it works — 5 ways to improve API performance.**
1. **Result pagination** — stream large result sets back to the client instead of returning them whole.
2. **Asynchronous logging** — write logs to a lock-free buffer and return immediately; flush to disk periodically to cut I/O overhead.
3. **Data caching** — serve frequently accessed data from a cache (e.g. Redis) checked before the DB.
4. **Payload compression** — compress requests/responses (e.g. gzip) to shrink transfer time.
5. **Connection pooling** — reuse a pool of open DB connections instead of opening/closing per request; the pool manages connection lifecycle.

**How it works — 8 frontend performance tips.** Compression (shrink files before transmission); selective rendering/windowing (render only visible items, e.g. virtualized lists); modular architecture with code splitting (many small bundles); priority-based loading (prioritize above-the-fold/essential resources); pre-loading (fetch before requested); tree shaking / dead-code removal; pre-fetching (proactively fetch/cache likely-needed resources); dynamic imports (load modules on user action to cut initial load).

**How it works — 9 website performance metrics.** Load time; **TTFB** (time to first byte — indicates server's ability to handle traffic); request count (fewer = feels faster); **DCL** (DOMContentLoaded — full HTML loaded, excludes CSS/assets); time to above-the-fold load; **FCP** (First Contentful Paint — first pixel painted); page size (bigger = slower); **RTT** (round-trip time — reducing it is key); render-blocking resources (more = greater delay).

**Architecture guidance.** On the API side, caching + compression + connection pooling are the highest-leverage server wins; pagination and async logging protect responsiveness under load. On the frontend, ship less JS (code splitting, tree shaking, dynamic imports) and render less (windowing), then prioritize above-the-fold content. Drive optimization with the metrics: watch TTFB for server health, FCP/above-the-fold for perceived speed, and page size/request count/render-blocking resources for load weight. Reducing RTT (fewer/nearer round trips — see CDN, concept 12) underpins most of these.

Diagram: https://assets.bytebytego.com/diagrams/0001-how-to-improve-api-performance.png (also https://assets.bytebytego.com/diagrams/0198-frontend-performance-cheatsheet.png, https://assets.bytebytego.com/diagrams/0021-must-know-website-performance-metrics.png)

---

## Sources

29 source files:

1. a-beginner's-guide-to-cdn-content-delivery-network.md
2. cache-miss-attack.md
3. cache-systems-every-developer-should-know.md
4. how-can-cache-systems-go-wrong.md
5. how-can-redis-be-used.md
6. how-do-big-keys-impact-redis-persistence.md
7. how-do-we-learn-elasticsearch.md
8. how-does-cnd-work.md
9. how-does-redis-persist-data.md
10. how-redis-architecture-evolve.md
11. how-to-load-your-websites-at-lightning-speed.md
12. learn-cache.md
13. low-latency-stock-exchange.md
14. memcached-vs-redis.md
15. most-popular-cache-eviction.md
16. the-ultimate-redis-101.md
17. things-to-consider-when-using-cache.md
18. top-5-caching-strategies.md
19. top-5-common-ways-to-improve-api-performance.md
20. top-5-strategies-to-reduce-latency.md
21. top-6-elasticsearch-use-cases.md
22. top-8-cache-eviction-strategies.md
23. top-9-website-performance-metrics-you-cannot-ignore.md
24. what-are-the-top-caching-strategies.md
25. what-is-cdn-content-delivery-network.md
26. what-is-elk-stack-and-why-is-it-so-popular-for-log-management.md
27. which-latency-numbers-should-you-know.md
28. why-are-content-delivery-networks-cdn-so-popular.md
29. why-is-redis-so-fast.md

---

## Data Is Cached Everywhere (cache layers across an architecture)  _(recovered from pre-migration README, Dec 2023 — dropped, no current guide)_

**What it is** — A map of every layer where data gets cached along a typical request flow — caching is not one component but many stacked layers.

**How it works** — Caches along the flow:
1. **Client apps** — browser caches HTTP responses per the expiry policy in the HTTP header; repeat requests hit the browser cache first.
2. **CDN** — caches static web resources near the client.
3. **Load balancer** — can cache resources too.
4. **Messaging infra** — brokers persist messages to disk; per retention policy, data is cached in Kafka clusters for a period.
5. **Services** — multiple cache levels: CPU cache → memory → optional second-level on-disk cache.
6. **Distributed cache** — Redis holds key-value pairs in memory for multiple services; far better read/write than the DB.
7. **Full-text search** — Elasticsearch indexes a copy of data for document/log search.
8. **Database internal caches** — WAL (written before B-tree index build), buffer pool (cached query results in memory), materialized views (pre-computed results), transaction log, replication log.

**Architecture guidance** — When optimizing latency, reason about *which* layer should absorb the read, not just "add a cache." Each layer trades freshness for speed; invalidation complexity compounds across layers.

Diagram (historical): `images/where do we cache data.jpeg`

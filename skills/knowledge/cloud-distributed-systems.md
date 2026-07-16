# Cloud & Distributed Systems

Deep-dive knowledge for developers making architecture decisions across cloud platforms (AWS/Azure/GCP), scalability, resiliency, distributed-systems patterns, and system-design fundamentals. Sourced from ByteByteGo's system-design-101 collection.

## Concept index

1. Cloud evolution & the IaaS/PaaS/Cloud-Native ladder
2. What is Cloud Native (4 aspects + adoption roadmap)
3. Scalability strategies & architectural scalability
4. Scaling a website to millions of users (evolution path)
5. The Fantastic Four: Scalability, Availability, Reliability, Performance
6. High availability architectures & redundancy models
7. Fault-tolerant system design principles
8. Resiliency patterns (8 cloud design patterns)
9. Retry strategies & backoff
10. Web request error handling (client + server flow control)
11. Idempotency (top 6 use cases)
12. Distributed locks (top 6 use cases)
13. Node failure detection (heartbeat mechanisms)
14. Distributed system patterns (top 7)
15. Cloud messaging patterns (top 6)
16. Architectural patterns for data & communication flow (top 9)
17. Event sourcing
18. Unique ID generators in distributed systems (merged)
19. Data partitioning: vertical vs horizontal (sharding)
20. CAP, BASE, SOLID, KISS
21. Trade-offs in system design (top 5)
22. System design cheat sheets & blueprint (merged)
23. System design building blocks
24. AWS Lambda internals & performance (merged)
25. AWS services: landscape, evolution & what to learn (merged)
26. Typical AWS network architecture
27. Azure services
28. Cloud comparison & load balancer & monitoring cheat sheets (merged)
29. Big data pipeline across clouds
30. Cloud cost reduction & hidden costs (merged)
31. Cloud disaster recovery (RTO/RPO)
32. Infrastructure as Code & configuration management (merged)
33. Monorepo vs Microrepo
34. Amazon's build system (Brazil)
35. The 12-Factor App
36. Leap seconds & time in distributed systems
37. 25 foundational distributed-systems papers

(37 concepts covering 49 source files)

---

## 1. Cloud evolution & the IaaS/PaaS/Cloud-Native ladder

**What it is.** The two-decade progression that produced today's abstraction layers: virtualization → IaaS → PaaS → containers → cloud native.

**How it works.** Timeline of pivotal milestones: 2001 VMware (virtualization via hypervisor); 2006 AWS (IaaS); 2009 Heroku (PaaS); 2010 OpenStack (open-source IaaS); 2011 CloudFoundry (open-source PaaS); 2013 Docker (containers); 2015 CNCF / Cloud Native Computing Foundation (cloud native). Each layer raises the abstraction ceiling — you manage less of the stack and ship more application.

**Architecture guidance.** Pick your rung by how much undifferentiated ops you want to own: IaaS when you need control over OS/networking; PaaS to skip infra plumbing; containers + orchestration when you need portability and dense packing; serverless when you want zero server management. Higher rungs trade control for velocity.

Diagram: https://assets.bytebytego.com/diagrams/0147-cloud-evolution.png

## 2. What is Cloud Native

**What it is.** Building and running scalable applications on public/private/hybrid clouds using technologies designed to leverage cloud features, making apps resilient to load and easy to scale.

**How it works.** Four aspects: (1) **Development process** — waterfall → agile → DevOps; (2) **Application architecture** — monolith → microservices (small services adaptive to limited container resources); (3) **Deployment & packaging** — physical servers → virtual servers (~2000, for latency-tolerant apps) → Docker images in containers; (4) **Application infrastructure** — self-hosted → cloud infrastructure.

The adoption roadmap (from the transform-to-cloud-native diagram) spans a 6-part **action spectrum**: App Definition Development, Orchestration & Management, Runtime, Provisioning, Observability, Serverless. The **adoption roadmap** (pixel-read from diagram) orders concrete steps: (1) Containerization → (2) CI/CD → (3) Orchestration → (4) Observability → (5) Service Proxy/Discovery/Mesh → (6) Networking → (7) Distributed Storage → (8) Streaming/Messaging → (9) Container Registration → (10) Software Distribution. Note from diagram: "a lot of companies are at Step 4" (observability).

**Architecture guidance.** Treat cloud-native adoption as a staged roadmap, not a big bang — containerize and get CI/CD solid before chasing service mesh or serverless. Observability (step 4) is the common stall point; invest there early because you can't operate microservices you can't see.

Diagram: https://assets.bytebytego.com/diagrams/0413-what-is-cloud-native.png · https://assets.bytebytego.com/diagrams/0149-how-doe-we-adopt-cloud-native.png

## 3. Scalability strategies & architectural scalability

**What it is.** Scalability = handling increased workload without losing performance, achieved by repeatedly applying a *cost-effective* strategy. It becomes hard past the point where the scaling strategy stops being financially viable.

**How it works.** Eight must-know strategies: **Stateless services** (no server-specific data → easy to scale); **Horizontal scaling** (add servers to share load); **Load balancing** (distribute requests evenly); **Auto scaling** (adjust resources to real-time traffic); **Caching** (offload DB, absorb repetitive requests); **DB replication** (scale reads + redundancy); **DB sharding** (scale writes and reads); **Async processing** (offload heavy tasks to background workers).

Three main **bottlenecks**: centralized components (single point of failure), high-latency components (time-consuming operations), tight coupling (hard to scale). Counter with the principles of **statelessness, loose coupling, and asynchronous processing**. Core techniques: load balancing, caching, event-driven processing, sharding.

**Architecture guidance.** Design stateless first — it unlocks every other horizontal technique. Attack bottlenecks in order: statelessness → load balance → cache → shard. Sharding is the last resort (adds operational complexity); exhaust caching and read replicas first. Vertical scaling has a hard ceiling.

Diagram: https://assets.bytebytego.com/diagrams/0013-8-must-know-strategies-to-scale-your-system.png · https://assets.bytebytego.com/diagrams/0293-a-crash-course-on-architectural-scalability.png

## 4. Scaling a website to millions of users (evolution path)

**What it is.** The canonical evolution of an eCommerce site from single-server monolith to microservices, using an inventory service and a user service as examples.

**How it works.** Step 1: split app server and DB onto separate machines. Step 2: deploy a cluster of app servers. Step 3: add a load balancer to route evenly across app servers. Step 4: separate reads/writes — frequent reads go to read replicas, boosting write throughput. Step 5: when one DB can't hold both inventory and user tables, choose vertical partition (add CPU/RAM — hard limit), horizontal partition (add DB servers), or a caching layer to offload reads. Step 6: modularize into services → service-oriented / microservice architecture.

**Architecture guidance.** This is a checklist of *when* each technique earns its keep — don't pre-apply step 5 sharding when a read replica (step 4) still has headroom. Each step is triggered by a specific bottleneck; scale reactively at the layer that's actually saturated.

Diagram: https://assets.bytebytego.com/diagrams/0322-scale-to-million.jpg

## 5. The Fantastic Four of system design

**What it is.** The four most critical properties of successful systems: **Scalability** (handle more load without perf loss), **Availability** (always ready, minimal downtime), **Reliability** (consistently correct results), **Performance** (carry out tasks at expected rate under peak load with available resources).

**Architecture guidance.** These four are frequently in tension (see #21 Trade-offs). Name your target explicitly per property (e.g., "4-nines availability", a p99 latency budget) before designing — they drive different mechanisms and you can't max all four at once.

Diagram: https://assets.bytebytego.com/diagrams/0357-who-are-the-fantastic-four-of-system-design.png

## 6. High availability architectures & redundancy models

**What it is.** Availability (per CAP's Eric Brewer) = all non-failing nodes return a reasonable response within a reasonable time (no error/timeout). Design targets are stated in nines: "4-nines" = 99.99% = only 52.5 min downtime/year (the cheat-sheet notes 99.99% ≈ 8.64 seconds/day). Availability guarantees a response, not the freshest data.

**How it works.** Turning a single-node "Product Inventory" into a resilient double-node setup:
- **Primary-Backup**: backup is standby, data replicated primary→backup; failover is **manual**; backup may waste hardware.
- **Primary-Secondary**: secondary also serves reads (balances read load); replication latency means secondary reads can be stale.
- **Primary-Primary**: both handle read/write, data replicated both ways; increases throughput but risky — concurrent updates to the same product yield unpredictable final state. Use with caution.

Concrete math from source: two EC2 nodes at 90% availability each → double-node architecture raises availability from 90% to 99%.

Redundancy variants (from the cheat sheet): **Hot-hot** (both instances process same input, both emit output → downstream must dedupe); **Hot-warm** (both receive input, only hot emits; warm takes over on failure); **Single-leader cluster** (leader receives, replicates to replicas); **Leaderless cluster** (any write replicates; valid data when write-quorum + read-quorum > total nodes).

**Architecture guidance.** Primary-Secondary is the safe default (read scaling + simple failover). Reach for Primary-Primary only when you can partition writes so two nodes never touch the same key. Hot-hot maximizes availability but forces downstream dedup — pair it with idempotency (#11). Choose leaderless quorum only when you can tolerate eventual consistency.

Diagram: https://assets.bytebytego.com/diagrams/0211-high-availability.jpg · https://assets.bytebytego.com/diagrams/0351-system-design-cheat-sheet.png

## 7. Fault-tolerant system design principles

**What it is.** Six principles for high availability/reliability: **Replication** (multiple copies of data/services across nodes/locations), **Redundancy** (spare components that take over on failure), **Load Balancing** (spread traffic so no single server is a SPoF), **Failover Mechanisms** (auto-switch to standby when primary fails), **Graceful Degradation** (operate at reduced functionality rather than fail completely), **Monitoring & Alerting** (continuous health/performance monitoring with anomaly alerts).

**Architecture guidance.** Replication + redundancy give you spare capacity; failover + monitoring make it *usable* (detection is worthless without automatic switching). Graceful degradation is the cheapest big win — decide up front which features can be shed under load (e.g., serve stale cache, disable recommendations) rather than 500-ing the whole page.

Diagram: https://assets.bytebytego.com/diagrams/0139-cheat-sheet-for-fault-tolerant-systems.png

## 8. Resiliency patterns

**What it is.** Eight cloud design patterns to reduce damage from failures, motivated by the observation that large incidents usually start from something small snowballing.

**How it works.** **Timeout** (cap wait time), **Retry** (re-attempt transient failures), **Circuit breaker** (stop calls after error threshold, recover gradually), **Rate limiting** (cap request frequency), **Load shedding** (drop excess load to protect the core), **Bulkhead** (isolate resources so one failure doesn't sink everything), **Back pressure** (signal upstream to slow down), **Let it crash** (fail fast and restart clean). The source stresses these are combined, not used alone — you must understand why, how, and each one's limits.

**Architecture guidance.** Layer them: timeout + retry-with-backoff (#9) at the call site, circuit breaker to stop retry storms, bulkhead to contain blast radius, rate limiting + load shedding at the edge. Retry without a circuit breaker amplifies outages. "Let it crash" pairs with fast startup and stateless processes (#35).

Diagram: https://assets.bytebytego.com/diagrams/0316-reliciency-patterns.jpg

## 9. Retry strategies & backoff

**What it is.** Four strategies for retrying transient errors and network instability.

**How it works.**
- **Linear backoff**: progressively increasing fixed interval. Simple; but risks resource contention / "retry storms" under high concurrency.
- **Linear jitter backoff**: linear growth + random jitter to desynchronize retries across instances. Better, but base grows only linearly so synchronized retries can still happen.
- **Exponential backoff**: 1s → 2s → 4s → 8s … up to a max. Strongly reduces load and collisions; suited to high-load environments. Downside: can over-delay when a quick retry would have worked.
- **Exponential jitter backoff**: exponential growth + jitter (additive or multiplicative). Best collision reduction; jitter can occasionally cause longer-than-needed delays.

**Architecture guidance.** Default to **exponential backoff with jitter** for anything hitting a shared dependency — it's the standard AWS/Google recommendation and prevents thundering herds. Always cap the number of retries and the max delay. Only retry idempotent operations (#11) or ones guarded by an idempotency key.

Diagram: https://assets.bytebytego.com/diagrams/0229-how-do-we-retry-on-failures.png

## 10. Web request error handling (client + server flow control)

**What it is.** How to handle HTTP errors on the browser side and protect the server when clients misbehave.

**How it works.** Client rules: **4XX → do not retry** (client's fault, retrying won't help); **5XX → retry carefully** using exponential backoff (increasing latency between retries + a cap on retry count). Since not all clients retry gracefully, the server defends itself with a **flow control gateway** in front, providing: **Rate limiter** (token bucket or leaky bucket — limits request frequency) and **Circuit breaker** (halts flow immediately when error threshold exceeded; after a timeout admits limited traffic, then ramps back to full if healthy).

**Architecture guidance.** Never trust clients to back off — put the rate limiter + circuit breaker at the gateway so one bad client can't take down the fleet. Distinguish token bucket (allows bursts up to bucket size) from leaky bucket (smooths to a constant rate). Remaining errors after backoff + gateway are real bugs to fix, not to paper over with more retries.

Diagram: https://assets.bytebytego.com/diagrams/0144-client-handle-error.png

## 11. Idempotency

**What it is.** The property that an operation can be applied multiple times without changing the result beyond the first application — essential wherever operations may be retried or executed more than once.

**How it works.** Top 6 use cases: (1) **RESTful API requests** — use idempotent methods (PUT, DELETE) so retries don't duplicate effects; (2) **Payment processing** — retries/network issues must not double-charge; (3) **Order management** — resubmission yields one order, no duplicate inventory deduction; (4) **Database operations** — reapplying a transaction doesn't change state further; (5) **User account management** — retried registration doesn't create duplicate accounts, repeated password-reset yields a single reset; (6) **Distributed systems & messaging** — reprocessing a queued message doesn't duplicate side effects.

**Architecture guidance.** Idempotency is the enabler for safe retries (#9), at-least-once messaging (#15 competing consumers), and hot-hot redundancy (#6). Implement with an **idempotency key** (client-supplied token) deduplicated at the server, or design operations to be naturally idempotent (set-to-value, not increment). Any endpoint behind a retrying gateway needs it.

Diagram: https://assets.bytebytego.com/diagrams/0377-top-6-cases-of-leveraging-idempotency.png

## 12. Distributed locks

**What it is.** A mechanism ensuring mutual exclusion across a distributed system (multiple machines).

**How it works.** Top 6 use cases: **Leader election** (only one node is leader at a time), **Task scheduling** (a scheduled task runs on exactly one worker, no duplicate execution), **Resource allocation** (one process at a time accesses a shared file system / socket / device), **Microservices coordination** (coordinated cross-service/cross-DB updates happen in controlled order), **Inventory management** (accurate stock levels when many users buy the same item concurrently), **Session management** (a user session modified by one server at a time).

**Architecture guidance.** Distributed locks are correctness tools, not performance tools — they serialize and thus limit throughput. Prefer idempotency (#11) or single-writer partitioning where possible; use a lock only when true mutual exclusion is required. Common implementations: Redis (Redlock), ZooKeeper/etcd. Always set a lease/TTL so a crashed holder can't deadlock the system, and design for the lock service itself failing.

Diagram: https://assets.bytebytego.com/diagrams/0383-top-6-use-cases-of-distributed-lock.png

## 13. Node failure detection (heartbeat mechanisms)

**What it is.** Heartbeat mechanisms monitor health/status of components to detect node failures.

**How it works.** Six types: **Push-based** (node periodically sends a signal; missing signals within an interval → assumed failed; simple but network congestion causes false positives); **Pull-based** (central monitor pulls status from nodes; less traffic, higher detection latency); **Heartbeat with health check** (embeds CPU/memory/app metrics for nuanced decisions; more complexity/overhead); **Heartbeat with timestamps** (detect network delays, not just liveness); **Heartbeat with acknowledgement** (receiver acks → confirms both sender liveness and the network path); **Heartbeat with quorum** (used in consensus like Paxos/Raft; a majority establishes/maintains quorum for decisions; adds complexity managing membership changes).

**Architecture guidance.** Push is the simplest default but tune intervals/thresholds to avoid false positives during congestion — a too-aggressive timeout causes flapping. Use ack-based when the *path* matters (partitions), quorum-based when detection feeds consensus/leader election. Combine timestamps to distinguish "slow" from "dead."

Diagram: https://assets.bytebytego.com/diagrams/0370-top-6-heartbeat-detection-mechanisms.png

## 14. Distributed system patterns (top 7)

**What it is.** Seven most-used patterns: **Ambassador** (sidecar proxy handling cross-cutting concerns like logging/monitoring/retries on behalf of a service), **Circuit Breaker** (see #8), **CQRS** (Command Query Responsibility Segregation — separate read and write models), **Event Sourcing** (see #17), **Leader Election** (elect one coordinator, often via distributed lock #12), **Publisher/Subscriber** (decouple producers from consumers via a broker), **Sharding** (horizontal partitioning, see #19).

**Architecture guidance.** Ambassador keeps resilience logic out of business code (implemented as a sidecar in a service mesh). CQRS pairs naturally with event sourcing when read and write load/shape diverge sharply — but it adds a second model to maintain, so only split when a single model is genuinely bottlenecked. These patterns compose: leader election uses locks; pub/sub decouples for scaling.

Diagram: https://assets.bytebytego.com/diagrams/0119-top-7-most-used-distributed-system-patterns.png

## 15. Cloud messaging patterns (top 6)

**What it is.** Six patterns for service-to-service communication.

**How it works** (flows confirmed from diagram):
- **Asynchronous Request-Reply**: client calls API synchronously, triggers a long-running backend task; API returns **HTTP 202 (Accepted)** with a status endpoint; client polls (GET → 200 when done) then fetches the resource URI. Provides determinism for long tasks; decouples backend from frontend clients.
- **Publisher-Subscriber**: broker decouples senders from consumers; sender doesn't block for a response. Use for cross-platform integration, deferred/scheduled processing, decoupling.
- **Claim Check**: store the large payload in a database, transmit only a reference; consumer retrieves payload later. Saves bandwidth on large messages.
- **Priority Queue**: higher-priority requests processed before lower-priority ones.
- **Saga**: manage data consistency across services without distributed transactions (which don't scale). Diagram shows the compensating-transaction flow: Book Car → Book Hotel → Book Flight, each with a compensating Cancel Car / Cancel Hotel / Cancel Flight that unwinds on failure. Good for complex workflows + separation of concerns.
- **Competing Consumers**: multiple consumers pull from the same channel concurrently, no coordination needed. Gives at-least-once delivery, improves reliability/throughput — but **cannot guarantee message ordering**.

**Architecture guidance.** Use async request-reply when a call can exceed HTTP timeout budgets. Claim check when payloads are large (images/video) — brokers throttle on message size. Saga is the microservices answer to "no 2PC across services"; you must write compensating actions and make them idempotent (#11). Competing consumers scale throughput but if ordering matters, partition by key or use a single consumer per key.

Diagram: https://assets.bytebytego.com/diagrams/0378-top-6-cloud-messaging-patterns.png

## 16. Architectural patterns for data & communication flow (top 9)

**What it is.** Nine integration patterns for how components exchange data.

**How it works.** **Peer-to-Peer** (direct communication, no central coordinator); **API Gateway** (single entry point for all client requests to backend services); **Pub-Sub** (decouple publishers from subscribers via a broker); **Request-Response** (client sends request, waits for response — most fundamental); **Event Sourcing** (store state changes as a sequence of events); **ETL** (extract from multiple sources, transform to structured format, load into a destination DB); **Batching** (accumulate data over time / to a threshold, then process as one group); **Streaming Processing** (continuous real-time ingestion/processing/analysis of data streams); **Orchestration** (a central orchestrator manages interactions between services to run a workflow/business process).

**Architecture guidance.** Request-response for low-latency synchronous calls; pub-sub/streaming for decoupling and real-time fan-out; batching for throughput-efficient bulk work (trades latency for cost). Orchestration (central coordinator) vs choreography (pub-sub events) is the key microservices decision — orchestration is easier to reason about and debug; event-driven choreography scales looser coupling but is harder to trace.

Diagram: https://assets.bytebytego.com/diagrams/0387-top-9-system-integrations.png

## 17. Event sourcing

**What it is.** A paradigm shift from persisting *states* to persisting *events*; the event store is the source of truth. State/views are derived by replaying or denormalizing events.

**How it works.** Three real examples: (1) **New York Times** stores every article/image/byline since 1851 in an event store; raw data is denormalized into different views fed into ElasticSearch nodes for search. (2) **CDC (Change Data Capture)** — a connector pulls data from tables, transforms rows into events, pushes to Kafka; sinks consume from Kafka. (3) **Microservice connector** — a shopping-cart service emits add/remove events; Kafka acts as the event store; fraud, billing, and email services each consume events and derive their own domain model independently.

**Architecture guidance.** Choose event sourcing when you need a full audit trail, temporal queries ("state as of date X"), or to derive many read models from one write stream (pairs with CQRS #14). Costs: events are append-only and immutable, replay/snapshotting complexity, and eventual consistency of derived views. Consumers must be idempotent (#11) because events may be reprocessed.

Diagram: https://assets.bytebytego.com/diagrams/0037-use-cases-for-event-sourcing.png

## 18. Unique ID generators in distributed systems (merged)

*Merges: explaining-5-unique-id-generators-in-distributed-systems.md, unique-id-generator.md.*

**What it is.** Strategies to generate globally unique IDs for backends (social media IDs, etc.). Common requirements for such IDs: globally unique, roughly time-sorted, numeric only, 64 bits, highly scalable, low latency.

**How it works** (comparison matrix pixel-read from diagram — columns: ordered / simplicity / indexable / uniqueness / in-process / SPoF):
- **UUID** — 128 bits; simple, no network call. But not sequential (inefficient DB indexing) and doesn't guarantee global uniqueness (rare conflicts possible). Matrix: ordered No, simplicity Yes, indexable Hard, uniqueness Yes, in-process Yes, SPoF No.
- **Snowflake** — components: **SignBit 1 bit + Timestamp 41 bits + MachineID 10 bits + SerialNumber 12 bits** (first/sign bit unused to keep IDs positive). No network call to an ID service → fast and scalable; data-center ID can be folded into MachineID for global uniqueness. Matrix: ordered Roughly, simplicity No, indexable Yes, uniqueness Yes, in-process Yes, SPoF No.
- **DB auto-increment** — leverages DB transaction management for concurrency; unique within one table. Downsides: network round-trip, and exposes business data (e.g., sequential user IDs leak total user count to competitors). Matrix: ordered Yes, indexable Yes, uniqueness Yes (per table), in-process No, SPoF Yes.
- **DB segment** — fetch IDs from the DB in batches, cache them in ID servers (each server owns a segment, e.g. server1 [1,1000], server2 [1001,2000]); greatly reduces DB I/O pressure. Matrix: ordered Yes, indexable Yes, in-process No, SPoF No.
- **Redis** — use INCR/INCRBY on a key; in-memory so faster than a DB. Matrix: indexable Yes, uniqueness Yes, in-process No, SPoF Yes.

**Architecture guidance.** Snowflake is the go-to when you need 64-bit, roughly-sorted, high-throughput IDs without a network hop (Twitter's original use case). UUID when simplicity beats index efficiency and you never sort by ID. DB auto-increment only for single-DB, low-scale, non-sensitive IDs. DB segment when you want DB-backed uniqueness without per-ID round trips. Redis INCR for speed but mind it as a SPoF (needs HA). Roughly-time-sorted IDs matter for index locality and pagination.

Diagram: https://assets.bytebytego.com/diagrams/0006-explaining-5-unique-id-generators-in-distributed-systems.png · https://assets.bytebytego.com/diagrams/0105-id-generator.png

## 19. Data partitioning: vertical vs horizontal (sharding)

**What it is.** Two strategies to divide data into separately accessible partitions in large-scale apps.

**How it works.** **Vertical partitioning** — move some *columns* into new tables; each table has the same rows, fewer columns. **Horizontal partitioning (sharding)** — divide a table into smaller tables; each is a separate data store with the same columns, fewer rows. Routing algorithms decide which shard stores a row: **range-based** (ordered columns like int/timestamp — e.g. User IDs 1–2 → shard 1, 3–4 → shard 2) and **hash-based** (hash of columns — e.g. `UserID mod 2`: IDs 1,3 → shard 1, IDs 2,4 → shard 2). Benefits: enables horizontal scaling (add machines), shortens response time (fewer rows scanned). Drawbacks: ORDER BY becomes complex (fetch from multiple shards + sort in app code); uneven distribution / hotspots.

**Architecture guidance.** Range-based sharding gives efficient range queries but is prone to hotspots (recent timestamps hammer the newest shard); hash-based spreads evenly but kills range queries. Pick a shard key with high cardinality and even access. Cross-shard joins/sorts push work into the app — avoid queries that span shards. Vertical partitioning is a lighter first step (split hot/cold columns) before committing to sharding.

Diagram: https://assets.bytebytego.com/diagrams/0402-vertical-partitioning-vs-horizontal-partitioning.png

## 20. CAP, BASE, SOLID, KISS

**What it is.** Four foundational acronyms in system/software design.

**How it works.**
- **CAP**: a distributed data store can provide only two of three — **C**onsistency (every read gets the most recent write or an error), **A**vailability (every request gets a response), **P**artition tolerance (operates despite network faults). The source flags the theorem as criticized for being too narrow: network faults are *guaranteed* in distributed systems, so you must handle partitions regardless (cites Kleppmann's "Please stop calling databases CP or AP").
- **BASE**: ACID is too strict for NoSQL; BASE chooses **availability over consistency** and states the system will be **eventually consistent**.
- **SOLID** (OOP): **SRP** (one responsibility per unit), **OCP** (open for extension, closed for modification), **LSP** (subclass substitutable for base class), **ISP** (many specific interfaces over one fat one), **DIP** (depend on abstractions to decouple).
- **KISS**: "Keep it simple, stupid" (U.S. Navy, 1960) — most systems work best kept simple.

**Architecture guidance.** Because partitions are unavoidable, CAP in practice is a C-vs-A choice *during a partition*: pick consistency (reject/error) or availability (serve possibly-stale, i.e. BASE). Financial/inventory writes lean consistent; feeds/social lean available. SOLID keeps services independently deployable; KISS is the counterweight to every speculative abstraction.

Diagram: https://assets.bytebytego.com/diagrams/0350-cap-base-solid-kiss.png

## 21. Trade-offs in system design (top 5)

**What it is.** "Everything is a trade-off; there is no right or wrong design." Five most important tensions: **Cost vs. Performance**, **Reliability vs. Scalability**, **Performance vs. Consistency**, **Security vs. Flexibility**, **Development Speed vs. Quality**.

**Architecture guidance.** Make these trade-offs explicit and per-context: a payment path optimizes reliability/consistency over speed; an internal analytics job optimizes cost over performance. Don't chase all axes — pick the two or three the business actually pays for and consciously spend the others.

Diagram: https://assets.bytebytego.com/diagrams/0376-top-5-trade-offs-in-system-designs.png

## 22. System design cheat sheets & blueprint (merged)

*Merges: a-cheat-sheet-for-system-designs.md, system-design-cheat-sheet.md, system-design-blueprint-the-ultimate-guide.md.*

**What it is.** Reference checklists for approaching a system design (interview or real).

**How it works.** **15 core design concepts** (cheat sheet): requirement gathering, system architecture, data design, domain design, scalability, reliability, availability, performance, security, maintainability, testing, UX design, cost estimation, documentation, migration plan.

**High-availability / throughput / scalability cheat sheet**: HA via redundancy (hot-hot, hot-warm, single-leader, leaderless — see #6). High throughput via caches (avoid slow I/O), more threads for compute-bound work (but too many degrade), async processing to isolate heavy components; measure with QPS/TPS. Scalability = extend for more volume (horizontal) or functionality (vertical); watch response time to decide when to scale.

**Blueprint** (end-to-end request flow, pixel-read from diagram): client → **DNS resolution** (authoritative nameserver → TLD nameserver → root nameserver) → ISP → **API Gateway** (input validation, auth, rate/throttle, flow control) → **Load Balancer** (multi-primary) → **Frontend servers** (in-memory connections for live streaming/chat) and **CDN/Edge servers** (global/regional/static) → **Backend servers** → **Message Dispatcher** → **Message Queue** → common **fan-out services** (recommendation, log-processing, search, analytics, notification, payment). Also shows a **distributed ID generator** (#18) and **distributed resource locking** (#12), plus upload-media path (object storage) and streaming chunk metadata table. Discussion points listed: load balancing, API gateway, communication protocols, CDN, database, cache, message queue, unique ID generation, scalability, availability, performance, security, fault tolerance & resilience.

**Architecture guidance.** Use the 15-concept list as a coverage checklist so you don't forget non-functional concerns (cost, migration, docs). The blueprint is a mental template: DNS → edge/CDN → gateway → LB → services → queue → fan-out. Start every design by stating HA/throughput/scalability targets in concrete numbers.

Diagram: https://assets.bytebytego.com/diagrams/0352-a-cheat-sheet-for-system-designs.png · https://assets.bytebytego.com/diagrams/0351-system-design-cheat-sheet.png · https://assets.bytebytego.com/diagrams/0324-system-design-blueprint.png

## 23. System design building blocks

**What it is.** Essential reusable components, in 6 categories.

**How it works.** **Distributed computing**: message queues (async, decouple services), distributed caching (in-memory frequent data), distributed task scheduler (coordinate task execution). **Scalability & performance**: scaling services (adjust capacity to demand), CDNs (serve content from geographically closer locations), consistent hashing (minimize key remapping when nodes join/leave). **Service management**: service discovery (find/communicate without hard-coded locations). **Networking & communication**: DNS (domain→IP), load balancer, API gateway (single entry point for microservices). **Data storage & management**: databases (structured data), object storage (images/videos/documents), sharding (horizontal partition), replication (copy to multiple nodes). **Observability & resiliency**: metrics, logging, tracing.

**Architecture guidance.** Consistent hashing is the key primitive behind scaling caches and shards without mass reshuffling — reach for it whenever nodes are added/removed dynamically. Service discovery + API gateway are prerequisites for microservices at scale. Treat observability (metrics/logs/traces) as a first-class building block, not an afterthought.

Diagram: https://assets.bytebytego.com/diagrams/0285-must-know-system-design-building-blocks.png

## 24. AWS Lambda internals & performance (merged)

*Merges: how-does-aws-lambda-work-behind-the-scenes.md, what-makes-aws-lambda-so-fast.md.*

**What it is.** How AWS Lambda (serverless, runs functions in response to events) works internally and why it's fast.

**How it works** (flows confirmed from diagrams):
- **Firecracker MicroVM** — the engine for all Lambda functions; a lightweight VMM written in **Rust**, using Linux KVM to create secure, fast-booting microVMs. Functions run in a sandbox (minimal Linux userland + common libs) as the execution environment on EC2 instances. Diagram shows isolation: KVM on bare-metal EC2 → per-customer Firecracker microVM → microVM kernel → Lambda sandbox → execution environment (customer function code, /tmp, layer code, runtime), with strict tenant isolation (Customer A vs Customer B).
- **Synchronous execution**: Frontend Worker → (1) Worker Manager asks the **Placement Service** to provision a sandbox on a host → (2) Worker Manager calls **Init** to download the Lambda package from S3 and set up the runtime → (3) Frontend calls **Invoke**.
- **Asynchronous execution**: Application Load Balancer → Frontend places the event on an internal **SQS** queue → a set of **pollers** poll the queue and move events onto a Frontend synchronously → then follows the sync path.
- **Assignment Service** manages execution environments; written in **Rust**, split into partitions with a **leader-follower** approach for HA; state written to an external journal log.
- **Managing state / speed techniques**: **Chunking** to store container images efficiently (block-level chunks across container layers); **convergent encryption** to secure shared data (append data to a chunk for a more robust per-chunk-key hash); **SnapStart** to cut cold starts by pre-initializing the execution environment (diagram: create exec environment → code download → start runtime & function init → resume snapshot, restore in ~1 second).

**Architecture guidance.** Lambda's speed comes from microVM isolation (secure multi-tenancy without full-VM cost) + image chunking + SnapStart. Use **synchronous** invoke for request/response APIs, **asynchronous** for fire-and-forget/event processing (SQS-backed, retried). Cold starts hurt latency-sensitive paths — enable SnapStart (JVM), keep packages small, and reuse execution environments (warm). Convergent encryption is why identical chunks dedupe across tenants.

Diagram: https://assets.bytebytego.com/diagrams/0249-lambda.jpg · https://assets.bytebytego.com/diagrams/0417-what-makes-aws-lambda-so-fast.png

## 25. AWS services: landscape, evolution & what to learn (merged)

*Merges: aws-services-cheat-sheet.md, aws-services-evolution.md, what-are-the-most-important-aws-services-to-learn.md.*

**What it is.** Orientation to AWS's breadth: it grew from a few services in 2006 (S3, EC2) to **200+ fully-featured services**, powering businesses in 190 countries, and remains market leader.

**How it works.** Evolution from foundational infrastructure → platforms → advanced capabilities (serverless, AI/ML, IoT, edge, quantum). The "most important services to learn" material frames a roadmap: foundational services (compute, storage, networking, database) first, then advanced categories (serverless architectures, DevOps, machine learning). Cheat sheets are visual maps to navigate the catalog by category and use case. Note from the evolution guide: announcement/preview year can differ from public release year.

**Architecture guidance.** Don't learn AWS breadth-first — anchor on the foundational quartet (EC2/compute, S3/storage, VPC/networking, RDS-DynamoDB/database), then branch into the categories your workload needs (Lambda for serverless, EMR/Redshift/Kinesis for data, SageMaker for ML). The cheat sheets are for *identifying the right tool*, not memorization.

Diagram: https://assets.bytebytego.com/diagrams/0082-aws-cloud-services-cheat-sheet.png · https://assets.bytebytego.com/diagrams/0081-aws-services-evolution.png · https://assets.bytebytego.com/diagrams/0280-most-important-aws-services.png

## 26. Typical AWS network architecture

**What it is.** A reference AWS network topology providing secure, scalable, highly available connectivity between the internet, remote workers, corporate data centers, and within AWS.

**How it works** (layout + 8 numbered paths, pixel-read from diagram). Core: **VPC** (logically isolated section of AWS Cloud where you launch resources in a virtual network you define) spanning multiple **AZs** (discrete data centers with redundant power/networking in a Region). Diagram shows two AZs, each with a **public subnet** (with NAT) and **private subnets** holding EC2 and an Aurora primary/replica pair. Numbered connectivity:
1. **Internet Gateway (IGW)** — doorway between VPC and internet (bidirectional).
2. **Client VPN Endpoint** — remote workers securely access AWS/on-prem over the internet.
3. **Virtual Gateway (VGW)** — Amazon-side VPN concentrator for Site-to-Site VPN to a corporate data center (via Direct Connect / Customer Gateway).
4. **VPC Peering** — connect two VPCs, route traffic via private IPv4/IPv6.
5. **Transit Gateway** — network transit hub connecting multiple VPCs, VPNs, and AWS accounts.
6. **VPC Endpoint (Gateway)** — privately connect VPC to supported services (e.g. DynamoDB, S3) via PrivateLink without IGW/VPN.
7. **VPC Endpoint (Interface)** — PrivateLink private connections to supported services (SNS, SQS, Lambda, CloudWatch) without IGW/VGW/NAT.
8. **SaaS PrivateLink Connection** — private connectivity to SaaS apps hosted on AWS or on-prem.

**Architecture guidance.** Keep app/DB tiers in **private subnets**, expose only what needs the internet via public subnets + NAT for egress. Use **VPC Endpoints/PrivateLink** to reach AWS services without traversing the internet (better security + no NAT/data-transfer surprises). **Transit Gateway** over pairwise VPC peering once you have more than a handful of VPCs (peering is non-transitive and O(n²)). Span multiple AZs for HA (Aurora primary in AZ1, replica in AZ2).

Diagram: https://assets.bytebytego.com/diagrams/0123-typical-aws-network-architecture.png

## 27. Azure services

**What it is.** Microsoft Azure — launched 2010, No. 2 in market share, a comprehensive flexible cloud ecosystem.

**How it works.** Supports traditional cloud apps plus emerging tech (AI, IoT, blockchain); continually enhances security, scalability, efficiency for enterprises and startups. The cheat sheet is a categorized introduction/quick reference to Azure's service catalog.

**Architecture guidance.** Thin guide — use the cheat sheet as an orientation map. Azure is the default when you're in the Microsoft/enterprise ecosystem (AD, .NET, Office integration); map its services to AWS equivalents category-by-category when comparing (see #28).

Diagram: https://assets.bytebytego.com/diagrams/0083-azure-cloud-services-cheat-sheet.png

## 28. Cloud comparison, load balancer & monitoring cheat sheets (merged)

*Merges: cloud-comparison-cheat-sheet.md, cloud-load-balancer-cheat-sheet.md, cloud-monitoring-cheat-sheet.md.*

**What it is.** Cross-provider reference sheets for choosing services in a multi-cloud world.

**How it works.** **Cloud comparison** — maps equivalent services across providers (2023 edition guest post). **Load balancer cheat sheet** — guides LB type selection by application traffic patterns, scalability requirements, and security considerations. **Monitoring cheat sheet** compares monitoring across the three major providers + open-source/3rd-party tools along these aspects: data collection, data storage, data analysis, alerting, visualization, reporting & compliance, automation, integration, feedback loops.

**Architecture guidance.** Pick the LB type from traffic shape: L4 for raw TCP/UDP throughput, L7 for HTTP routing/TLS/path-based rules, global vs regional for geographic distribution. For monitoring, cover all nine aspects — teams often nail collection/visualization but skip alerting thresholds and feedback loops. Use the comparison sheet to avoid provider lock-in by knowing the portable equivalents up front.

Diagram: https://assets.bytebytego.com/diagrams/0093-cloud-comparison-cheat-sheet.png · https://assets.bytebytego.com/diagrams/0094-cloud-load-balancer-cheatsheet.gif · https://assets.bytebytego.com/diagrams/0095-cloud-monitoring-cheat-sheet.png

## 29. Big data pipeline across clouds

**What it is.** The common 5-stage big-data pipeline and each cloud's services for it.

**How it works.** Lifecycle stages: **Ingestion** (collect from sources), **Data Lake** (store raw), **Computation** (process/analyze), **Data Warehouse** (store structured), **Presentation** (visualize/report).
- **AWS**: Kinesis (streaming) → S3 (storage) → EMR (processing) → Redshift (warehouse) → QuickSight (viz).
- **Azure**: Event Hubs (ingestion) → Data Lake Store → Databricks (processing) → Cosmos DB (warehouse) → Power BI (presentation).
- **GCP**: Pub/Sub (streaming) → Cloud Storage (data lake) → Dataproc & Dataflow (processing) → BigQuery (warehouse) → Data Studio (viz).

**Architecture guidance.** Map your pipeline to the 5 stages first, then pick per-stage services — you don't have to stay single-vendor per stage, but egress costs (#30) penalize cross-cloud data movement. BigQuery/Redshift/Synapse are the warehouse anchors; choose based on which cloud already holds your data lake to minimize transfer.

Diagram: https://assets.bytebytego.com/diagrams/0086-big-data-pipeline-cheatsheet-for-aws-azure-and-gcp.png

## 30. Cloud cost reduction & hidden costs (merged)

*Merges: cloud-cost-reduction-techniques.md, hidden-costs-of-the-cloud.md.*

**What it is.** Techniques to control cloud spend, plus the non-obvious charges that inflate bills.

**How it works.** **Reduction techniques**: reduce usage (right-scale volume — downsize instances, minimize storage, consolidate services); terminate idle resources (dormant instances/DBs/storage); right sizing (match instance size to demand); shut down resources off-peak (schedule/automate); reserve to reduce rate (Reserved Instances / Savings Plans; bonus: Spot Instances + lower-tier storage); optimize data transfers (compression, CDNs, intra-region transfers).

**Hidden costs (AWS examples)**: free-tier ambiguity (three free offering types, limits that when exceeded cost more than expected); Elastic IPs (5 free; extra ones billed hourly); **load balancers billed hourly even when idle** + data-transfer charges; **EBS billed per-GB-month for attached *and unattached* volumes**; **EBS snapshots orphaned after deleting a volume still bill**; S3 access charges (GET/LIST can exceed storage cost); **S3 partial/failed multipart uploads still bill for uploaded parts**; **data transfer *in* is free but *out* is expensive**.

**Architecture guidance.** The biggest silent leaks: unattached EBS volumes, orphaned snapshots, idle load balancers, and egress. Automate cleanup (lifecycle policies for incomplete multipart uploads, snapshot pruning) and audit for orphans. Commit to Reserved/Savings Plans for steady baseline load, Spot for interruptible batch. Keep data transfer intra-region and use CDNs to slash egress — data-out is the cost most designs ignore.

Diagram: https://assets.bytebytego.com/diagrams/0145-cloud-cost-reduction-techniques.png · https://assets.bytebytego.com/diagrams/0148-cloud-hidden-costs.png

## 31. Cloud disaster recovery (RTO/RPO)

**What it is.** DR planning anchored on two benchmarks: **RTO** (Recovery Time Objective — max acceptable downtime after a disaster) and **RPO** (Recovery Point Objective — max acceptable data loss, measured in time).

**How it works.** Four strategies, increasing in cost and decreasing in RTO/RPO:
- **Backup & Restore**: regular backups. RTO hours–days; RPO hours up to last backup.
- **Pilot Light**: crucial components kept ready-to-activate, scaled up on disaster. RTO minutes–hours; RPO depends on sync frequency.
- **Warm Standby**: semi-active environment with current data. RTO minutes–hours; RPO last few minutes/hours.
- **Hot Site / Multi-Site**: fully operational duplicate running parallel to primary. RTO almost immediate (minutes); RPO seconds.

**Architecture guidance.** Set RTO/RPO from business impact *first*, then pick the cheapest strategy that meets them — hot-site is expensive (you pay for a full parallel environment) so reserve it for revenue-critical systems. Backup & restore is fine for non-critical data. Pilot light / warm standby are the pragmatic middle ground for most workloads. Test failover regularly; an untested DR plan is a hypothesis.

Diagram: https://assets.bytebytego.com/diagrams/0050-cloud-disaster-recovery-strategies.png

## 32. Infrastructure as Code & configuration management (merged)

*Merges: a-cheatsheet-on-infrastructure-as-code-landscape.md, how-do-we-manage-configurations-in-a-system.md.*

**What it is.** Provisioning and configuring infrastructure through versioned, testable, reusable code rather than manual steps.

**How it works.** The IaC landscape progression: **Containerization** (Docker — deploy apps as code) → **Container orchestration** (Kubernetes — manage many containers) → **IaC** (define infra in source-controlled files with Terraform, AWS CloudFormation, Ansible — Ansible is more of a config tool) → **GitOps** (Git workflow + CI/CD to automate infra/config updates).

Traditional **configuration management** vs IaC: traditional keeps the desired state of provisioned items (servers, network devices, apps) via initial manual DevOps setup and step-by-step commands. **IaC** treats infra setup/changes as software development — automates provisioning, typically **declarative** (describe desired state), source-controlled (Terraform, CloudFormation, Chef, Puppet). IaC is the evolution toward automation, repeatability, and applying software-dev practices to infra.

**Architecture guidance.** Prefer **declarative** IaC (Terraform/CloudFormation) — describe the end state, let the tool reconcile, so it's idempotent and drift-detectable. Version everything and gate changes through CI/CD (GitOps) so infra changes are reviewed like code. Ansible/Chef/Puppet for config-on-instances; Terraform/CloudFormation for provisioning the instances themselves. Benefits: availability, scalability, repeatability, cost-effectiveness.

Diagram: https://assets.bytebytego.com/diagrams/0063-a-cheatsheet-on-infrastructure-as-code-landscape.png · https://assets.bytebytego.com/diagrams/0056-how-we-manage-configuration.png

## 33. Monorepo vs Microrepo

**What it is.** Two code-management strategies. Monorepo = almost all code in one repository (Google, Meta, Uber, Airbnb; also Linux, Windows historically). Microrepo = each service in its own repo (Amazon, Netflix — microservice ambassadors).

**How it works.** **Monorepo**: each service is a folder with its own BUILD config and OWNERS permission control; members own their folder; dependencies shared across the whole codebase so a version upgrade forces every codebase to upgrade together; standardized check-in / high-bar code review (Google) for coherent quality. Needs dedicated tooling to scale build speed (Google built **Bazel**, Meta built **Buck**; also Nix, Lerna). **Microrepo**: each service owns its repo, build config and permissions per-repo; dependencies controlled per-repo (upgrade on your own schedule); each team sets or adopts its own standards; scales faster for business but code quality can diverge and governance pain appears later. Rich per-language tooling (Maven/Gradle for Java, NPM for Node, CMake for C/C++).

**Architecture guidance.** Monorepo when you value atomic cross-service changes, uniform standards, and shared dependency versions — but you must invest in scaling tooling (Bazel/Buck). Microrepo when teams need independent release cadence and autonomy (fits microservices/service-per-repo) — accept eventual governance and consistency drift. The trade-off is coordination cost vs autonomy.

Diagram: https://assets.bytebytego.com/diagrams/0279-monorepo-microrepo.png

## 34. Amazon's build system (Brazil)

**What it is.** Brazil — Amazon's build system supporting its micro-repo-driven, team-owns-its-repos collaboration model (each team manages its own repositories for rapid innovation).

**How it works.** Developers write a simple build config declaring language, versioning, dependencies, major versions, and version-conflict resolution. **Local builds**: Brazil interprets the config as a **DAG (Directed Acyclic Graph)**, retrieves packages from the service's private **VersionSet** (e.g. `myservice-cpp-version-set`), generates language-specific build config, and runs the specific build tool to produce a versioned output artifact. A **VersionSet** is a collection of package versions giving a private space for a package + its dependencies; new dependencies must be merged in; a default VersionSet "live" is the public space anyone can publish to. **Remote builds**: the package builder service lets you pick a VersionSet and build targets (supports Amazon Linux on x86/x64/ARM), triggered manually or on commit to master; each build is snapshotted and artifacts versioned for consistency and reproducibility.

**Architecture guidance.** Brazil shows how to make a micro-repo world coherent: private VersionSets isolate each service's dependency graph while a shared "live" space enables reuse, and snapshotting every build guarantees reproducibility. The lesson for micro-repo orgs — invest in a build/dependency-resolution system that pins versions per service, or dependency hell scales with your service count.

Diagram: https://assets.bytebytego.com/diagrams/0069-amazon-build-system.jpeg

## 35. The 12-Factor App

**What it is.** Twelve best practices for building modern, scalable, manageable (especially cloud-native) applications.

**How it works.** **I. Codebase** — one codebase in version control. **II. Dependencies** — declare all dependencies explicitly, easy to install. **III. Config** — keep config (credentials, settings) separate from code. **IV. Backing Services** — treat databases/payment processors as attached, swappable resources. **V. Build, Release, Run** — strictly separate the three stages. **VI. Processes** — run as stateless processes (no reliance on specific machine/memory). **VII. Port Binding** — export services via a port, self-contained. **VIII. Concurrency** — scale out by adding process copies. **IX. Disposability** — fast startup, graceful shutdown. **X. Dev/Prod Parity** — keep dev and prod as similar as possible. **XI. Logs** — treat logs as event streams. **XII. Admin Processes** — run admin/management tasks as one-off processes.

**Architecture guidance.** These are the operational prerequisites for horizontal scaling and containerization: stateless processes (VI) + port binding (VII) + config-in-env (III) + disposability (IX) are what let a container orchestrator start/stop/replicate your app freely. Violating even one (e.g. local session state) breaks auto-scaling. Treat 12-factor as the checklist before you claim an app is "cloud-native" (#2).

Diagram: https://assets.bytebytego.com/diagrams/0028-12-factor-app.png

## 36. Leap seconds & time in distributed systems

**What it is.** Why Meta, Google, and Amazon moved away from leap seconds. A leap second is when the second after 23:59:59 is 23:59:60 (not 00:00:00), which can cause time-processing bugs if mishandled.

**How it works.** Whether you must handle leap seconds depends on the time representation. Common representations: UTC, GMT, TAI, Unix Timestamp, Epoch time, TrueTime, GPS time. Big tech "smears" or avoids leap seconds to sidestep the discontinuity rather than handle the rare 61-second minute.

**Architecture guidance.** Time is a first-class distributed-systems concern (ordering, TTLs, certificates, log correlation). Prefer monotonic clocks for measuring durations and a smeared/continuous time source (e.g. leap-smearing NTP) for wall-clock, so a leap second never produces a backward jump or a :60 timestamp your code can't parse. Google's TrueTime (bounded-uncertainty clock) is the exemplar for globally consistent ordering (used by Spanner).

Diagram: https://assets.bytebytego.com/diagrams/0363-do-you-know-why-meta-google-and-amazon-all-stop-using-leap-seconds.jpeg

## 37. 25 foundational distributed-systems papers

**What it is.** A curated reading list of 25 papers that shaped computer science and distributed systems — useful as a canon for deepening architecture intuition.

**How it works.** Highlights by theme:
- **Storage/DB**: Dynamo (Amazon's highly available KV store), Google File System, BigTable, Cassandra, Spanner (globally distributed DB), Amazon Aurora, FoundationDB, MyRocks (LSM-tree engine), a vector-databases survey.
- **Compute/coordination**: MapReduce, Borg (cluster management), Shard Manager, Raft (understandable consensus), Zanzibar (global ACL/authorization).
- **Streaming/messaging**: Kafka, Flink (unified stream + batch).
- **Observability**: Dapper (distributed tracing), Monarch (in-memory time-series DB).
- **Foundational theory**: Lamport's "Time, Clocks, and Ordering of Events" (event ordering — directly relevant to #36), Dijkstra's "Go To Considered Harmful".
- **Caching / RPC / other**: Scaling Memcached at Facebook, Thrift (code-gen/RPC), Bitcoin (P2P cash), WTF (Twitter's Who-to-Follow), and "Attention Is All You Need" (the Transformer).

**Architecture guidance.** When designing something novel, check whether a paper here already solved the hard part: Raft for consensus/leader election (#12, #14), Dynamo for AP/eventually-consistent KV (#20 BASE), Kafka for event sourcing/log (#17), Dapper for tracing (#23 observability), Lamport for causal ordering (#36). Read the paper before reinventing the mechanism.

Diagram: https://assets.bytebytego.com/diagrams/0419-25-papers-that-completely-transformed-the-computer-world.png

---

## Sources

All 49 source guides covered:

1. 2-decades-of-cloud-evolution.md
2. 25-papers-that-completely-transformed-the-computer-world.md
3. 8-must-know-scalability-strategies.md
4. a-cheat-sheet-for-designing-fault-tolerant-systems.md
5. a-cheat-sheet-for-system-designs.md
6. a-cheatsheet-on-infrastructure-as-code-landscape.md
7. a-crash-course-on-architectural-scalability.md
8. aws-services-cheat-sheet.md
9. aws-services-evolution.md
10. azure-services-cheat-sheet.md
11. big-data-pipeline-cheatsheet-for-aws-azure-and-google-cloud.md
12. cap-base-solid-kiss-what-do-these-acronyms-mean.md
13. cloud-comparison-cheat-sheet.md
14. cloud-cost-reduction-techniques.md
15. cloud-disaster-recovery-strategies.md
16. cloud-load-balancer-cheat-sheet.md
17. cloud-monitoring-cheat-sheet.md
18. do-you-know-why-meta-google-and-amazon-all-stop-using-leap-seconds.md
19. explaining-5-unique-id-generators-in-distributed-systems.md
20. hidden-costs-of-the-cloud.md
21. how-do-we-design-for-high-availability.md
22. how-do-we-detect-node-failures-in-distributed-systems.md
23. how-do-we-incorporate-event-sourcing-into-the-systems.md
24. how-do-we-manage-configurations-in-a-system.md
25. how-do-we-retry-on-failures.md
26. how-do-we-transform-a-system-to-be-cloud-native.md
27. how-does-amazon-build-system-work.md
28. how-does-aws-lambda-work-behind-the-scenes.md
29. how-to-handle-web-request-error.md
30. how-to-scale-a-website-to-support-millions-of-users.md
31. monorepo-vs.md
32. must-know-system-design-building-blocks.md
33. resiliency-patterns.md
34. system-design-blueprint-the-ultimate-guide.md
35. system-design-cheat-sheet.md
36. the-12-factor-app.md
37. top-5-trade-offs-in-system-designs.md
38. top-6-cases-to-apply-idempotency.md
39. top-6-cloud-messaging-patterns.md
40. top-7-most-used-distributed-system-patterns.md
41. top-9-architectural-patterns-for-data-and-communication-flow.md
42. typical-aws-network-architecture-in-one-diagram.md
43. unique-id-generator.md
44. vertical-partitioning-vs-horizontal-partitioning.md
45. what-are-the-most-important-aws-services-to-learn.md
46. what-is-cloud-native.md
47. what-makes-aws-lambda-so-fast.md
48. who-are-the-fantastic-four-of-system-design.md
49. why-do-we-need-to-use-a-distributed-lock.md

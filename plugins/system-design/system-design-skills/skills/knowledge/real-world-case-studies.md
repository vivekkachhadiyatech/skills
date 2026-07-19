# Real-World Case Studies: Proven Architecture Patterns

Deep-dive into how 20+ companies (Netflix, Uber, Twitter, Discord, Airbnb, TikTok, Figma, Reddit, Slack, and more) actually built and scaled their systems, distilled from ByteByteGo's system-design-101. Each entry gives the problem, the concrete architecture and tech stack, and the reusable pattern a developer can apply. Grounded strictly in the source guides and their architecture diagrams.

## Concept index

32 source guides covering 24 distinct case studies / systems:

1. Shopify — resilient payment systems (10 principles)
2. Figma — 100x Postgres scaling
3. Netflix — caching (EVCache), API architecture evolution, push messaging, Java stack, CI/CD, databases, overall architecture, tech stack
4. Airbnb — architectural evolution (monolith→SOA), microservice evolution stages
5. IFTTT/Zapier — "API of APIs" trigger-action integration
6. Uber — API layer evolution, tech stack, CI/CD tech stack
7. Meta — automated bug fixing (SapFix)
8. Discord — storing trillions of messages
9. Generic push notification system architecture
10. Twitter — "For You" recommendation pipeline, 1.0 tech stack, 2022 vs 2012 architecture
11. YouTube — massive video upload / hardware transcoding (VCU)
12. Levels.fyi — scaling on Google Sheets
13. TikTok — 200K-file frontend monorepo (Sparo)
14. Stack Overflow — monolith on 9 servers
15. Telegram — security / encryption model
16. McDonald's — event-driven architecture
17. Reddit — core architecture
18. Pinterest — one-line Git clone optimization
19. Top 9 engineering blogs (reference list)
20. Slack — journey of a message (real-time messaging)

(Note: several Netflix/Twitter/Uber/Airbnb guides overlap and are grouped by company below.)

---

## Shopify — Resilient Payment Systems

**What they built / problem.** Ten field-tested principles for keeping a high-volume payment system resilient under load and failure.

**Architecture / practices.**
- **Aggressive timeouts:** default 60s is too high; Shopify uses ~5s read timeout, 1s write timeout so failing services fail fast rather than pile up.
- **Circuit breakers:** built `Semian` (Ruby) to wrap `Net::HTTP`, MySQL, Redis, and gRPC calls with circuit breakers.
- **Capacity math:** throughput = concurrency / avg latency (50 queued requests × 100ms = 500 req/s) — plan queue depth against this.
- **Monitoring:** Google SRE's four golden signals — latency, traffic, errors, saturation.
- **Structured logging** in a centralized, searchable store.
- **Idempotency keys:** use ULID (sortable) instead of random UUIDv4 for idempotency keys.
- **Reconciliation:** store reconciliation "breaks" with financial partners in the DB.
- **Load testing:** regularly simulate flash-sale-scale traffic for benchmarks.
- **Incident management:** each incident channel has 3 roles — Incident Manager on Call (IMOC), Support Response Manager (SRM), service owners.
- **Retrospectives:** three questions per incident — what happened, what wrong assumptions did we hold, how do we prevent recurrence.

**Reusable lessons.** Fail fast (low timeouts + circuit breakers) beats long hangs. Sortable idempotency keys (ULID) give idempotency *and* ordering. Bake incident roles and blameless retros into process, not just code.

Diagram: https://assets.bytebytego.com/diagrams/0336-shopify.png

## Figma — 100x Postgres Scaling

**What they built / problem.** 3M monthly users (up 200% since 2018) drove ~100x Postgres growth on a single Amazon RDS instance. They scaled Postgres itself rather than switching databases.

**Architecture / data flow (progressive stages).**
1. **Vertical scaling + replication:** upgraded to the largest RDS instance (r5.12xlarge → r5.24xlarge), added read replicas for read traffic, and put **PgBouncer** in front as a connection pooler to cap connection growth.
2. **Vertical partitioning:** moved high-traffic tables ("Figma Files", "Organizations") into their own separate databases, each with its own PgBouncer instances.
3. **Horizontal partitioning (sharding):** tables crossed multiple TB / billions of rows; Postgres VACUUM and RDS max IOPS became bottlenecks. Split large tables across multiple physical databases, and built a new **DBProxy** service to handle query routing and execution.

**Reusable lessons.** Exhaust the cheap knobs first — bigger instance, read replicas, connection pooling — before sharding. When you must shard, introduce a proxy layer (DBProxy) so application code stays shard-unaware. VACUUM and IOPS ceilings, not just row counts, are what force horizontal partitioning.

Diagram: https://assets.bytebytego.com/diagrams/0048-100x-postgres-scaling-at-figma.png

## Netflix

Netflix is covered by 8 guides. Consolidated by theme; tech-stack details are cross-confirmed by the overall-architecture and tech-stack diagrams (pixel-read).

### Overall architecture & tech stack
**Stack (from diagram + text):**
- **Frontend:** native mobile in Swift (iOS) and Kotlin (Android); web in React; frontend↔server via **GraphQL**.
- **Backend:** Java-based microservices on Spring Boot, with **Zuul** (gateway/edge) and **Eureka** (service discovery).
- **Databases:** EVCache (key-value), Cassandra (wide-column), CockroachDB (multi-region SQL), MySQL (billing).
- **Messaging/streaming:** Apache Kafka; Flink.
- **Video:** S3 + **Open Connect** (Netflix's own CDN); Elastic Transcoder for transcoding.
- **Big data:** Amazon Redshift, Apache Iceberg, Druid (storage); Flink, Spark, Tableau (processing/viz).
- **CI/CD:** JIRA, Confluence, Jenkins, Gradle, Spinnaker, Chaos Monkey, Atlas, PagerDuty, Nebula.

### 4 ways Netflix uses caching (EVCache)
EVCache is a distributed key-value store (built on Memcached, ~10+ years in production) used to fight the ~90-second user attention span with low latency. Four distinct patterns:
1. **Look-aside cache:** app checks EVCache first; on miss, reads from backend service + Cassandra, then repopulates cache.
2. **Transient data store:** holds ephemeral state like playback session info across start/update/close by different services.
3. **Primary store:** nightly pre-compute jobs build a fresh personalized home page per profile and write it into EVCache; online services just read and render.
4. **High-volume / high-availability data:** UI strings and translations are asynchronously computed and published to EVCache for low-latency, highly-available reads.

### Databases (specialized per workload)
- Relational: **MySQL** (billing, subscriptions, tax, revenue); **CockroachDB** (multi-region active-active, global transactions).
- Columnar: Redshift + Druid; Spark pipelines; Tableau viz.
- Key-value: **EVCache** (on Memcached) — homepage, recommendations.
- Wide-column: **Cassandra** is the default — video/actor info, user data, device info, viewing history.
- Time-series: **Atlas** (Netflix-built, in-memory) for metrics.
- Unstructured: **S3** for images/video/logs/metrics, with **Apache Iceberg** for big-data tables.

### API architecture evolution (4 stages)
Monolith (single Java WAR) → Direct access (clients call microservices directly — doesn't scale to hundreds of services) → **Gateway aggregation layer** (one gateway fans out to e.g. movie/production/talent APIs to render a screen) → **Federated gateway** (single **GraphQL Federation** gateway fetches from all APIs; solves the aggregation-layer complexity as teams/domains grew).

### How Netflix uses Java
Every backend app is Java (started on Java 8). Evolution: microservices behind a Java **API gateway** → **BFF (Backend-for-Frontend)** pattern using Groovy + RxJava because TV/mobile/web clients differ subtly, with Zuul demoted to a proxy → moved toward **GraphQL Federation** because Groovy scripts and reactive programming were too much burden on UI devs.

### Push messaging at scale
Scale: 220M users, near-real-time, clients across iOS/Android/smart TVs/Roku/FireStick/web. Flow: events (clock/user/system) → event management engine → priority-based queues → "event priority-based processing cluster" generates notification payloads → **Cassandra** stores notification data → dispatch to outbound systems: **FCM** (Android), **APNs** (Apple), and Netflix's homegrown **Zuul Push** (web/TV/streaming devices via persistent connections).

### CI/CD pipeline
Plan: JIRA + Confluence. Code: Java. Build: **Gradle** (+ custom plugins). Package: **Amazon Machine Image (AMI)**. Test: chaos-tooling culture. Deploy: **Spinnaker** (Netflix-built) with canary rollouts. Monitor: **Atlas** (metrics) + **Kayenta** (automated canary analysis / anomaly detection). Incidents: PagerDuty, priority-dispatched.

**Reusable lessons.** Pick a database per workload rather than one-size-fits-all. Cache is not just look-aside — it can be a transient store, a pre-computed primary store, or a high-availability read path. Use the BFF pattern when clients diverge; graduate to GraphQL Federation when the aggregation layer itself becomes the bottleneck. Bake in canary deploys (Spinnaker) + automated canary analysis (Kayenta) + chaos testing.

Diagrams: https://assets.bytebytego.com/diagrams/0288-netflix-overal-arch.png · https://assets.bytebytego.com/diagrams/0286-netflix-tech-stack.png · https://assets.bytebytego.com/diagrams/0007-4-ways-netflix-uses-caching.png · https://assets.bytebytego.com/diagrams/0098-databases-used-in-netflix.jpg · https://assets.bytebytego.com/diagrams/0290-netflix-api.png · https://assets.bytebytego.com/diagrams/0102-how-netflix-really-uses-java.png · https://assets.bytebytego.com/diagrams/0291-netflix-pn.png · https://assets.bytebytego.com/diagrams/0287-netflix-ci-cd.png

## Airbnb — Monolith to Service-Oriented Architecture

**What they built / problem.** Airbnb serves 200+ countries, 4M hosts, 1.5B+ guests. Started as a Ruby-on-Rails monolith ("Monorail") handling both client and server; hypergrowth exposed scaling, ownership, and deploy-speed problems.

**Architecture — 3 evolution stages (Jessica Tai tech talk).**
1. **Monolith (2008–2017):** single Rails app. Problems: confusing/unowned code ownership, slow deploys.
2. **Microservices (2017–2020):** a layered SOA where clients hit a gateway that routes to services + databases. Service types:
   - **Data service** (bottom layer): entry point for all reads/writes on data entities.
   - **Derived data service:** reads from data services, applies basic logic.
   - **Middle-tier service:** heavier business logic that doesn't belong at the data layer.
   - **Presentation service:** aggregates from other services + frontend-specific logic.
   Each service had exactly one owning team. Problem: hundreds of services/dependencies became unmanageable for humans.
3. **Micro + macroservices (2020–present):** hybrid model focused on **unifying APIs** — grouping related micro-behaviors behind macroservices to tame dependency sprawl.

**Reusable lessons.** A strict service layering (data → derived → middle-tier → presentation) gives clear ownership boundaries. "One owning team per service" is a concrete anti-orphan rule. Pure microservices can over-fragment; a macroservice/API-unification layer is a valid course-correction, not a failure.

Diagrams: https://assets.bytebytego.com/diagrams/0427-zero-to-1-5-billion-guests-airbnb-s-architectural-evolution.png · https://assets.bytebytego.com/diagrams/0014-airbnb-arch.jpg

## IFTTT / Zapier — "API of APIs" (App Integrations)

**What they built / problem.** No-code tools (Zapier, IFTTT) let non-developers wire apps together via a visual trigger-action model — e.g. "automatically post new Tweets into a Discord channel."

**Architecture (from diagram — trigger-action programming).** A "Zap" is a pipeline: **Trigger → Filter(s) → Action(s)**. Each connected app (App A, App B) exposes Triggers (T1, T2…) and Actions (A1, A2…) that the platform invokes against the underlying service APIs via **OAuth**. Filters (F1, F2…) sit between trigger and action to conditionally gate the flow. The platform is effectively an orchestration layer over many third-party APIs.

**Reusable lessons.** The trigger→filter→action shape is a reusable integration primitive. Standardize on OAuth for third-party access. Model each integration as declarative triggers/actions the engine composes, rather than bespoke per-integration code.

Diagram: https://assets.bytebytego.com/diagrams/0426-api-of-apis-app-integrations.png

## Uber

Three guides: API-layer evolution, overall tech stack, CI/CD stack.

### API layer evolution (3 generations)
1. **Organic (≈2014):** two core services — **Dispatch** (matches rider↔driver) and **API** (long-term user/trip data).
2. **All-encompassing gateway (by 2019):** early, aggressive microservice adoption led to **2,200+ microservices** behind one monolithic gateway.
3. **Self-service, decentralized, layered (from ~2018 onward):** new business lines (Freight, ATG, Elevate, groceries) forced a decentralized, layered gateway where teams self-service their own routes.

### Overall tech stack (diagram-confirmed)
- **Web frontend:** **Fusion.js** (Uber's React framework), plus visualization.js for geospatial.
- **Mobile:** **RIB** cross-platform architecture (VIPER-style, not MVC) — Swift (iOS), Java (Android).
- **Service mesh:** **Uber Gateway** on NGINX; **gRPC** + **QUIC** transport; **Apache Thrift** for API definitions.
- **Service side:** **Flipr** config store (later UCDP), **H3** geospatial index library, Spring Boot (Java services), **uAct** (event-driven), **Cadence** (async workflow orchestration).
- **Databases:** OLTP on strongly-consistent **DocStore** (over MySQL + PostgreSQL) with **RocksDB** engine; **redis**, **elasticsearch**, MemSQL, Presto in the mix.
- **Big data:** Hadoop family; **Hudi** + **Parquet** file formats; **Alluxio** cache; **Pinot** + **AresDB** for time-series.
- **Data processing:** Hive, Spark, **Marmaray** (ingestion); Kafka + Flink for streaming.
- **DevOps:** Monorepo, **devpod** dev environment, Spinnaker (CD), uMetric/uMonitor, **M3** observability DB.

### CI/CD stack
Plan: JIRA. Services: Spring Boot + **Flipr** fast config releases. Code quality: **NullAway** (NPE prevention), **NEAL** (linter), **Piranha** (dead feature-flag cleanup). Repo: **Monorepo on Bazel**. Test: **SLATE** (short-lived test envs), **Shadower** (load test via production-traffic replay), **Ballast**. Experiments: deep-learning platform, **Pyro** (open-sourced). Build: **uBuild** (on Buildkite) → containers. Deploy: **Netflix Spinnaker**. Monitor: **uMetric** (on Cassandra). Special: **Peloton** (capacity/scheduling), **Crane** (multi-cloud cost optimization), uAct + OnCall dashboard.

**Reusable lessons.** H3 (hex geo-index) is the reusable win for any location-based matching. Cadence is a proven pattern for durable async workflows. Traffic-replay load testing (Shadower) tests against real request distributions. Automated feature-flag cleanup (Piranha) fights flag debt. Note the cross-company convergence: Uber deploys with Netflix's Spinnaker.

Diagrams: https://assets.bytebytego.com/diagrams/0397-uber-api-layer.png · https://assets.bytebytego.com/diagrams/0124-uber-tech-stack-overall.png · https://assets.bytebytego.com/diagrams/0398-uber-tech-stack-ci-cd.png

## Meta — Automated Bug Fixing (SapFix)

**What they built / problem.** SapFix: end-to-end automated bug repair at Facebook scale — auto-generate fixes for detected crashes and route them to human reviewers.

**Architecture / flow.**
1. Devs submit changes via **Phabricator** (Facebook's CI).
2. SapFix pulls relevant tests from **Sapienz** (automated test-design system) and runs them on the diff.
3. On a crash, SapFix generates candidate fixes — 4 types: **template, mutation, full revert, partial revert**.
4. Runs tests on patched builds to see which fix works.
5. Selects a candidate patch and sends it to a human reviewer via Phabricator.
6. Primary reviewer = the dev who authored the crashing change (best context); others subscribed.
7. Dev accepts or rejects/discards.

**Results.** Ran on 6 apps (Facebook, Messenger, Instagram, FBLite, Workplace, Workchat), each tens of millions of LOC. 165 patches for 57 crashes in a 90-day pilot; median fault-detection→fix-sent = 69 minutes.

**Reusable lessons.** Pair automated test generation (Sapienz) with automated repair (SapFix). Cheap fix strategies first (revert > mutation > template). Keep a human in the loop — auto-generate, never auto-merge — and route to the author who has the most context.

Diagram: https://assets.bytebytego.com/diagrams/0193-fixing-bugs-automatically-at-meta-scale.png

## Discord — Storing Trillions of Messages

**What they built / problem.** Message storage that grew from 100M to trillions of messages; needed predictable low latency at massive scale. Evolution: **MongoDB → Cassandra → ScyllaDB**.

**Architecture / timeline.**
- **2015:** single **MongoDB** replica. By Nov 2015 at ~100M messages, RAM couldn't hold data+index; latency became unpredictable → migrate.
- **Cassandra:** 2017 → 12 nodes, billions of messages. Early 2022 → **177 nodes, trillions of messages**. Then latency spiked and maintenance got too expensive. Root causes: Cassandra's **LSM tree** makes reads pricier than writes (hot partitions from many concurrent readers), SSTable compaction hurt performance, and **GC pauses** caused latency spikes.
- **ScyllaDB:** Cassandra-compatible, written in **C++** (no JVM GC). Discord redesigned to: a monolithic API, a **data service written in Rust**, and ScyllaDB storage. The Rust data service coalesces concurrent requests for the same data ("request coalescing") to kill hotspots.

**Results.** p99 read latency 15ms (vs 40–125ms on Cassandra); p99 write latency 5ms (vs 5–70ms).

**Reusable lessons.** GC pauses are a real latency source — a C++ store (ScyllaDB) removes that class of problem. LSM-tree databases favor writes; heavy concurrent reads create hotspots. A thin data service (Rust) in front of storage can coalesce duplicate concurrent reads. Cassandra-compatibility made the migration path lower-risk.

Diagram: https://assets.bytebytego.com/diagrams/0174-discord-store-messages.png

## Generic Push Notification System

**What they built / problem.** Reference architecture for a multi-channel notification system: in-app, email, SMS/OTP, social-media pushes.

**Architecture / data flow (diagram-confirmed).**
1. Business services (Order, Payment) send notifications to a **Notification Gateway** in two modes: single (1.1) or batch (1.2).
2. Gateway → **Distribution service**: messages validated, formatted, scheduled. Backed by a **template repository** (predefined formats) and a **channel-preference repository** (user's preferred channels).
3. Distribution → **Routers** (message queues).
4. **Channel services** talk to internal/external delivery channels: in-app, email, SMS, social media.
5–6. **Tracking & analytics service** captures delivery metrics; ops team views reports and iterates.

**Reusable lessons.** Separate gateway (ingest) from distribution (validate/format/schedule) from channel adapters (delivery). Template + channel-preference repos externalize per-user config. Support both single and batch ingestion. Instrument delivery end-to-end for a feedback loop.

Diagram: https://assets.bytebytego.com/diagrams/0042-design-a-notification-push-system.png

## Twitter

Three guides: "For You" recommendation pipeline, 1.0 tech stack, 2022-vs-2012 architecture.

### "For You" timeline recommendation (completes in ~1.5s)
Based on Twitter's open-sourced algorithm. 5 stages (diagram-confirmed):
1. **Candidate sourcing** — start from ~**500M Tweets**, split **50% in-network** (people you follow) / **50% out-of-network**. In-network sources: **Real Graph** (predicts engagement likelihood between users) + **EarlyBird** (Lucene-based recent-tweets index). Out-of-network: **GraphJet** (collaborative filtering on social-graph engagement), **SimClusters** (interest/community similarity — ~145k communities via sparse embeddings), **TwHIN** (embedding-based candidate generation).
2. **Global filtering** — down to ~**1,500 candidates** (filter own tweets, duplicates, previously-seen/served, competitors).
3. **Scoring & ranking** — Home Scorer (primary), In-Network Scorer, Verified Author Scorer (boosts "Twitter Blue"/verified), Diversity Scorer; a **~48M-parameter neural network ("Heavy Ranker")** over ~6,000 features outputs ~10 labels, prediction = sum(labelScore × labelWeight).
4. **Filtering** — visibility filtering, author diversity, content balance, feedback-fatigue, social proof, conversations, edited tweets.
5. **Mixing** — blend in Ads and "Who to Follow."

### Twitter 1.0 tech stack
Mobile: Swift, Kotlin, PWA. Web: JS, React, Redux. Services: **Mesos**, **Finagle**. Caching: **Pelikan Cache**, Redis. Databases: **Manhattan**, MySQL, PostgreSQL.

### Architecture 2022 vs 2012 (Elon-posted, diagram-confirmed)
Clients (Web/iPhone/Android) hit **Twitter Frontend (TFE)**. Two API paths: **GraphQL Federated Strato Column** (iPhone/web, newer) and **TLS-API** (Android, being deprecated). Core is the **Timeline Mixer** (injects ads, who-to-follow, onboarding; conversation module; cursoring/pagination; tweet dedup; served-data logging), calling out to Timeline Scorer / Home Ranker over **Thrift RPC**. Feature hydration reads from **Manhattan** and **Memcache**. Home Mixer + Timeline Service pull from candidate sources: **CrMixer, EarlyBird, Utag, Space, Communities**, backed by Manhattan, Gizmoduck, Social graph, Tweety Pie. Prediction/Home Scorer sit on top.

**Reusable lessons.** The candidate-sourcing → filtering → ranking → filtering → mixing funnel (500M → 1.5k → ranked) is the canonical recommender pipeline; enforce a hard latency budget (1.5s). Split in-network vs out-of-network sourcing. Embedding-based community clustering (SimClusters, TwHIN) surfaces out-of-network content. Thrift RPC + Manhattan/Memcache feature hydration is a concrete serving-layer pattern.

Diagrams: https://assets.bytebytego.com/diagrams/0121-twitter-serving-pipeline.jpeg · https://assets.bytebytego.com/diagrams/0122-twitter1-0-tech-stack.jpg · https://assets.bytebytego.com/diagrams/0392-twitter-architecture-2022-vs-2012.jpeg

## YouTube — Massive Video Uploads (Hardware Transcoding / VCU)

**What they built / problem.** 500+ hours of video uploaded per minute; must transcode raw video into many resolutions (720p mobile, 1080p laptop, 4k TV). Software encoding got too slow/costly (esp. during COVID surge).

**Architecture (diagram-confirmed).**
- **Traditional software encoding:** raw 4k video → software decoder → scale → parallel software encoders producing 4k/1080p/720p → cloud storage → CDN → devices.
- **VCU (Video transCoding Unit):** a custom ASIC — analogous to GPU/TPU but for video — for warehouse-scale transcoding. Each cluster has many VCU-accelerated **servers**; each server has multiple accelerator **trays**; each tray holds multiple **VCU cards**; each card has hardware encoders + decoders. The VCU cluster generates all resolutions and writes to cloud storage → CDN → viewers.

**Results.** 20–33x compute-efficiency improvement over the previous optimized software system.

**Reusable lessons.** When a workload is CPU-bound and huge in volume, custom silicon (ASIC) can deliver order-of-magnitude efficiency gains — the same reasoning as GPUs for graphics / TPUs for ML. Fan-out one raw input into many output resolutions at the transcode stage, store once, serve via CDN.

Diagram: https://assets.bytebytego.com/diagrams/0425-yt-massive-upload.png

## Levels.fyi — Scaling on Google Sheets

**What they built / problem.** Reached **millions of monthly active users** using **Google Forms + Google Sheets as the backend/database**, plus serverless compute — before migrating to a "proper" backend.

**Architecture.** Google Forms for data intake, Google Sheets as the datastore, serverless functions for compute. Philosophy: "start simple and iterate… move fast and focus on what's important."

**Reusable lessons.** YAGNI at company scale — a spreadsheet backend can carry a real product to millions of users. Don't build fancy infra before the product demands it; migrate to a real backend only when the simple approach measurably breaks.

Diagram: https://assets.bytebytego.com/diagrams/0255-levels-fyi.jpg

## TikTok — 200K-File Frontend Monorepo (Sparo)

**What they built / problem.** A frontend TypeScript monorepo with 200K files. Monorepo benefits (code sharing, unified dependency management, single codebase view) came at the cost of slow Git operations as it grew.

**Architecture / solution.** Built **Sparo**, a tool that optimizes Git operations for large frontend monorepos (sparse-checkout-based approach).

**Results.** Git clone 40 min → 2 min; checkout 1.5 min → 30s; status 7s → 1s; commit 15s → 11s.

**Reusable lessons.** Monorepos scale organizationally but Git operations degrade with size — sparse checkout / partial-clone tooling is the fix. Measure the specific Git operations (clone/checkout/status) and target the slow ones.

Diagram: https://assets.bytebytego.com/diagrams/0226-how-tiktok-manages-a-200k-file-frontend-monorepo.png

## Stack Overflow — Monolith on 9 Servers

**What they built / problem.** Deliberately contrarian: interview-expected answer is microservices + CQRS + event sourcing + sharding; reality is a **monolith on ~9 on-premise web servers** (no cloud).

**Architecture (diagram-confirmed).**
- **"What people think it should look like":** client → Proxy → separate Comment/User/Page microservices, each with its own DB + CDC → replicas + Elastic Search + a Search Service. Buzzwords: CQRS, event sourcing, eventual consistency, sharding, heavy cache.
- **"What it actually is":** client → a single **Service** (monolith) → **Elastic Search**, **redis**, **DB**. Runs on 9 on-prem servers.

**Reusable lessons.** Microservices are not a prerequisite for scale — a well-built monolith with caching (redis), search (Elastic Search), and a small server fleet serves enormous traffic. Match architecture to actual load, not to interview fashion or resume-driven design.

Diagram: https://assets.bytebytego.com/diagrams/0343-stack-overflow-architecture.png

## Telegram — Security / Encryption Model

**What they built / problem.** Clarifies what "secure" means for Telegram. "Secure" = E2EE (encrypted at sender, decryptable only at receiver).

**Architecture / model.**
- **Regular private & group chats are NOT E2EE.** Messages are encrypted and stored on Telegram servers, but Telegram holds keys. To harden this: the encrypted message is **split into pieces stored in different countries**, and the **decryption keys are also split across different countries** — an attacker must compromise all locations.
- **"Secret chats" ARE E2EE**, with limitations: no group chats and no normal 1:1 chat mode, and **mobile-only**.

**Reusable lessons.** "Encrypted" ≠ "end-to-end encrypted" — be precise about who holds keys. Splitting ciphertext and keys across jurisdictions raises the bar against compromise/legal seizure (defense in depth), but it is not the same guarantee as true E2EE.

Diagram: https://assets.bytebytego.com/diagrams/0354-is-telegram-secure.jpg

## McDonald's — Event-Driven Architecture

**What they built / problem.** A standardized, globally-available event-driven platform on AWS.

**Architecture.** Standardization components:
- **Event Registry:** defines a standardized event schema.
- **Custom SDKs:** process events and handle errors consistently.
- **Event Gateway:** performs identity authentication + authorization.
- **Utilities/tools:** fix events, keep clusters healthy, admin tasks.

Scaling: **regional architecture** on AWS for global availability. Within a region, producers **shard events by domain**; each domain is processed by an **MSK (managed Kafka) cluster** that **auto-scales on MSK metrics (e.g. CPU)**. Auto-scale workflow uses **AWS Step Functions** + partition re-assignment tasks.

**Reusable lessons.** An event registry + shared SDKs enforce schema and error-handling consistency across many producers/consumers. Shard the event bus by business domain. Auto-scale the streaming layer on broker metrics, not just request counts. An auth gateway in front of the event bus centralizes access control.

Diagram: https://assets.bytebytego.com/diagrams/0266-mcdonald-s-event-driven-architecture.png

## Reddit — Core Architecture

**What they built / problem.** Architecture serving 1B+ monthly users. Evolving over time.

**Architecture (diagram-confirmed).**
- **CDN:** **Fastly** fronts the application.
- **Frontend/web:** started with jQuery (2009) → TypeScript → modern Node.js frameworks; native Android/iOS apps.
- **Load balancer:** **Envoy** routes incoming requests to services.
- **Backend:** started as a **Python monolith**, migrating to **Go microservices**.
- **API layer:** heavy **GraphQL**; moved to **GraphQL Federation** (2021) combining smaller **Domain Graph Services (DGS)**; 2022 added Go subgraphs, splitting the GraphQL monolith.
- **Data:** **PostgreSQL** for the core data model; **memcached** in front of Postgres; **Cassandra** for newer features (resiliency/availability). **Debezium** runs Change Data Capture for replication + cache consistency.
- **Async:** expensive ops (voting, link submission) deferred to a **RabbitMQ** job queue → job workers. Content-safety/moderation streams via **Kafka** for real-time rule evaluation.
- **Infra:** **AWS + Kubernetes**; deploy/infra via **Spinnaker, Drone CI, Terraform**; **AWS S3** for storage.

**Reusable lessons.** GraphQL Federation with per-domain DGS lets teams split a GraphQL monolith incrementally (and mix languages — Go subgraphs). CDC (Debezium) keeps caches consistent with the source of truth. Defer expensive user actions to async queues (RabbitMQ) so the request path stays fast. Cache in front of Postgres (memcached) plus Cassandra for high-availability features.

Diagram: https://assets.bytebytego.com/diagrams/0356-the-core-reddit-architecture.png

## Pinterest — One-Line Git Clone Optimization

**What they built / problem.** "Pinboard" is Pinterest's oldest/largest monorepo (350K commits, 20 GB fully cloned, 60K git pulls/business day). Jenkins build pipeline's clone step was slow.

**Architecture / fix.** The Groovy Jenkins "Checkout" stage already used shallow clone, no tags, last 50 commits — but omitted the Git **refspec** option, so Git fetched *all* refspecs (2,500+ branches) every build. The fix: add the `refspec` option scoped to just the branch they cared about (`master`).

**Results.** Clone times 40 min → 30s (≈99% reduction).

**Reusable lessons.** In CI, explicitly set the Git `refspec` to fetch only the branch you build — shallow clone alone doesn't stop refspec fan-out. Tiny config changes can dominate CI wall-clock time; profile the checkout step.

Diagram: https://assets.bytebytego.com/diagrams/0302-pinterest-one-line-change.png

## Top 9 Engineering Blogs (reference)

Not an architecture — a curated reading list of engineering blogs: **Netflix TechBlog, Uber Blog, Cloudflare Blog, Engineering at Meta, LinkedIn Engineering, Discord Blog, AWS Architecture, Slack Engineering, Stripe Blog.**

**Reusable lesson.** These are the primary sources behind most case studies here; go to them for depth beyond the summaries.

Diagram: https://assets.bytebytego.com/diagrams/0190-9-of-my-favorite-engg-blogs.png

## Slack — Journey of a Message (Real-Time Messaging)

**What they built / problem.** Real-time message delivery across geographic regions via WebSockets.

**Architecture — five server types (diagram-confirmed flow).**
- **WebApp:** defines the API a Slack client calls.
- **Admin Server (AS):** finds the correct Channel Server from the channel ID.
- **Channel Server (CS):** maintains a channel's message history; millions of channels are mapped across many CSs via **consistent hashing**.
- **Gateway Server (GS):** deployed per geographic region; maintains WebSocket channel subscriptions.
- **Envoy:** service proxy (cloud-native) at the edge.

**Data flow.** (1) Client sends message → (2) WebApp (writes to DB) → (3) forwards to (4) Admin Server which routes to the correct (5) Channel Server → CS pushes to subscribers → (6) Gateway Server + Envoy in each Edge Region → (7) **WebSocket push** to receivers. WebSocket is bi-directional so clients get real-time updates. Main Region hosts WebApp/AS/CS; Edge Regions host GS/Envoy near users.

**Reusable lessons.** Consistent hashing distributes millions of channels across channel servers with minimal reshuffling. Split into a central control/history region and edge regions (GS + Envoy) close to users to minimize WebSocket latency. Persistent bi-directional WebSockets are the delivery mechanism for real-time chat.

Diagram: https://assets.bytebytego.com/diagrams/0338-slack-message-journey.jpg

---

## Sources

All 32 source guides (count = 32, matches list):

1. 10-principles-for-building-resilient-payment-systems-by-shopify.md
2. 100x-postgres-scaling-at-figma.md
3. 4-ways-netflix-uses-caching-to-hold-user-attention.md
4. airbnb-artchitectural-evolution.md
5. api-of-apis-app-integrations.md
6. evolution-of-airbnb's-microservice.md
7. evolution-of-the-netflix-api-architecture.md
8. evolution-of-uber's-api-layer.md
9. fixing-bugs-automatically-at-meta-scale.md
10. how-discord-stores-trillions-of-messages.md
11. how-does-a-typical-push-notification-system-work.md
12. how-does-netflix-scale-push-messaging-for-millions-of-devices.md
13. how-does-twitter-recommend-tweets.md
14. how-does-youtube-handle-massive-video-content-upload.md
15. how-levelsfyi-scaled-to-millions-of-users-with-google-sheets.md
16. how-netflix-really-uses-java.md
17. how-tiktok-manages-a-200k-file-frontend-monorepo.md
18. how-will-you-design-the-stack-overflow-website.md
19. is-telegram-secure.md
20. mcdonald's-event-driven-architecture.md
21. netflix-tech-stack-cicd-pipeline.md
22. netflix-tech-stack-databases.md
23. netflixs-overall-architecture.md
24. netflixs-tech-stack.md
25. reddit's-core-architecture.md
26. the-one-line-change-that-reduced-clone-times-by-a-whopping-99-says-pinterest.md
27. top-9-engineering-blog-favorites.md
28. twitter-10-tech-stack.md
29. twitter-architecture-2022-vs-2012.md
30. uber-tech-stack-cicd.md
31. uber-tech-stack.md
32. what-is-the-journey-of-a-slack-message.md

---

## Disney Hotstar — Capturing 5 Billion Emojis During a Tournament  _(recovered from pre-migration README, Dec 2023 — dropped, no current guide)_

**What they built** — A real-time emoji reaction pipeline handling extreme write volume (billions of emojis) during live sports, delivered back to all viewers in near real-time.

**Architecture / data flow** —
1. Clients send emojis via standard **HTTP requests** to a **Golang service** (chosen for lightweight-thread concurrency; acts as a typical web server).
2. Very high write volume → **Kafka** as a buffer.
3. **Spark** streaming aggregates emoji data every ~2s (configurable — shorter interval = faster delivery but more compute; a deliberate trade-off).
4. Aggregated data written to a **second Kafka**.
5. **PubSub consumers** pull aggregated data from Kafka.
6. Emojis delivered to other clients in real-time via the **PubSub infra**. Hotstar evaluated Socket.io, NATS, MQTT, gRPC → chose **MQTT**.

**Reusable lessons** — Buffer write spikes with a queue; aggregate high-frequency events on an interval to trade latency for cost; pick a lightweight pub/sub protocol (MQTT) for fan-out at scale. LinkedIn uses a similar design to stream ~1M likes/sec.

Diagram (historical): `images/hotstar_emojis.jpeg`

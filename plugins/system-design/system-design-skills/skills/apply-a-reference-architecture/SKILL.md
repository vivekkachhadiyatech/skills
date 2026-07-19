---
name: apply-a-reference-architecture
description: 'Use when a user is designing a system and wants to reuse a proven real-world architecture / pattern — matching their problem to how Netflix, Uber, Twitter, Discord, Gmail, Google Maps and others solved it. Triggers on: "how did X build Y, can we reuse it", "what pattern fits a high-fan-out feed / trillions of messages / geo-proximity / collaborative editing", or wanting a battle-tested blueprint to adapt. Fires even when they name only the problem, not a company. Do NOT use for explaining a single company stack as trivia (use real-world-case-studies or how-it-works), or a from-scratch design with no analog (use system-design-blueprint).'
---

# Apply a Reference Architecture

## When to use / when not to

Use when you are about to design a system (or a subsystem) and a company at scale has already solved a close-enough version. The win is copying a *validated* shape instead of deriving one. Match your problem to a case study, lift the transferable pattern, and skip the company-specific parts.

Do NOT use for: pure concept lookup ("how does geohash work") — read `../knowledge/how-it-works.md` directly. Copying a tech stack because it's famous (Stack Overflow runs a monolith on 9 servers; Levels.fyi ran on Google Sheets to millions of users — fashion is not a requirement). Novel problems with no analog in the catalog below — design from first principles instead of forcing a bad fit.

## Inputs to gather first

1. **What is the dominant axis?** Read-heavy, write-heavy, latency-bound, throughput-bound, storage-volume-bound, or fan-out-bound. This is the primary matching key.
2. **Scale, honestly.** Requests/sec, data volume, concurrent connections. Most catalog entries are trillion-scale solutions; if you're 3 orders of magnitude smaller, the *pattern* transfers but the *tech* is overkill (see "what does NOT transfer").
3. **Latency budget.** Hard real-time (WebSocket push), interactive (~1.5s recommender budget), or batch.
4. **Consistency needs.** Strong (payments, matching engine), eventual (feeds, caches), or E2EE (messaging keys).
5. **What you will NOT build.** Custom silicon, a 48M-param ranker, a private CDN — bound the ambition before matching.

## Decision procedure

1. **Characterize** the problem by the dominant axis + scale + latency (inputs above). One sentence: "read-heavy geo lookup, interactive latency, eventual consistency."
2. **Find the closest case study** in the catalog by that axis, not by industry. A chat app and a live-emoji feed are both fan-out problems; match on the shape, not the domain.
3. **Extract the transferable pattern** — the reusable technique column, grounded in the cited doc. Read the full entry in `../knowledge/*.md` before committing.
4. **Note what does NOT transfer.** These are company-specific: custom hardware (YouTube VCU), private CDN (Netflix Open Connect), a 48M-param neural ranker (Twitter Heavy Ranker), homegrown push infra (Zuul Push), 177-node clusters (Discord). Take the *structure*, not the scale-specific machinery.
5. **Climb down to the simplest version that works.** The pattern is the ceiling, not the requirement. Redis pub/sub before Kafka+Spark+MQTT; read replicas before sharding; a monolith before microservices. Start at the lowest rung the case study's own evolution passed through.

## Pattern catalog (problem → who solved it → reusable technique)

Every row cites a case study in `../knowledge/real-world-case-studies.md` (RWCS) or `../knowledge/how-it-works.md` (HIW).

| Design problem | Who solved it | Reusable technique | Source |
|---|---|---|---|
| High-volume timeline / feed fan-out & ranking | Twitter "For You" | Candidate-source (in-network vs out-of-network) → global filter → score/rank → filter → mix funnel (500M→1.5k), under a hard ~1.5s budget | RWCS Twitter |
| Trillions of messages, predictable low-latency storage | Discord | Thin data service (Rust) coalescing duplicate reads in front of storage; choose a no-GC store (ScyllaDB, C++) to kill latency spikes; Cassandra-compatible migration path | RWCS Discord |
| Massive video upload → many resolutions | YouTube | Fan-out one raw input into all resolutions at transcode, store once, serve via CDN. (VCU custom ASIC does NOT transfer — that's the scale-specific part) | RWCS YouTube |
| Live video to millions, seconds of latency | Live streaming | Segment + encode at multiple bitrates (adaptive bitrate); RTMP/SRT ingest, HLS/DASH delivery; CDN edge fan-out | HIW #13 |
| Real-time reactions/likes at extreme write volume | Disney Hotstar | Queue-buffer write spikes (Kafka) → interval-aggregate (Spark, ~2s) → lightweight pub/sub fan-out (MQTT). Interval = latency-vs-cost knob | RWCS Hotstar |
| Real-time 1-to-many chat / small realtime app | Redis pub/sub chat | Separate publish vs subscribe Redis connections; SortedSet-by-timestamp for ordered history; topic-per-event-type. Laziest realtime option | HIW #1 |
| Real-time messaging, multi-region, presence | Slack / chat app | Consistent hashing spreads channels across servers; central control region + edge regions (Gateway+Envoy) near users; WebSocket push; sequencing service for global order; presence gates online-WebSocket vs offline-push | RWCS Slack, HIW #9 |
| Caching tiers / holding low latency | Netflix (EVCache) | Cache is four patterns, not one: look-aside, transient store, pre-computed primary store, high-availability read path. Pick per workload | RWCS Netflix |
| Message-delivery journey (real-time) | Slack | Five roles: WebApp (API) → Admin (route by channel id) → Channel Server (history, consistent-hashed) → Gateway+Envoy (edge WebSocket) | RWCS Slack |
| Monolith-vs-serverless / microservice cost | Stack Overflow, Airbnb, Levels.fyi | A well-built monolith + cache + search serves enormous load (SO: 9 servers). Layer services data→derived→middle→presentation with one owning team each (Airbnb). Spreadsheet backend to millions before "real" infra (Levels.fyi) | RWCS Stack Overflow / Airbnb / Levels.fyi |
| Geo / proximity "nearby X" search | Google Maps / Proximity service / Quadtree | Encode 2D→1D so proximity = shared prefix = indexable LIKE (geohash); split read (LBS/replicas) from write (Business/primary); density-adaptive quadtree (in-memory, rebuilt at boot) when density is uneven | HIW #3, #15, #16 |
| Collaborative editing, concurrent conflicts | Google Docs | Model edits as operations (not full saves) → transform/merge + replay log; message queue decouples ingest from transform; OT vs CRDT is the core choice | HIW #12 |
| Multi-channel notifications | Push-notification system + Netflix push + FCM | Gateway (ingest, single+batch) → distribution (validate/format/schedule, template + channel-preference repos) → channel adapters; per-device token as routing key; store-and-forward queue for offline; priority queues (Netflix) | RWCS push-notification / Netflix, HIW #5 |
| Search: crawl, index, rank | Search engine design | Frontier+scheduler decouples discovery from fetch; multi-stage index cleaning (dedup/spam/lang) before ranking; retrieval (recall) then ranking (precision) blending content + click-log signals | HIW #8 |
| Cross-provider email / store-and-forward | Gmail / email delivery | SMTP push (relay) vs IMAP/POP pull (retrieve); DNS MX for address resolution; MUA/MTA/MDA agent split | HIW #2, #11 |
| Object / blob upload at scale | Amazon S3 | Split immutable data plane (replicated primary→secondary) from mutable metadata plane (queryable DB); content-address by UUID; IAM check on every mutating call | HIW #17 |
| Scale a single relational DB | Figma (100x Postgres) | Exhaust cheap knobs first — bigger instance, read replicas, PgBouncer pooling → vertical partition hot tables → horizontal shard behind a DBProxy so app stays shard-unaware. VACUUM/IOPS ceilings force sharding, not row count alone | RWCS Figma |
| API layer growth / gateway | Netflix / Uber / Reddit | Monolith → direct → gateway aggregation → GraphQL Federation with per-domain subgraphs (mix languages incrementally). BFF when clients diverge | RWCS Netflix / Uber / Reddit |
| Location-based matching (rider↔driver) | Uber | H3 hex geo-index for matching; Cadence for durable async workflows; traffic-replay load testing | RWCS Uber |
| Low-latency order matching (strict path) | Stock exchange | Sequencer before matching engine → deterministic replay; split critical path from market-data/reporting; gateway owns auth/rate-limit/validation; risk+wallet checks pre-match | HIW #4 |
| Event-driven platform at scale | McDonald's | Event registry (schema) + shared SDKs (consistent error handling) + auth gateway; shard the bus by business domain; auto-scale streaming on broker metrics | RWCS McDonald's |
| Async offload of expensive user actions | Reddit | Defer expensive ops (voting, submission) to a queue (RabbitMQ) → workers; CDC (Debezium) keeps caches consistent with source of truth | RWCS Reddit |
| Resilient payments / failure isolation | Shopify | Aggressive timeouts (~5s read/1s write) + circuit breakers (Semian); ULID idempotency keys (sortable = idempotent + ordered); four golden signals; reconciliation breaks in DB | RWCS Shopify |
| Trigger-action integration ("API of APIs") | IFTTT / Zapier | Trigger → filter → action as a declarative composable primitive; OAuth for third-party access; engine composes, no bespoke per-integration code | RWCS IFTTT/Zapier |
| A/B experiments | Experiment platform | Config-driven (define in UI → store as config → deploy server+client); variant assignment + parameterization first-class; instrument before you can analyze | HIW #14 |
| Automated bug fixing | Meta SapFix | Pair auto test-gen (Sapienz) with auto repair; cheap fixes first (revert > mutation > template); human-in-loop, route to the change author | RWCS Meta |

## Checklist

- [ ] Characterized the problem by dominant axis + scale + latency (one sentence).
- [ ] Matched on problem *shape*, not industry.
- [ ] Read the full cited entry in `../knowledge/*.md`, not just the table row.
- [ ] Listed what does NOT transfer (the company-specific machinery).
- [ ] Picked the lowest rung of the case study's own evolution that meets your scale.
- [ ] Named the consistency + latency guarantees you're actually keeping.

## Common pitfalls

- **Cargo-culting the tech, not the pattern.** You want the funnel, not the 48M-param ranker; the caching *pattern*, not EVCache-the-product.
- **Skipping the evolution.** Figma, Discord, Airbnb, Uber all evolved through simpler stages — start where they started (replicas before shards, monolith before microservices), not where they ended.
- **Matching on industry.** "We're a video company so copy YouTube." A live feed of emojis (Hotstar) is closer to your problem than YouTube's batch transcode.
- **Ignoring the guarantee.** Telegram: "encrypted" ≠ "E2EE". Be precise about who holds keys / what's strongly consistent before copying a design.
- **Over-building for scale you don't have.** Stack Overflow (9 servers) and Levels.fyi (spreadsheets) are catalog entries precisely because restraint is the pattern.

## Deeper reference

- `../knowledge/real-world-case-studies.md` — 24 company case studies (Shopify, Figma, Netflix, Airbnb, Uber, Discord, Twitter, YouTube, Slack, Reddit, McDonald's, Hotstar, and more): problem, concrete stack, reusable lessons.
- `../knowledge/how-it-works.md` — 17 system-design walkthroughs (chat, Gmail, Maps, stock exchange, search, Google Docs, live streaming, proximity/geohash, quadtree, S3, notifications, i18n, A/B): components, data flow, reusable patterns.

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output

Produce a short design brief:

1. **Problem characterization** — one sentence (axis + scale + latency + consistency).
2. **Reference match** — the case study + why it's the closest shape.
3. **Transferable pattern** — the technique you're lifting, cited to the doc.
4. **Does NOT transfer** — the company-specific parts you're dropping.
5. **Your starting rung** — the simplest version that meets your actual scale, with the upgrade path noted for when it breaks.

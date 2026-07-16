---
name: system-design-blueprint
description: 'Use when a user is starting a full system design from scratch or prepping a system-design interview and needs an end-to-end plan — not just a concept explained. Triggers on: "design a URL shortener / rate limiter / news feed", "help me design X for an interview", "where do I even start with this system", walking requirements → APIs → data model → scaling → reliability → tradeoffs. Orchestrates the other design skills. Fires for any greenfield "design a whole system" request. Do NOT use for one narrow sub-decision (use the specific design skill) or explaining a concept in the abstract.'
---

# System Design Blueprint

## When to use / when not to

**Use when** you're designing a system end-to-end: a greenfield service, a
whiteboard interview, or a design doc that has to cover requirements → APIs →
data → scale → reliability. This is the ordered procedure that keeps you from
jumping to architecture before you know what you're building.

**Don't use when** you already know the shape and just need one concept
(sharding, backoff, CAP) — go straight to `../knowledge/cloud-distributed-systems.md`.
For a single decision (which datastore, how to scale a hot path, how to make
one component resilient), jump to the sibling task skill instead of running the
whole blueprint.

## The blueprint (step-by-step)

Run these **in order**. This is the 7-step interview framework (technical-interviews
concept 4) fused with the cloud doc's blueprint request-flow (concept 22). Fred
Brooks' thesis governs step 1: *"the hardest single part is deciding precisely
what to build."* Under-clarifying is the most common failure mode — spend real
time on steps 1–2.

1. **Clarify requirements + scope.** Split explicitly (interview framework step 1):
   - *Functional* — core features, user profiles/channels, data types, integrations.
   - *Non-functional* — data volume, scale, consistency needs, latency budget, availability target. State availability in nines ("4-nines" = 99.99% ≈ 52.5 min/yr) and latency as a p99 budget (Fantastic Four, concept 5). You can't max Scalability/Availability/Reliability/Performance all at once — name the two the business pays for.

2. **Estimate capacity** (framework step 2). Users, traffic (QPS/TPS), storage/memory,
   compute + networking. These numbers drive every later choice — a read replica vs a
   shard, a cache vs a bigger box.

3. **Define the APIs** (framework step 5). Pin the contract before internals: endpoints
   or event models between components. Pick the protocol deliberately —
   **REST / GraphQL / gRPC / event-driven** — and know the CRUD verbs. See
   **design-an-api** for the full contract-first procedure. (REST vs GraphQL is one of
   the explicit tradeoffs below.)

4. **High-level architecture** (framework step 3; blueprint concept 22). Draw the
   request path, data-flow-centric, keep it simple first:
   **client → DNS/CDN edge → API gateway → load balancer → services → cache → DB → queue → fan-out workers.**
   The gateway does input validation, auth, rate/throttle, flow control; the LB spreads
   across stateless service instances; the queue decouples heavy async work (recommendation,
   search, analytics, notification, payment). Add cache/queue/CDN only as you refine.

5. **Data model + storage choice** (framework step 4). Model the entities, then choose
   the store from the access patterns in steps 1–2: **relational (SQL)** vs the
   **non-relational family (key-value / document / graph)**. Design the schema and decide
   normalize vs denormalize. See **choose-a-datastore** to run the full decision.

6. **Scale the design** (framework step 6). Attack bottlenecks in order —
   **stateless → load balance → cache → read replicas → shard** (sharding is last resort;
   concepts 3–4). Add CDN for latency, async workers for write bursts, indexing before
   denormalizing. See **scale-a-system** for the full scaling playbook.

7. **Address reliability** (framework step 7). Find every single point of failure and
   design it out: redundancy (hot-hot / hot-warm / single-leader / leaderless), failover,
   graceful degradation, and resiliency patterns (timeout + retry-with-backoff + circuit
   breaker + bulkhead; concepts 7–10). See **make-it-resilient**. Set RTO/RPO if DR matters.
   Fold in **secure-the-system** for authn/authz, secrets, and per-hop security.

8. **State the tradeoffs** (below). Close by naming what you traded and why — this is what
   separates a design from a diagram.

## Building blocks to consider

The must-know building blocks (concept 23), grouped as the source does. Pull from
these when filling in steps 4–7:

- **Distributed computing** — message queues, distributed caching, distributed task scheduler.
- **Scalability & performance** — scaling services (auto-scale), CDNs, consistent hashing (add/remove nodes without mass remap).
- **Service management** — service discovery (no hard-coded locations).
- **Networking & communication** — DNS, load balancer, API gateway.
- **Data storage** — databases, object storage (images/video/docs), sharding, replication.
- **Observability & resiliency** — metrics, logging, tracing. Treat as first-class, not an afterthought.

Common problem → remedy lookup (software-architecture concept 15): read-heavy → cache;
high-write → async workers + LSM-tree store; SPOF → redundancy + failover; high latency →
CDN; large files → object/block storage; slow queries → indexes + sharding.

## Tradeoffs to state explicitly

Name the ones your design actually hits. **Top 5** (cloud concept 21): Cost vs
Performance · Reliability vs Scalability · Performance vs Consistency · Security vs
Flexibility · Development Speed vs Quality. **The 10** (software-architecture concept 14):

1. Vertical vs Horizontal scaling
2. SQL vs NoSQL
3. Batch vs Stream processing
4. Normalization vs Denormalization
5. Consistency vs Availability (CAP — during a partition, pick one)
6. Strong vs Eventual consistency
7. REST vs GraphQL
8. Stateful vs Stateless
9. Read-through vs Write-through cache
10. Sync vs Async processing

There's no free lunch: read-heavy + latency-tolerant → denormalize, cache, eventual
consistency; correctness-critical (payments, inventory) → strong consistency, accept the
availability hit.

## Checklist

Coverage list so you don't drop a non-functional concern (cheat sheet, concept 22):
requirements · capacity · APIs · high-level design · data design · scalability ·
reliability · availability · performance · security · observability · cost estimation ·
migration plan · documentation. Every SPOF replicated? Every retry idempotent? Every
async consumer idempotent (concept 11)?

## Common pitfalls

- **Jumping to architecture before requirements.** Steps 1–2 first, always.
- **Maxing all four properties.** Pick the two that matter; spend the rest.
- **Sharding too early.** Exhaust cache + read replicas first (concept 4).
- **Retry without a circuit breaker.** Amplifies outages — layer them (concept 8).
- **Microservices by default.** Latency-sub-ms / in-memory-state / huge inter-stage data → monolith or co-located processes (software-architecture concept 6, Prime Video).
- **Shared database across services.** Silently recouples "independent" services.
- **Non-idempotent operations behind a retrying gateway.** Use idempotency keys (concept 11).

## Deeper reference

Progressive disclosure — go deep only when a step needs it:

- **../knowledge/cloud-distributed-systems.md** — blueprint (22), building blocks (23),
  scaling (3–4), HA/redundancy (6), resiliency (7–10), idempotency (11), sharding (19),
  CAP/BASE (20), tradeoffs (21), IDs (18), DR/RTO-RPO (31).
- **../knowledge/technical-interviews.md** — the 7-step framework (4), URL/request
  lifecycle (2–3), study map (5).
- **../knowledge/software-architecture.md** — architecture styles (1–2), microservices
  anatomy + limits (3–6), orchestration vs choreography (7), DDD (9), 10 tradeoffs (14),
  problem→solution table (15).

Sibling task skills, invoked at the step where they apply:
**design-an-api** (step 3) · **choose-a-datastore** (step 5) · **scale-a-system** (step 6) ·
**make-it-resilient** (step 7) · **secure-the-system** (step 7).

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output

A design that walks steps 1–8 in order, producing: stated functional + non-functional
requirements with concrete numbers; capacity estimates; an API contract; a labelled
request-flow diagram; a data model + storage choice; a scaling plan; a reliability plan
with SPOFs mitigated; and an explicit list of the tradeoffs made. In an interview, narrate
each step out loud and time-box 1–2.

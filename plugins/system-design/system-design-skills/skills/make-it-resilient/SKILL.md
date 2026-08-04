---
name: make-it-resilient
description: 'Use when a user is making a system resilient / fault-tolerant / highly available and needs a design — not just a concept explained. Triggers on: "this must survive downstream outages", "add retries / circuit breakers / failover", ensuring idempotency, timeouts, distributed locks, disaster recovery / RTO-RPO, node-failure detection, or hitting an availability (nines) target. Fires even for one concern (e.g. "how do I retry safely?", "do we need a circuit breaker here?"). Do NOT use for explaining a resiliency concept in the abstract (use cloud-distributed-systems) or debugging one specific crash.'
---
# Make It Resilient

## When to use / when not to
- **Use** when adding fault tolerance to a real system: a call that can fail, a service that can go down, data you can't lose, a job that must run exactly once.
- **Not for** pure concept lookup (what is CAP? what's a Snowflake ID?) — read `../knowledge/cloud-distributed-systems.md` directly.
- **Not for** greenfield scalability design (sharding, caching topology) unless resilience is the goal.
- Resilience is layered, never one pattern. The doc's rule (concept #8): large incidents "usually start from something small snowballing" — you combine patterns, you don't pick one.

## Inputs to gather first
Do not design until you have these — they pick the pattern for you:
1. **Failure modes** — what actually fails? transient (network blip), dependency down, node crash, data-center loss, bad deploy.
2. **Idempotency status** of each write path — can it be safely re-run? (drives retry safety, #11).
3. **Availability target in nines** — 99.9% (8.76h/yr), 99.99% (52.5min/yr), 99.999%. State it before designing (#5, #6).
4. **RTO / RPO** — max acceptable downtime, max acceptable data loss (#31).
5. **Consistency need** — during a partition, error out (CP) or serve stale (AP)? (#20). Payments/inventory → consistent; feeds → available.
6. **Trust boundary** — do you control the clients, or must the server defend itself? (#10).

## Decision procedure
Work top-down; each step names OPTIONS + the criterion that selects one.

**1. At every remote call, set a TIMEOUT first (#8).** No unbounded waits — a hung call holds a thread and cascades. Cap wait time before adding retry.

**2. Decide retry — and only retry what's safe (#9, #10).** 
- 4XX / client-caused error → **do not retry** (retrying won't help).
- 5XX / transient / network → **retry with backoff**, capped count + capped max delay.
- Backoff OPTIONS: linear (simple, risks retry storms) → linear+jitter → exponential (1→2→4→8s) → **exponential + jitter = default** for anything hitting a shared dependency (AWS/Google standard, prevents thundering herds).
- HARD RULE: only retry idempotent operations, or ones guarded by an idempotency key (step 3). Retrying a non-idempotent write double-charges.

**3. Apply idempotency to the write paths that need it (#11).** The doc's top-6 cases that require an idempotency key or naturally-idempotent design:
   1. RESTful APIs — prefer PUT/DELETE so retries don't duplicate.
   2. Payment processing — no double-charge on retry.
   3. Order management — resubmission = one order, no double inventory deduction.
   4. Database operations — reapplying a transaction doesn't change state further.
   5. User account mgmt — retried registration ≠ duplicate account; repeated reset = one reset.
   6. Distributed messaging — reprocessing a queued message doesn't duplicate side effects.
- Implement via a **client-supplied idempotency key** deduped server-side, or design set-to-value (not increment). Any endpoint behind a retrying gateway needs this. Idempotency is the enabler for safe retry (step 2), at-least-once queues, and hot-hot redundancy (step 6).

**4. Add a CIRCUIT BREAKER around retried dependencies (#8, #10).** Retry without a breaker amplifies an outage into a retry storm. Breaker stops calls once an error threshold is crossed, waits a timeout, admits limited traffic, then ramps back to full if healthy. At a trust boundary you don't control, put a **flow-control gateway** in front (#10): rate limiter (token bucket for bursts / leaky bucket for constant rate) + circuit breaker, so one bad client can't sink the fleet.

**5. Layer the remaining Resiliency Patterns by blast radius (#8).** Combine, don't substitute:
- **Bulkhead** — isolate resource pools so one failure doesn't drain everything.
- **Rate limiting + Load shedding** — at the edge, drop excess to protect the core.
- **Back pressure** — signal upstream to slow down.
- **Let it crash** — fail fast, restart clean (pairs with stateless, disposable processes, 12-factor #35).
- Layering order: timeout+retry at call site → breaker to stop storms → bulkhead to contain → rate-limit/shed at the edge.

**6. Design for high availability with redundancy + the nines math (#5, #6, #7).**
- The math: two nodes at 90% each → 99% availability. Redundancy multiplies uptime; state your nines target first.
- Redundancy OPTIONS (#6): **Primary-Secondary** = safe default (secondary serves reads + simple failover; reads can be stale). **Primary-Backup** = manual failover, backup idle. **Primary-Primary** = more throughput but risky — only if writes partition so two nodes never touch the same key. **Hot-hot** = max availability but downstream must dedupe → requires idempotency (step 3). **Leaderless quorum** = valid when write-quorum + read-quorum > total nodes; tolerate eventual consistency.
- Fault-tolerance principles to cover (#7): Replication, Redundancy, Load Balancing (no SPoF), **Failover** (auto-switch — detection is worthless without it), **Graceful Degradation** (cheapest big win: serve stale cache / disable recommendations rather than 500 the whole page), Monitoring & Alerting.

**7. Detect node failures with a heartbeat (#13).** Choose by what you need to know:
- **Push-based** = simplest default (node emits signal; missing → failed). Tune interval/threshold or congestion causes false-positive flapping.
- **Pull-based** = less traffic, higher detection latency.
- **With health-check** (CPU/mem/app metrics) for nuanced decisions.
- **With timestamps** to tell "slow" from "dead."
- **With acknowledgement** when the network *path* matters (partitions).
- **With quorum** when detection feeds consensus/leader election (Raft/Paxos).

**8. Add a distributed lock ONLY when true mutual exclusion is required (#12).** Locks are correctness tools, not performance tools — they serialize and cap throughput. Prefer idempotency (step 3) or single-writer partitioning first. The doc's cases that genuinely need one: leader election, task scheduling (run on exactly one worker), resource allocation (one process to a shared file/device), microservices coordination, inventory (concurrent buys of the same item), session management (one server modifies a session). Implement with Redis Redlock / ZooKeeper / etcd. **Always set a lease/TTL** so a crashed holder can't deadlock, and design for the lock service itself failing.

**9. Pick a disaster-recovery strategy from RTO/RPO (#31).** Set RTO/RPO from business impact first, then buy the cheapest strategy that meets them:
- **Backup & Restore** — RTO hours–days, RPO up to last backup. Non-critical data.
- **Pilot Light** — crucial components ready to scale up. RTO minutes–hours.
- **Warm Standby** — semi-active with current data. RTO minutes–hours, RPO minutes.
- **Hot Site / Multi-Site** — full parallel duplicate. RTO ~immediate, RPO seconds. Expensive — reserve for revenue-critical.
- Test failover regularly: an untested DR plan is only a hypothesis.

## Checklist
- [ ] Every remote call has a timeout.
- [ ] Retries only on 5XX/transient, capped count + delay, exponential + jitter.
- [ ] Every retried write is idempotent or keyed (checked against the top-6 cases).
- [ ] Circuit breaker wraps retried dependencies; gateway (rate-limit + breaker) at untrusted boundaries.
- [ ] Bulkhead / load-shedding / back-pressure applied per blast radius.
- [ ] Availability target stated in nines; redundancy model chosen (default Primary-Secondary).
- [ ] Failover is automatic; graceful degradation path defined.
- [ ] Heartbeat detection tuned to avoid flapping.
- [ ] Distributed lock only where mutual exclusion is required, with a TTL.
- [ ] RTO/RPO set from business impact; DR strategy chosen and failover tested.

## Common pitfalls
- **Retry without a circuit breaker** — turns a blip into a retry storm (#8).
- **Retrying non-idempotent writes** — double charges/orders (#9, #11).
- **Trusting clients to back off** — put the breaker/rate-limiter server-side (#10).
- **Unbounded timeouts** — one slow dependency exhausts the thread pool.
- **Detection without failover** — monitoring that pages a human but doesn't switch over (#7).
- **Too-aggressive heartbeat threshold** — false positives, flapping during congestion (#13).
- **Distributed lock as a perf tool** — it only serializes; and no TTL = deadlock on holder crash (#12).
- **Primary-Primary on the same key** — unpredictable final state (#6).
- **Untested DR** — a hypothesis, not a plan (#31).
- **Maxing all four properties** — scalability/availability/reliability/performance trade off; name your target (#5, #21).

## Deeper reference
Full concepts, diagrams, and numbers in `../knowledge/cloud-distributed-systems.md`:
- #8 Resiliency patterns · #9 Retry strategies & backoff · #10 Web request error handling
- #11 Idempotency (top 6) · #12 Distributed locks (top 6) · #13 Node failure detection (heartbeat)
- #5 Fantastic Four · #6 High availability & redundancy (nines math) · #7 Fault-tolerant principles
- #31 Disaster recovery (RTO/RPO) · #20 CAP/BASE · #21 Trade-offs

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output
When applying this skill, produce:
1. A failure-mode → pattern table (each failure mapped to timeout/retry/breaker/failover/lock/DR).
2. The stated nines target and RTO/RPO, with the redundancy + DR strategy that meets them.
3. The list of write paths made idempotent and how (key vs naturally idempotent).
4. Concrete config: timeout values, retry cap + backoff formula, breaker thresholds, lock TTLs.

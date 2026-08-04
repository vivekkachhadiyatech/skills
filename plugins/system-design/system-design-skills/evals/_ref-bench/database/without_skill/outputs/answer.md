# The CAP Theorem

## What it says

The CAP theorem (Brewer's theorem) states that a distributed data store can guarantee at most **two** of the following three properties at the same time:

- **Consistency (C)** — every read reflects the most recent successful write (or an error). All nodes see the same data at the same time. (Note: this is *linearizability*, not the "C" in ACID.)
- **Availability (A)** — every request to a non-failing node receives a non-error response, without a guarantee that it contains the most recent write.
- **Partition tolerance (P)** — the system keeps operating even when network messages between nodes are dropped or delayed (a "partition").

The formal result (Gilbert & Lynch, 2002) proves you cannot have all three under an asynchronous network.

## The part most explanations get wrong

CAP is not "pick any 2 of 3." In any real distributed system, **network partitions will happen** — cables fail, packets drop, nodes get isolated. So P is not optional; it's a fact of life you must tolerate.

That reduces the real choice to: **when a partition occurs, do you sacrifice C or A?**

- **CP system** — during a partition, refuse or block requests that can't be made consistent. You stay correct but some nodes become unavailable. (e.g. a partitioned minority in a quorum system stops serving writes.)
- **AP system** — during a partition, keep answering, accepting that some nodes return stale or conflicting data, and reconcile later.

When there is **no** partition (the normal case, 99.9%+ of the time), a well-designed system gives you *both* C and A. CAP only forces a tradeoff during the partition itself.

## PACELC — the more useful refinement

CAP ignores the common case. **PACELC** completes it:

> **If** there is a **P**artition, trade off **A** vs **C**; **E**lse (normal operation), trade off **L**atency vs **C**onsistency.

This matters because the everyday cost of strong consistency isn't availability — it's **latency**. Coordinating a write across replicas (quorums, consensus) adds round trips. So even with no partition, you're constantly trading consistency against speed. PACELC captures the decision you actually make daily; CAP only captures the rare failure.

Examples:
- **PC/EC** (consistency-first always): traditional RDBMS clusters, Spanner, ZooKeeper, etcd.
- **PA/EL** (availability + low latency): Dynamo-style stores, Cassandra (tunable), Riak.
- **PA/EC**: MongoDB (roughly).

---

## How CAP SHOULD guide database choice

1. **Frame it as a business question, not a database-feature question.** Ask: "When the network splits, what is worse for *this* data — showing stale/wrong data, or showing an error / being unavailable?" That answer picks CP vs AP.
   - Money, inventory, bookings, unique-username claims → correctness matters more → lean **CP**.
   - Likes, view counts, feeds, presence, cart contents, telemetry → availability matters more, stale is fine → lean **AP**.

2. **Decide per-workload, not per-company.** The same product often needs both. Order/payment records want CP; the "recently viewed" list wants AP. Choose the property that fits each dataset.

3. **Think in PACELC (latency), not just CAP.** For most services the daily question "how much latency will strong consistency cost me, and can I afford it?" matters far more than the once-a-year partition. Use it to decide whether you need synchronous replication / quorums or can accept eventual consistency.

4. **Use tunable consistency where offered.** Cassandra, DynamoDB, MongoDB, etc. let you set consistency *per operation* (e.g. quorum reads/writes vs. one). CAP is then a per-query dial, not a database-wide verdict.

---

## How CAP should NOT guide database choice

1. **Don't treat "CA" as a real option.** Any system spanning a network is P by necessity. A single-node database is "CA" only because it isn't distributed — and then CAP isn't even the relevant lens.

2. **Don't reduce a database to one letter.** "MongoDB is CP" / "Cassandra is AP" are marketing-grade simplifications. Real systems have tunable knobs, and their behavior depends on configuration (replication factor, quorum settings, write concern). Read the actual guarantees, not the label.

3. **Don't conflate CAP's "C" with ACID's "C".** CAP consistency = linearizability (one up-to-date view). ACID consistency = the database enforces its invariants/constraints within a transaction. A database can be ACID and still be AP-flavored across nodes.

4. **Don't let CAP be the *only* selection criterion.** It says nothing about the things that usually decide a database: data model fit (relational vs document vs graph vs wide-column vs time-series), query patterns, transaction/isolation needs, operational maturity, ecosystem, cost, team familiarity, and scale requirements. CAP narrows one axis; it doesn't pick a database.

5. **Don't over-index on the rare failure.** Choosing a hard-CP store and eating constant latency to survive a partition that happens once a year may be the wrong trade. Weigh the everyday cost (PACELC's latency arm) against the failure-mode cost.

6. **Don't assume "eventually consistent" means "sometimes wrong forever."** AP systems reconcile (read-repair, vector clocks, CRDTs, anti-entropy). The real question is whether your app can tolerate a *bounded window* of staleness — often it can.

## One-line takeaway

CAP only forces a Consistency-vs-Availability choice *during a network partition* — use it to ask "stale data or an error?" per dataset, but pick your actual database on data model, latency (PACELC), consistency knobs, and operational fit, not on a single CP/AP label.

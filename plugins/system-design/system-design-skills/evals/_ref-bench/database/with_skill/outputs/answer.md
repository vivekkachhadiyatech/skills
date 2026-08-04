# CAP Theorem and Database Choice

**Summary:** CAP says a distributed system can't keep 100% consistency *and* availability *during* a network partition, so use it to open the tradeoff conversation — not to pick a database.

## What CAP is

A distributed system can't simultaneously provide more than two of:

- **Consistency (C)** — all clients see the same data at the same time, regardless of which node they hit.
- **Availability (A)** — every request gets a response, even if some nodes are down.
- **Partition tolerance (P)** — the system keeps operating despite network partitions (dropped/delayed messages between nodes).

The familiar "pick 2 of 3" framing is misleading. Because network partitions are a fact of life in any real distributed system, **P is not optional** — you don't get to trade it away. So the real choice is only what to sacrifice *when a partition is happening*: consistency or availability.

## Why the "2 of 3" framing misleads

- The theorem is about **100%** consistency and **100%** availability. It only prohibits a tiny slice of the design space: perfect availability *and* perfect consistency *during* a partition — a rare condition, not the steady state ("CAP Twelve Years Later").
- Most of the time there is **no partition**, and CAP says nothing about that common case. The everyday tradeoff you actually tune is **latency vs. consistency** when the network is healthy — which is what **PACELC** captures (Partition → C/A, Else → Latency/Consistency).

## How it should guide database choice

- Use CAP to **start** the tradeoff conversation: during a partition, does this workload need to keep answering (favor A) or refuse rather than serve stale/conflicting data (favor C)?
- For real decisions, reason about the **PACELC latency-vs-consistency tradeoff in the common no-partition case**, then layer on the workload-specific traits (data model, read/write patterns, scale, operational fit).

## How it shouldn't guide database choice

- **Don't justify a choice on CAP alone.** "It's AP" is not a reason. Cassandra isn't chosen for chat *because* it's AP — it's chosen for a whole list of other desirable traits (write throughput, tunable consistency, horizontal scale). Dig deeper.
- Don't treat CAP as a decision that *closes* the discussion. It's **necessary but not sufficient** for picking a database — a starting filter, not the answer.

---
*Source: database-and-storage knowledge doc §18 (CAP theorem), faithful to the ByteByteGo source.*

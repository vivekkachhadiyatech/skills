# Scaling the Admin Dashboard API — Ordered Plan

p95 latency spiked at 500k users; the reports endpoint (heavy aggregate queries) is the worst offender. Levers are ordered cheapest/safest first. Do them in order, measure after each, and stop when p95 is back in budget — you probably won't need the bottom of the list.

## Rung 0 — Measure before you touch anything (prerequisite, not optional)

You can't order levers if you don't know what's slow.

- **What to do:** Turn on `pg_stat_statements` (or your DB's equivalent) and APM/tracing on the API. Find the actual slow queries behind the reports endpoint, their call counts, and the p95 breakdown (DB time vs app time vs serialization).
- **Criteria to proceed:** You have a ranked list of the 3–5 queries that dominate reports p95.
- **Tradeoff:** A few hours of setup. Skipping it means every lever below is a guess. Never skip.

---

## Rung 1 — Add missing indexes on the aggregate queries

Cheapest, safest, highest-leverage lever for "heavy aggregate queries." Most aggregate pain is a sequential scan or a sort that should have been an index.

- **What to do:** For the slow reports queries, add indexes covering the `WHERE`, `JOIN`, and `GROUP BY` columns. Use `EXPLAIN (ANALYZE, BUFFERS)` to confirm the plan flips from Seq Scan to Index Scan. Consider composite and partial indexes for the common filters (e.g. `WHERE org_id = ? AND created_at > ?`).
- **Criteria:** `EXPLAIN ANALYZE` shows index usage and the query drops from seconds to milliseconds.
- **Tradeoff:** Index build can lock/load the table — use `CREATE INDEX CONCURRENTLY` in Postgres. Each index slows writes slightly and costs disk. On an admin dashboard read is dominant, so this is nearly free. **Reversible** (drop the index).

## Rung 2 — Fix the queries themselves

- **What to do:** Kill N+1 patterns (batch/eager-load), remove `SELECT *`, push filters into the DB instead of the app, avoid `OFFSET` deep-pagination, and rewrite correlated subqueries. For reports specifically, check whether you're aggregating far more rows than the user actually sees.
- **Criteria:** Query count per request drops; rows scanned drops toward rows returned.
- **Tradeoff:** Pure code change, no infra. Low cost, needs careful testing so results don't change. Reversible.

## Rung 3 — Cache the reports responses

Reports are aggregates that rarely change minute-to-minute — the textbook cache candidate.

- **What to do:** Put the computed report behind a cache (Redis, or even in-memory if single-instance) keyed by report params + org + time bucket, with a TTL (e.g. 1–5 min). Optionally HTTP `Cache-Control`/ETag so the browser/CDN helps.
- **Criteria:** Cache hit ratio is high (reports are re-fetched more often than the underlying data changes) and users tolerate slightly stale numbers.
- **Tradeoff:** Staleness — admin numbers lag by the TTL. Adds a cache dependency and invalidation logic. Cheap infra, medium correctness care. Reversible (drop the cache layer, fall back to live query).

## Rung 4 — Add DB read replicas and route reads to them

Admin dashboards are read-heavy; the primary shouldn't serve report scans while also taking writes.

- **What to do:** Stand up one or more read replicas. Route reports/dashboard reads to replicas, keep writes on the primary.
- **Criteria:** The primary's CPU/IO is the bottleneck, and reads dominate. If a single replica-worth of read capacity fixes it, stop here.
- **Tradeoff:** Replication lag — reads can be slightly behind writes (usually fine for admin/reporting; not fine for read-after-write flows). App must distinguish read vs write connections. Moderate infra cost, mostly reversible.

## Rung 5 — Scale the API tier horizontally (if app CPU is the bound)

- **What to do:** Run the API stateless behind a load balancer and add instances/autoscaling. Move any in-process session/state to Redis/DB first.
- **Criteria:** APM shows app-server CPU (not DB) saturating, and instances are stateless enough to clone.
- **Tradeoff:** Doesn't help if the DB is the bottleneck (common here — it usually is). Cost scales with instance count. Reversible.

## Rung 6 — Precompute / materialize the aggregates

If reports are still slow after caching because the aggregation itself is expensive over huge tables.

- **What to do:** Use materialized views (refreshed on a schedule) or a rollup/summary table maintained incrementally (nightly job, or updated on write). Serve reports from the rollup, not the raw rows.
- **Criteria:** The aggregate query is inherently heavy (scans millions of rows) even with indexes, and the report granularity (e.g. per-day) tolerates periodic refresh.
- **Tradeoff:** Data freshness bounded by refresh interval; added pipeline to build and monitor. Higher engineering cost. Reversible-ish (report falls back to live query).

## Rung 7 — Move heavy/long reports to async generation

For the genuinely expensive reports that don't need to be interactive.

- **What to do:** Turn "generate report" into a job: enqueue, worker computes, notify/poll for the result (or email/download link). The endpoint returns immediately.
- **Criteria:** Some reports take seconds+ and users accept "we'll have it ready shortly" instead of a blocking request.
- **Tradeoff:** UX change (no longer synchronous) plus a queue + worker to run. Removes long requests from the p95-critical path entirely. Medium cost.

## Rung 8 — Offload analytics to a purpose-built store

Last resort for scale, when aggregates over hundreds of millions of rows are the steady state.

- **What to do:** Stream data into an OLAP/columnar store (ClickHouse, BigQuery, Redshift, or Elasticsearch) and run reports there instead of the OLTP DB.
- **Criteria:** Everything above is done and analytic query volume/size still overwhelms Postgres, or reporting load is hurting transactional traffic.
- **Tradeoff:** New system to run, ETL/CDC pipeline, eventual consistency, real cost and operational weight. Only worth it at sustained analytics scale.

## Rung 9 — Shard / partition the data

The heaviest, least-reversible lever. Almost never needed at 500k users if the above are done.

- **What to do:** Partition big tables by time or org (Postgres declarative partitioning) so reports touch one partition; shard across DBs only if a single primary genuinely can't hold the write/data volume.
- **Criteria:** A single DB can't physically hold the data or write load even with replicas and rollups.
- **Tradeoff:** Major complexity — cross-shard queries, rebalancing, operational burden, hard to reverse. This is the expensive/dangerous end; earn your way here only after Rungs 1–8.

---

## Summary of the order and why

| # | Lever | Cost | Reversible | Fixes |
|---|-------|------|-----------|-------|
| 1 | Indexes | very low | yes | scans/sorts on reports |
| 2 | Query rewrites | low | yes | N+1, over-scanning |
| 3 | Cache reports | low | yes | repeated identical aggregates |
| 4 | Read replicas | medium | mostly | read-heavy load on primary |
| 5 | Horizontal API | medium | yes | app-CPU bound (not DB) |
| 6 | Materialized rollups | med-high | mostly | inherently heavy aggregates |
| 7 | Async reports | medium | yes | long blocking requests |
| 8 | OLAP store | high | no | analytics at massive scale |
| 9 | Shard/partition | very high | no | single DB can't hold it |

**Rule of thumb:** measure, do the top rung that applies, re-measure, stop when p95 is in budget. At 500k users, Rungs 1–4 fix the vast majority of dashboard/report latency problems. Everything below Rung 4 is progressively more expensive and less reversible — don't reach for it on a hunch.

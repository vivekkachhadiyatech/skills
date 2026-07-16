# Scaling the Admin Dashboard Reports API

## 0. Measure first — you cannot scale a bottleneck you haven't located

Everything below is wrong if the saturated resource isn't confirmed. "reports endpoint is worst, heavy aggregate queries" points at the DB, but confirm before touching topology.

**Do this before pulling any lever:**

| Signal | How to get it | What it tells you |
|---|---|---|
| Which resource is pegged | DB CPU/IO, app CPU, connection-pool wait time during the p95 spike | DB-bound vs app-bound vs pool-starved |
| The actual slow SQL | `pg_stat_statements` ordered by `total_exec_time` (or slow query log) | The specific aggregate queries to fix |
| Query plan | `EXPLAIN (ANALYZE, BUFFERS)` on the top offenders | Seq scan vs index scan; rows examined vs returned |
| Read/write ratio | app metrics or `pg_stat_statements` calls | A dashboard is ~99% read → replicas/caching apply, sharding almost certainly does not |
| Cardinality of the reports | how many rows an aggregate scans | Whether pre-aggregation is worth it |

**Targets, stated as numbers (fill from your SLO — placeholders below):**
- p95 reports endpoint: currently ~X ms, target **≤ 500 ms** (interactive dashboard budget).
- Reports QPS: ~Y now, projected ~Z. Aggregate scans that touch millions of rows at even 10 QPS will peg a single primary.
- Latency ladder anchor: a 1 ms indexed point read is normal; a 2 s aggregate over 500k users' worth of rows is the problem, and it does not belong on the request path.

**Consistency tolerance — the gate for half the levers:** admin reports are near-universally OK being minutes stale. Confirm this explicitly with the product owner. If "revenue as of 5 minutes ago" is acceptable, caching + pre-aggregation + replicas all open up. If a specific report must be to-the-second, exclude only that report from caching, not all of them.

Stop-condition for the whole plan: apply the cheapest lever that gets p95 under target, then **re-measure**. Do not pre-apply a later lever.

---

## The ordered levers (cheapest/safest → most complex)

### Lever 1 — Fix the queries in place (do this first, always)

**Trigger:** `EXPLAIN ANALYZE` shows seq scans, sorts spilling to disk, or rows-examined ≫ rows-returned. This is where most "slow database" problems die, at zero architectural cost.

**Concrete moves, in order:**
1. **Add the missing indexes.** For a reports query filtering `WHERE org_id = ? AND created_at >= ?` and grouping, add a composite index matching the filter+sort:
   `CREATE INDEX CONCURRENTLY idx_events_org_created ON events (org_id, created_at) INCLUDE (amount, status);`
   `CONCURRENTLY` so it doesn't lock the table in prod. The `INCLUDE` covers the aggregate columns → index-only scan, no heap fetch.
2. **Kill `SELECT *` and over-fetching.** Aggregates should select only grouped keys + `SUM/COUNT`, never full rows.
3. **Connection pooling.** If pool-wait is high (500k users → many concurrent admin sessions can starve a naive pool), put **PgBouncer in transaction mode** in front, pool size ~= (cores × 2..4). Symptom this fixes: fast queries that still show high end-to-end latency because they wait for a connection.

**Tradeoff:** each index slows writes and costs disk. Over-index and your ingest path degrades. Add only indexes that a top query in `pg_stat_statements` actually uses.

**Re-measure. If p95 clears, STOP here.**

---

### Lever 2 — Pre-aggregate the heavy reports (materialized views)

**Trigger:** the query is already indexed but still slow because it *inherently* scans a lot (e.g. "total signups per day for the last year across all orgs"). You can't index your way out of a full aggregation — so compute it once, not per request.

**Concrete:**
```sql
CREATE MATERIALIZED VIEW mv_daily_report AS
SELECT org_id, date_trunc('day', created_at) AS day,
       count(*) AS signups, sum(amount) AS revenue
FROM events
GROUP BY org_id, day;

CREATE UNIQUE INDEX ON mv_daily_report (org_id, day);  -- enables CONCURRENTLY refresh
```
Refresh on a schedule that matches your staleness tolerance:
`REFRESH MATERIALIZED VIEW CONCURRENTLY mv_daily_report;` every 5 min via cron/pg_cron. The endpoint now reads a few thousand pre-aggregated rows instead of scanning millions.

**Invariant / enforcement:** the report is correct *as of the last refresh*. The refresh timestamp must be returned in the API response (`"as_of": "2026-07-14T10:05:00Z"`) so the dashboard shows data freshness — otherwise stale numbers look like bugs.

**Tradeoff:** data is stale up to the refresh interval, and the refresh itself consumes DB IO (run it on a replica or off-peak if it competes with live traffic). Only fits reports whose grain is known ahead of time.

**Re-measure. Materialized views alone often clear an admin-reports bottleneck. If so, STOP.**

---

### Lever 3 — Cache the endpoint responses (offload repeated reads)

**Trigger:** the same reports are requested repeatedly (many admins hitting the same dashboard, auto-refresh polling). After lever 2 the query is cheap, but why hit the DB at all for identical results within the staleness window?

**Concrete:**
- **Cache-aside in Redis**, keyed by the exact query params: `report:{report_id}:{org_id}:{date_range}:{filters_hash}` → JSON blob.
- **TTL = your staleness tolerance** (e.g. 300 s), **jittered** (`300 ± rand(30)`) so a fleet of dashboards doesn't all miss and stampede the DB at the same second (thunder herd).
- **Write-around / cache-aside** (not write-through) — reports are derived, there's nothing to write through.
- For the handful of hottest report keys, **don't let them expire unprotected** — refresh them proactively (a background job repopulates before TTL) to avoid a cache-breakdown stampede on the most-viewed report.
- **CDN**: if any reports are non-personalized or exportable (CSV/PDF), serve them through a CDN with `Cache-Control: max-age=300`. Free latency win + absorbs load at the edge.

**Failure-mode guards (name them, don't hand-wave):**
- Thunder herd → jittered TTL (above).
- Cache down → circuit breaker: on Redis timeout, fall through to lever-2 materialized view directly, don't fail the request.
- Cache penetration (requests for nonexistent org/report) → null-cache the miss with a short TTL so garbage params can't hammer the DB.

**Tradeoff:** invalidation complexity and staleness on top of lever 2's staleness — they compound. Keep one clear staleness budget across MV-refresh + cache-TTL so the numbers are explainable.

**Re-measure. For a read-heavy dashboard, levers 1–3 clear the vast majority of cases. STOP if p95 is under target.**

---

### Lever 4 — Route reads to a read replica

**Trigger:** *after* caching, the DB is still the bottleneck — i.e. cache misses / MV refreshes / non-cacheable personalized reports still saturate the primary, and the primary is also serving live app writes it can't share cycles with.

**Concrete:**
- Add one Postgres read replica. Route **all reports/dashboard reads → replica**, keep writes and the live app on the **primary**.
- Run the **materialized-view refresh on the replica** if supported, or on the primary off-peak — pick so it doesn't fight live traffic.

**Read-after-write decision (required, not optional):** admin reports don't need to reflect a write from 200 ms ago, so replica lag is fine here — that's *why* reports are the right thing to move off the primary. Any endpoint that DOES need read-your-write (rare for reports) stays pinned to the primary. Make this routing explicit per-endpoint, not global.

**Tradeoff:** replication lag (reads are stale by the lag, usually < 1 s but spikes under write load). Replicas scale **reads only** — if the *primary* is write-saturated, a replica does nothing for it.

**Re-measure.**

---

### Lever 5 — App layer: stateless + horizontal + async exports

Pull these only if lever-0 measurement showed the **app tier** (not the DB) is the bottleneck, or once the DB is handled and app CPU becomes the limit.

- **Stateless first (prerequisite for scaling out):** move any per-server session/report-state into Redis. Local state silently breaks load balancing and autoscaling. Cheap, do it before adding servers.
- **Horizontal scale + load balancer:** app is read-serving and CPU-bound after stateless → add app-server replicas behind an **L7 load balancer** (HTTP path routing, TLS termination), least-connections algorithm since report requests have uneven duration. Add **autoscaling** if admin traffic is spiky (business hours peaks).
- **Async for slow exports:** any report that legitimately takes seconds (large CSV/PDF export, year-over-year full scan) does **not** belong on the sync request path. Return **HTTP 202 + a job id**, run it on a background worker behind a queue (SQS/RabbitMQ), client polls `GET /reports/{job_id}` until `done` with a result URL. **Idempotent consumers** (dedupe on job id) so at-least-once redelivery doesn't run the same export twice.

**Tradeoff:** statelessness needs an external store; horizontal needs the LB to be HA; async adds eventual-consistency and a job-status state machine (`queued → running → done | failed`, with retry+backoff on `failed`).

---

### Lever 6 — Sharding (almost certainly NOT needed — listed for completeness)

**Trigger:** only if the **primary is write-saturated** by ingest AND replicas + caching + vertical scaling are exhausted. A read-heavy admin dashboard at 500k users is essentially never here — this is a symptom of the *ingest* path, not the *reports* path.

If you ever get here: vertical partitioning (split hot/cold columns) before horizontal; shard key = `org_id` (high cardinality, keeps per-org reports single-shard). **Cost: cross-shard aggregate queries push work into app code and negate the win** — which is exactly what a global admin report needs, so sharding actively hurts cross-org reporting. Prefer a dedicated OLAP store (ClickHouse/BigQuery, populated via CDC) over sharding OLTP if analytics volume is the real driver.

---

## What to apply NOW

1. **Lever 0 (measure)** — pull `pg_stat_statements` + `EXPLAIN ANALYZE` on the top reports queries. Non-negotiable, ~an hour.
2. **Lever 1 (index + query fix + PgBouncer)** — highest ROI, zero architecture change, ship today.
3. If those don't clear p95, **Lever 2 (materialized views)** for the inherently-heavy aggregates.

Re-measure p95 after each. Stop at the first that gets you under 500 ms. Levers 3–6 are pre-authorized but not pre-built — reach for them only when the re-measure says the current lever didn't clear it, and always at the layer that's actually saturated.

**Placeholders to fill:** current p95 (X), reports QPS now/projected (Y/Z), confirmed staleness tolerance per report, and lever-0 output naming the pegged resource.

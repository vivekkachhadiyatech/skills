# Design: URL Shortener (bit.ly clone)

Walked end-to-end via the **system-design-blueprint** (steps 1–8). Sibling skills
cross-linked at the step where each applies: **design-an-api** (step 3),
**choose-a-datastore** (step 5), **scale-a-system** (step 6),
**make-it-resilient** / **secure-the-system** (step 7).

---

## 1. Clarify requirements + scope

### Functional
- **Shorten**: given a long URL, return a short URL (`https://sho.rt/aB3xK9`).
- **Redirect**: `GET /aB3xK9` → HTTP 301/302 to the original URL.
- **Custom alias** (optional): user picks the slug (`sho.rt/my-launch`).
- **Expiration** (optional): TTL or explicit expiry date; expired links 404/410.
- **Analytics** (v2, not on the hot path): click count, referrer, geo. Deliberately
  async so it never slows a redirect.

### Non-functional
- **Availability is the property we pay for.** Redirect is on the critical path of
  someone else's page/email/SMS. Target **4-nines (99.99%, ≈52 min/yr)** on redirect.
- **Reliability** is second: a generated short code must **never** collide (two long
  URLs mapping to one code) and must **never** be lost.
- We consciously trade **strong consistency** — a newly created link becoming
  redirectable a few hundred ms late (replication lag) is fine. It is **not** fine to
  hand out the same code twice, so *code allocation* stays strongly consistent even
  though *read visibility* is eventual. (Fantastic Four: we max Availability +
  Reliability, spend down Consistency + raw write throughput.)
- **Latency**: redirect **p99 < 50 ms** server-side (it is one cache lookup + a 301).
  Create can be slower — **p99 < 200 ms**.
- **Durability**: a stored mapping is never silently dropped.

### Explicitly out of scope
Auth/accounts beyond an API key, billing, link editing after creation, A/B
destination rules. Named so nobody assumes them.

---

## 2. Capacity estimation

Anchor numbers (bit.ly-scale, order-of-magnitude):

| Quantity | Estimate | Derivation |
|---|---|---|
| New links/day | **10 M** writes/day | given scale |
| Write QPS (avg) | **~115 writes/s** | 10M / 86,400 |
| Read:write ratio | **100:1** | redirects dominate |
| Redirect QPS (avg) | **~11.5 K reads/s** | 115 × 100 |
| Redirect QPS (peak) | **~35 K reads/s** | ~3× avg burst |
| New rows/year | **~3.65 B** | 10M × 365 |
| 5-year rows | **~18 B** | drives keyspace + storage |
| Row size | **~500 B** | code + URL(~200B) + metadata |
| Storage/5yr | **~9 TB** (×~3 replication ≈ 27 TB) | 18B × 500B |
| Hot working set | top ~20% of codes | Zipf → cache these |

**Keyspace check (drives code length):** base62 (`[0-9a-zA-Z]`).
`62^6 ≈ 56.8 B` and `62^7 ≈ 3.5 T`. 6 chars covers ~57B > 18B needed, but to keep
allocation loose and never near-full (fill factor pain), **use 7 chars** → 3.5T
space, ~0.5% utilization at 5yr. Codes stay short and collisions become a
non-problem by construction.

**Cache sizing:** cache the hot 20% of 5yr rows ≈ 3.6B × 500B = 1.8 TB is too much
for one box, so cache only the **recent + hot** set. Practically: ~50M hottest codes
× 500B ≈ **25 GB** → fits a small Redis cluster. Cache hit target **>95%**, so the
DB sees only ~5% of 35K = **~1.75K read QPS** — trivially servable.

---

## 3. API contract

REST — the surface is CRUD-ish and cache/CDN-friendly (a redirect is a plain
cacheable GET). gRPC/GraphQL buy nothing here; the redirect *must* be a raw HTTP GET
a browser can follow. → full contract-first procedure in **design-an-api**.

### Create
```
POST /api/v1/links
Authorization: Bearer <api_key>
Idempotency-Key: <client-uuid>            # required; see §7 double-create guard
Content-Type: application/json

{ "long_url": "https://example.com/very/long/path?x=1",
  "custom_alias": "my-launch",            # optional
  "expires_at": "2027-01-01T00:00:00Z" }  # optional
```
Responses:
- `201 Created` → `{ "short_url":"https://sho.rt/aB3xK9C","code":"aB3xK9C","long_url":"...","expires_at":null }`
- `200 OK` → same body, when the **same Idempotency-Key** replays (no new code minted)
- `409 Conflict` → `{ "error":"alias_taken" }` (custom alias already exists)
- `400 Bad Request` → `{ "error":"invalid_url" }` (fails URL validation, §7)
- `401 Unauthorized` → bad/missing API key
- `429 Too Many Requests` → `Retry-After: <sec>`, rate limit tripped

### Redirect (the hot path)
```
GET /{code}
```
- `301 Moved Permanently` + `Location: <long_url>` + `Cache-Control: public, max-age=86400`
  — default; lets browsers/CDN cache, shrinking our load. Use **302** instead when the
  link records analytics or may change/expire soon (301 gets cached by clients and
  stops hitting us).
- `404 Not Found` → unknown code
- `410 Gone` → code existed but expired

### Metadata (cold path, not cached)
```
GET /api/v1/links/{code}        → 200 { code, long_url, created_at, expires_at, clicks }
DELETE /api/v1/links/{code}     → 204 (soft delete: sets state=deleted)
```

---

## 4. High-level architecture

Data-flow request path, kept simple (no premature microservice split — one Link
service handles both create and redirect; they share a store but are separately
autoscaled):

```
                     ┌── redirect (GET /{code}) ──────────────────────────┐
client ── DNS ──► CDN edge (caches 301s) ──► LB ──► Link service (stateless)
                                                        │  1) Redis lookup  (hit → 301)
                                                        │  2) DB read on miss → fill cache
                                                        │  3) emit click event → Kafka (async)
                                                        └──────────────────────────────────┘

                     ┌── create (POST /links) ─────────────────────────────┐
client ── DNS ──► LB ──► API gateway (authn, rate-limit, validate) ──► Link service
                                                        │  1) mint code (KGS, §5)
                                                        │  2) INSERT (UNIQUE guard, §7)
                                                        └──► DB (primary) ──► async replicate

Kafka click events ──► analytics worker ──► aggregate store (counts)   [off hot path]
```

- **CDN / edge** caches the 301 responses — a repeated redirect can be served without
  ever reaching us.
- **API gateway** (create path only): API-key authn, rate limiting, URL validation,
  idempotency-key handling.
- **LB** spreads across **stateless** Link-service instances (no session; any box
  serves any request → free horizontal scale).
- **Redis** is the read cache in front of the DB.
- **Kafka** decouples analytics so a slow/broken analytics pipeline can never slow or
  fail a redirect.

---

## 5. Data model + storage choice

### Entity
```
links
  code         VARCHAR(7)   PRIMARY KEY          -- base62 short code
  long_url     TEXT         NOT NULL
  owner_key    VARCHAR      NOT NULL             -- which API key created it
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
  expires_at   TIMESTAMPTZ  NULL                 -- NULL = never
  state        VARCHAR      NOT NULL DEFAULT 'active'   -- active | expired | deleted

  UNIQUE (code)                                  -- collision made impossible by the PK
  -- for custom aliases, the alias IS the code, so the same PK/UNIQUE guards it
```
Analytics counts live in a **separate** store (`clicks(code, count, ...)`), written by
the async worker — never joined on the redirect path.

### Store choice → run via **choose-a-datastore**
Access pattern is a **point lookup by primary key** (`WHERE code = ?`), no range
scans, no joins on the hot path. That screams **key-value**. But writes need a hard
**uniqueness invariant** and we want simple ops.

- **Redirect store:** the read cache (**Redis**) absorbs >95% of reads; the backing DB
  only needs to be a reliable KV point store. A **relational DB (Postgres)** is the
  lazy correct pick — the `PRIMARY KEY (code)` gives us the uniqueness guarantee *for
  free*, and at ~115 write QPS a single primary handles writes comfortably for years.
  We are **not** sharding on day one (blueprint pitfall: sharding too early).
  `ponytail: single Postgres primary + read replicas; shard by hash(code) only when
  write QPS or 9TB storage forces it — see §6.`

**SQL vs NoSQL tradeoff, stated:** we take SQL for the built-in `UNIQUE`/PK
enforcement and operational familiarity, accepting that horizontal write scaling later
needs explicit sharding (vs a wide-column store like Cassandra/DynamoDB that shards
natively but makes us enforce uniqueness ourselves via conditional writes). At 18B
rows / 9TB this is a real future fork — flagged, not pre-built.

### Code generation — the core "no collision" mechanism
Two candidate strategies; we pick #2.

1. **Hash + check** — `base62(md5(long_url))[:7]`, retry on collision. Simple but
   needs a read-before-write and a retry loop; birthday collisions grow with the table.
2. **Key Generation Service (KGS) / counter-based** — a monotonic 64-bit ID source
   (a dedicated sequence, or a **Snowflake-style / range-leased counter**) → base62-encode
   it → that *is* the code. **Collisions are structurally impossible** because IDs are
   unique by construction; no read-before-write, no retry.

   Enforcer: the KGS hands each Link-service instance a **pre-allocated range** (e.g.
   1M IDs) via a `SELECT ... FOR UPDATE` + `UPDATE ranges SET next = next + 1000000`
   on a tiny `ranges` table (or a Redis `INCRBY` on a counter). Each instance then
   burns its range locally with no coordination. If an instance dies mid-range, that
   range is simply lost — 3.5T keyspace makes waste irrelevant. Non-sequential-looking
   codes (to prevent enumeration) come from base62-encoding `id XOR secret` or a
   Feistel permutation of the counter, so codes aren't guessably sequential.

**Custom aliases** bypass the KGS: `INSERT ... code = 'my-launch'`; the `PRIMARY KEY`
throws on duplicate → we return `409`.

---

## 6. Scale the design → **scale-a-system**

Attack bottlenecks in blueprint order (stateless → LB → cache → replicas → shard):

1. **Stateless services** — already; the KGS range-lease is the only shared state, and
   it's touched once per 1M creates, not per request.
2. **Load balance** — L7 LB across Link-service instances; autoscale on CPU/QPS.
3. **Cache (the big lever)** — Redis in front of Postgres, **cache-aside (read-through)**
   on redirect:
   - hit → return 301 immediately (the 95%+ case).
   - miss → read Postgres, `SET code → long_url EX 86400`, return.
   - Entries are effectively immutable (a code's target rarely changes), so staleness
     is a non-issue; on delete/expire we `DEL` the key.
   - Read-through chosen over write-through because most created links are **never
     clicked** — writing every new link into cache would waste 95% of the RAM. Warm on
     first read instead.
4. **CDN 301 caching** — the edge caches `Cache-Control: max-age=86400` 301s, so the
   hottest links are served without touching origin at all. This is what makes the p99
   budget trivially met.
5. **Read replicas** — point cache misses at Postgres **read replicas**; the primary
   takes only writes (~115 QPS). Async replication → newly created links may lag a few
   hundred ms before visible on a replica. Acceptable (§1). To dodge "just created,
   immediately redirect" misses, the create response is served from primary and the
   cache is warmed on create for custom aliases.
6. **Shard — last resort.** Only when the primary's write QPS or the 9TB dataset
   outgrows one box. Shard key = `hash(code)` (uniform, point-lookup friendly);
   **consistent hashing** so adding shards doesn't remap the world. Not built now.

Read-heavy 100:1 + latency-tolerant reads ⇒ the textbook remedy is exactly this:
**cache + CDN + replicas**, denormalized single-table point lookups, eventual read
consistency. No queue on the redirect path; the only queue (Kafka) carries analytics.

---

## 7. Reliability & security → **make-it-resilient** + **secure-the-system**

### SPOFs designed out
| Component | SPOF? | Mitigation |
|---|---|---|
| Link service | no | N stateless instances behind LB; lose one, LB reroutes |
| Redis cache | tolerable | on total cache loss we serve from replicas (slower, not down); Redis in cluster/replicated mode, hot-warm |
| Postgres primary | **yes** | single-leader with **synchronous standby** + automatic failover (Patroni); RPO≈0, RTO<30s |
| Read replicas | no | ≥2; LB over them, drop a dead one |
| KGS counter | **yes** | range-lease means instances hold local ranges → KGS can be down briefly and creates keep flowing until ranges drain; back it with the replicated Postgres primary |
| Kafka/analytics | no | fully async; if down, redirects are unaffected and click events buffer/drop |

**Graceful degradation:** cache down → replicas; analytics down → redirects still 301;
primary down → reads continue from replicas/cache, **creates pause** (we chose
Availability-of-reads over availability-of-writes; a brief inability to *mint* new
links is far less bad than failing redirects). This is the CAP call made concrete:
under partition, the **read path stays AP**, the **write/allocation path stays CP**.

**Resiliency patterns (concrete):**
- Link service → Postgres: **250 ms timeout**, **retry ×2 with exponential backoff +
  jitter**, wrapped in a **circuit breaker** (open after 50% errors over 10s) so a
  struggling DB sheds load instead of amplifying (blueprint pitfall: retry without
  breaker).
- On breaker-open for a redirect, serve from cache only; on breaker-open for a create,
  return `503 Retry-After`.

**Idempotency — the double-create enforcer (Make-it-concrete):**
A retried `POST /links` must not mint two codes. Mechanism:
```
idempotency_keys( key VARCHAR PRIMARY KEY, code VARCHAR, created_at TIMESTAMPTZ )
```
On create: `INSERT INTO idempotency_keys(key, code) VALUES ($key, $newcode)`.
- Success → proceed with that code.
- **PK violation** (key already used) → `SELECT code WHERE key=$key`, return `200` with
  the **original** code. No second code, no second row. The DB constraint — not app
  logic — is what makes the double-create impossible.

**State machine (Make-it-concrete):** a link's `state`:
```
      create
   ───────────►  active
                   │  expires_at passes (lazy: checked on read; sweeper flips it)
                   ▼
                expired ──(DELETE)──► deleted
   active ──(DELETE)──► deleted
```
Redirect logic: `active` → 301; `expired` → 410; `deleted`/unknown → 404. Transitions
are one-directional (no resurrection) — enforced by only ever moving state "forward" in
`UPDATE ... WHERE state = <prev>`.

**Invariants (checked, not hoped):**
- `code` globally unique — enforced by `PRIMARY KEY(code)`. Cannot violate.
- One `long_url` may map to many codes (fine); one code maps to exactly one `long_url` —
  enforced by PK (a code is one row).
- `expires_at IS NULL OR expires_at > created_at` — CHECK constraint.
- Cache is always a subset of the DB truth (cache-aside only ever fills from DB;
  invalidation on delete/expire) — so a cache entry can be stale-absent (miss, we
  refill) but never stale-wrong for immutable targets.

**Security → secure-the-system:**
- **API-key auth** on all `/api/v1/*` write endpoints; redirect is public.
- **URL validation at the trust boundary** (never lazy here): reject non-`http(s)`
  schemes, block `javascript:`/`data:` (open-redirect/XSS vector), block internal/RFC-1918
  hosts and `localhost`/link-local to prevent SSRF-style abuse and using us as an
  internal-network proxy. Malformed → `400 invalid_url`.
- **Rate limit** per API key at the gateway (e.g. token bucket, 100 creates/min) →
  `429 + Retry-After`; stops one key from exhausting the keyspace or the DB.
- **Abuse/phishing:** async-scan destinations against a safe-browsing blocklist; flip
  flagged codes to a warning interstitial (off the hot path, not built day 1 — flagged).
- HTTPS everywhere; API keys stored **hashed** (never plaintext).

**Observability (first-class):** metrics = redirect QPS, cache hit ratio (alert if
<90%), redirect p99, create error rate, replica lag; structured logs with request-id;
tracing across gateway→service→DB.

---

## 8. Tradeoffs stated

| Tradeoff | Choice | Why |
|---|---|---|
| **Availability vs Consistency (CAP)** | Reads AP, allocation CP | Redirects must never fail; minting a duplicate code must never happen. Split the two paths. |
| **Strong vs Eventual consistency** | Eventual for read visibility | Replica lag on "just created" is acceptable; buys read scale + availability. |
| **SQL vs NoSQL** | SQL (Postgres) now | `PRIMARY KEY` gives the uniqueness invariant free; single primary handles write QPS for years. Cost: explicit sharding later vs native-sharding NoSQL. |
| **Normalize vs Denormalize** | Denormalized single table | Point-lookup by PK; no joins on the hot path. |
| **Read-through vs Write-through cache** | Read-through (cache-aside) | 95% of new links are never clicked; writing them all to cache wastes RAM. |
| **Stateful vs Stateless** | Stateless services | Free horizontal scale; only shared state is the once-per-1M KGS lease. |
| **Sync vs Async** | Redirect sync, analytics async | Keep the hot path a single cache lookup; Kafka absorbs analytics so it can never slow a redirect. |
| **301 vs 302** | 301 default, 302 when analytics/expiry matter | 301 is CDN/browser-cacheable (less load); 302 keeps traffic hitting us when we need every click or the target may change. |
| **Hash-code vs counter-code** | Counter/KGS | Collisions structurally impossible; no read-before-write. Cost: a shared ID source (mitigated by range-leasing). |
| **Vertical vs Horizontal** | Horizontal (stateless + replicas), vertical the DB primary until sharding | Cheapest scale for a read-heavy workload. |

**No free lunch, restated:** this is a read-heavy, latency-tolerant, availability-first
system, so we bought availability + read scale with eventual read consistency and a
cache/CDN/replica stack — and we *refused* to spend consistency where it protects the
core invariant (unique codes), keeping allocation strongly consistent.

---

## Checklist coverage
requirements ✓ · capacity ✓ · APIs ✓ · high-level design ✓ · data design ✓ ·
scalability ✓ · reliability ✓ · availability (4-nines target) ✓ · performance (p99
budgets) ✓ · security (URL validation, rate limit, auth) ✓ · observability ✓ · cost
(storage/cache sizing) ✓ · migration (shard-later plan) ✓. Every SPOF replicated or
degraded-through ✓ · every retry idempotent (idempotency-key + PK) ✓ · async consumer
idempotent (click events keyed by code+timestamp) ✓.

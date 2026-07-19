# Order Service Resilience Design

Goal: one slow/down external provider (PSP, email, KYC) must not hang the request or fail the order. Resilience is layered — timeout → retry → breaker → fallback per dependency, plus idempotency so retries are safe.

## Inputs (stated before designing)

| Input | Value |
|---|---|
| Failure modes | transient network blip; provider slow (latency spike); provider down (5xx / connection refused); provider returns 4xx (bad request) |
| Availability target | Order-accept path **99.95%** (~4.4 h/yr). Order acceptance must not inherit each provider's uptime. |
| RTO / RPO | Order data RPO = 0 (never lose an accepted order → persist before calling providers). RTO ≤ 5 min (stateless service, restart clean). |
| Consistency | Order + payment = **CP** (never double-charge, error out over serve-stale). Email = **AP** (best-effort). KYC = CP-ish but async-tolerant. |
| Trust boundary | We call the providers (outbound). We control our own retries/breakers; providers may rate-limit us. |

Key design move: **the order is accepted and persisted FIRST (status `PENDING`), then providers are called.** Providers being down degrades the order's *progress*, not the *acceptance*. This is what buys graceful degradation.

## Dependency criticality (drives fallback)

| Provider | Blocks order accept? | On outage → |
|---|---|---|
| Payment PSP | Yes (money) — but call is **async after accept** | Order stays `PAYMENT_PENDING`, retried via outbox; user told "confirming payment" |
| KYC vendor | Only if policy requires pre-auth | **Degrade**: accept as `KYC_PENDING`, allow order, gate fulfillment on KYC later |
| Email | No | **Degrade**: enqueue to outbox, never block; drop after N failures (log only) |

## Failure-mode → pattern table

| Failure | PSP | Email | KYC |
|---|---|---|---|
| Network blip (transient) | timeout + retry(exp+jitter) | timeout + retry via outbox | timeout + retry(exp+jitter) |
| Provider slow | timeout (fail fast) | timeout, async anyway | timeout |
| Provider down | circuit breaker → outbox retry | breaker → outbox, degrade | breaker → accept as KYC_PENDING |
| 4xx (bad request) | **no retry**, fail order line | no retry, drop | no retry, mark KYC_REJECTED |
| Our node crashes mid-call | idempotency key + outbox replay | outbox replay | idempotency key replay |

## Per-call config (concrete)

All three calls run on a **bounded HTTP client** — this is the enforcing mechanism against hung threads. Example (Resilience4j + a connection-pooled client; equivalents in Polly/.NET, `tenacity`+`pybreaker`/Python):

```yaml
# connect timeout small (fail fast on down host), read timeout per-provider SLA
http.pool.maxConnectionsPerRoute: 20      # bulkhead: PSP can't starve KYC's pool
http.pool.connectTimeoutMs: 1000

resilience4j:
  timelimiter:
    psp:   { timeoutDuration: 3s,  cancelRunningFuture: true }
    kyc:   { timeoutDuration: 2s,  cancelRunningFuture: true }
    email: { timeoutDuration: 2s,  cancelRunningFuture: true }   # async, generous is fine
  retry:
    psp:   { maxAttempts: 3, waitDuration: 200ms, enableExponentialBackoff: true, exponentialBackoffMultiplier: 2, enableRandomizedWait: true, retryExceptions: [IOException, Http5xx, TimeoutException], ignoreExceptions: [Http4xx] }
    kyc:   { maxAttempts: 3, waitDuration: 200ms, enableExponentialBackoff: true, exponentialBackoffMultiplier: 2, enableRandomizedWait: true, ignoreExceptions: [Http4xx] }
    email: { maxAttempts: 5, waitDuration: 1s,   enableExponentialBackoff: true, exponentialBackoffMultiplier: 2, enableRandomizedWait: true }   # driven by outbox, not request thread
  circuitbreaker:
    default: &cb
      slidingWindowType: COUNT_BASED
      slidingWindowSize: 20
      minimumNumberOfCalls: 10
      failureRateThreshold: 50          # % → OPEN
      slowCallDurationThreshold: 2s
      slowCallRateThreshold: 80         # % slow calls also trips
      waitDurationInOpenState: 30s      # then → HALF_OPEN
      permittedNumberOfCallsInHalfOpenState: 3
      automaticTransitionFromOpenToHalfOpenEnabled: true
    psp: *cb
    kyc: *cb
    email: *cb
  bulkhead:                             # cap in-flight per provider, isolate pools
    psp:   { maxConcurrentCalls: 20 }
    kyc:   { maxConcurrentCalls: 20 }
    email: { maxConcurrentCalls: 10 }
```

Retry backoff formula (exp + jitter, the default for a shared dependency):
`delay(n) = random(0, min(maxDelay, base * 2^n))`, base=200ms (PSP/KYC) / 1s (email), maxDelay=5s.

**Retry rule (hard):** retry only on `5xx / IOException / timeout`; never on `4xx` (retrying a bad request wastes budget and can double-submit). Every retried call carries an idempotency key (below), so a retry after an ambiguous timeout is safe.

Total worst-case in-request latency is bounded: PSP is **not** called inline (outbox). KYC inline worst case = 2s × 3 attempts + jitter ≈ **~7s cap**, and the breaker short-circuits to instant `KYC_PENDING` once open. Request never hangs unbounded.

## Idempotency (the enforcer, not the vocabulary)

Three write paths need it (top-6 cases: order mgmt, payment, messaging). Enforcement is a DB constraint, not hope.

**1. Order creation** — client supplies `Idempotency-Key` header (UUID) on `POST /orders`.

```sql
CREATE TABLE orders (
  id            UUID PRIMARY KEY,
  idem_key      TEXT NOT NULL,
  status        TEXT NOT NULL,          -- state machine below
  amount_minor  BIGINT NOT NULL,        -- integer minor units (paise/cents), NEVER float
  currency      CHAR(3) NOT NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT uq_order_idem UNIQUE (idem_key)      -- <-- makes duplicate order impossible
);
```
Retried `POST /orders` with the same key hits `uq_order_idem` → return the existing order (200), not a second order.

**2. PSP charge** — idempotency key sent to the PSP itself (Stripe/Adyen `Idempotency-Key`), derived deterministically as `charge:{order_id}` so a replay from the outbox produces the same charge, never a double-charge. Locally deduped too:

```sql
CREATE TABLE psp_charges (
  order_id   UUID PRIMARY KEY REFERENCES orders(id),   -- one charge per order (enforcer)
  psp_ref    TEXT,
  status     TEXT NOT NULL,           -- REQUESTED | SUCCEEDED | FAILED
  UNIQUE (order_id)
);
```
The `PRIMARY KEY (order_id)` guarantees at most one charge row per order regardless of how many times the outbox retries.

**3. Transactional outbox** (drives PSP + email + KYC callbacks asynchronously). Message insert shares the same DB transaction as the order insert → no lost side effects, at-least-once delivery. Consumers dedupe on `message_id`.

```sql
CREATE TABLE outbox (
  id           BIGSERIAL PRIMARY KEY,
  message_id   UUID NOT NULL UNIQUE,   -- consumer dedupe key
  aggregate_id UUID NOT NULL,          -- order id
  type         TEXT NOT NULL,          -- PSP_CHARGE | SEND_EMAIL | KYC_CHECK
  payload      JSONB NOT NULL,
  status       TEXT NOT NULL DEFAULT 'PENDING',  -- PENDING | SENT | DEAD
  attempts     INT  NOT NULL DEFAULT 0,
  next_attempt TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT ck_dead CHECK (attempts <= 10)
);
```
A relay worker polls `WHERE status='PENDING' AND next_attempt<=now()`, applies the same per-provider breaker/retry, sets `next_attempt` by exp backoff, and moves to `DEAD` after 10 attempts (email → give up + alert; PSP → page on-call, order held). `SELECT ... FOR UPDATE SKIP LOCKED` lets multiple relay workers run without double-sending.

## Order state machine (explicit transitions)

```
PENDING ──accept──▶ CONFIRMED ──▶ FULFILLED
   │                    ▲
   │                    │ (payment ok AND kyc ok)
   ├─ payment ─▶ PAYMENT_PENDING ─ok─▶ (contributes to CONFIRMED)
   │                    └─fail(4xx/dead)─▶ FAILED
   └─ kyc ─────▶ KYC_PENDING ─pass─▶ (contributes to CONFIRMED)
                        └─reject─▶ FAILED
```
Invariant (checked by a reconciliation job every 5 min): every `CONFIRMED` order has `psp_charges.status='SUCCEEDED'` AND kyc passed; every order `PENDING` > 30 min with a `DEAD` PSP outbox row is moved to `FAILED` and the customer notified. No order sits stuck silently.

## Graceful degradation per dependency (the payoff)

- **PSP down** → order accepted as `PAYMENT_PENDING` immediately (breaker open = don't even try inline). Outbox retries when breaker half-opens. User sees "order received, confirming payment." Availability of *accept* is decoupled from PSP uptime.
- **KYC down** → accept as `KYC_PENDING`, fulfillment gated on later KYC (async). Configurable policy flag `kyc.blockOnOutage=false` (default) vs `true` for regulated regions — that flag is the single knob.
- **Email down** → outbox absorbs it; request never waits on email at all. After 10 dead attempts, log + drop (email is AP, non-critical).

## Failover / HA / detection

- Service is **stateless** (state in Postgres) → run ≥2 replicas behind a load balancer, `/health` (liveness) + `/ready` (checks DB) endpoints. LB removes an unready pod automatically = automatic failover, no SPoF. Push heartbeat via k8s `livenessProbe` (period 10s, failureThreshold 3 → ~30s to kill+restart; threshold high enough to avoid flapping on a GC pause).
- DB: **Primary-Secondary** (default redundancy model) with synchronous replica → RPO≈0 for accepted orders; auto-failover via Patroni/managed RDS.
- DR strategy: **Warm Standby** (meets RTO ≤ min, RPO ≈ seconds) — cheaper than hot-site, sufficient since accept path tolerates brief blips. Failover drill quarterly (untested DR = hypothesis).

## No distributed lock needed
Idempotency (unique constraints + `order_id` PK on charges) + single-writer-per-order via the outbox already give exactly-once effect. A lock would only serialize and cap throughput. (Would add one only if we introduced shared-inventory decrement contention — not in scope here.)

## Checklist coverage
Timeout every call ✅ · retry 5xx-only exp+jitter capped ✅ · every retried write keyed/constrained ✅ · breaker per provider + bulkhead pools ✅ · degradation path per dependency ✅ · nines target 99.95% + Primary-Secondary + Warm Standby ✅ · automatic LB failover ✅ · heartbeat tuned (3×10s) ✅ · no lock (justified) ✅ · RTO/RPO set, DR drilled ✅.

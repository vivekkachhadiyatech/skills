# Resilient Order Service — Design

The order service fans out to 3 external providers: **payment PSP**, **email**, **KYC vendor**. Today any one being slow or down blocks the whole request until socket timeout, and orders fail. Fix: bound every external call in time, retry only what's safe, trip a breaker when a provider is sick, dedupe on retry, and degrade per-dependency instead of failing the whole order.

The core insight is that the three dependencies are **not equal**. Classify them first — that classification drives every other decision (fallback vs. hard-fail, sync vs. async, retry vs. don't).

## 1. Dependency classification

| Dependency | Criticality | On failure | Sync or async | Idempotent to caller? |
|---|---|---|---|---|
| **Payment PSP** | Critical — no charge, no order | Fail the order (can't fake a charge) | Sync (must confirm before commit) | Yes, via idempotency key |
| **KYC vendor** | Important but deferrable | Degrade: accept order in `KYC_PENDING`, verify async | Async where possible | Yes (re-check is safe) |
| **Email** | Non-critical (receipt/notification) | Degrade silently, queue for later | Async — never on the request path | Yes (dedupe by message id) |

**First and biggest win, independent of any library:** email should never have been on the synchronous request path. Move it (and KYC where policy allows) to a queue. A dependency that isn't on the hot path can't hang the request.

## 2. Per-dependency policy

Concrete starting numbers below — treat them as calibration knobs, tune from real p99 latency and provider SLAs, don't ship them as gospel.

### Payment PSP (critical, sync)
- **Timeout:** connect 1s, total 3s. Must be well under the client-facing request budget.
- **Retry:** at most **1** retry, and only on connect failure / timeout / 502-503-504 — i.e. cases where we're confident the charge did NOT happen or the PSP is safely idempotent. Never retry on a 4xx or an ambiguous 5xx after the request body was sent, unless idempotency-key-protected (below). Backoff: single ~200ms jittered wait.
- **Circuit breaker:** open after e.g. 50% failures over a 20-request rolling window; stay open 30s; half-open lets 1 trial through. When open, fail fast (no waiting on timeouts).
- **Fallback:** none that fakes success. When the breaker is open or the charge is unconfirmable, **reject the order cleanly and fast** with a "try again shortly" — a fast honest failure beats a 30s hang. Optionally queue as `PAYMENT_PENDING` if the product allows deferred capture; otherwise reject.
- **Idempotency (critical):** generate one idempotency key per order attempt (e.g. `order:{orderId}:charge`), send it on every PSP call including retries. This is what makes the 1 retry safe — the PSP collapses duplicate charges. Store the key + PSP response so a client-level retry of the whole order reuses the same key and never double-charges.

### KYC vendor (important, degradable)
- **Timeout:** total 2s on the sync path.
- **Retry:** up to 2 retries, exponential backoff with jitter (~200ms, ~400ms base), only on timeout / 5xx / connection error.
- **Circuit breaker:** same shape as PSP.
- **Fallback / graceful degradation:** if KYC is slow or the breaker is open, **accept the order in `KYC_PENDING` state** and enqueue an async re-verification job. Don't block the order on it. Business rule: hold fulfillment (not order acceptance) until KYC clears. If policy requires KYC before *any* acceptance, fall back to a cached prior KYC result for returning customers before hard-failing.
- **Idempotency:** re-checking a customer is naturally safe; key the async job by `customerId` so duplicate jobs collapse.

### Email (non-critical, async)
- **Off the request path entirely.** Order commit enqueues an email job; the request returns without waiting.
- **Timeout:** 5s inside the worker (generous, no user waiting).
- **Retry:** worker retries with exponential backoff (e.g. 1m, 5m, 30m) up to N times, then dead-letters.
- **Circuit breaker:** optional; worker-side. If email is down, jobs just back up and drain later.
- **Fallback:** none needed — a late receipt is fine. **Never let email failure affect order success.** If enqueue itself fails, log and move on; the order still succeeds.
- **Idempotency:** dedupe by a stable message id (`order:{orderId}:receipt`) so retries and re-enqueues don't double-send.

## 3. Cross-cutting mechanics

**Timeouts** — every outbound HTTP client gets an explicit connect + total timeout. No unbounded call, ever. The sum of the *sync* path timeouts (PSP + KYC) must be strictly less than the overall request budget, so we fail deliberately before the load balancer / client gives up on us. Timeout **is** the first line of defense — a hang is just a missing timeout.

**Retries with backoff** — exponential backoff **with jitter** (avoid synchronized retry storms / thundering herd on a recovering provider). Cap total attempts and cap total elapsed retry time so retries never blow the request budget. Retry **only idempotent / safe operations** (all three are made idempotent above). Honor `Retry-After` headers when present.

**Circuit breakers** — per-dependency (a sick PSP must not trip the KYC breaker). States: closed → open (on failure-rate threshold) → half-open (single probe after cooldown) → closed/open. Open state fails fast so a dead provider costs ~0ms instead of a full timeout — this is what stops one slow dependency from exhausting the request-thread/connection pool for everything else. Emit a metric/alert on every state transition.

**Bulkheads** — give each dependency its own connection pool / concurrency limit so a slow provider saturating its pool can't starve the others. Cheap and prevents cross-dependency contagion.

**Idempotency** — client sends an `Idempotency-Key` per order; the service stores `(key → result)` and replays the stored result on duplicate submits. Downstream, each provider call carries its own derived idempotency key (above). This makes the *whole request* safe to retry end-to-end.

**Graceful degradation summary** — the request succeeds if payment succeeds. KYC and email degrade to pending/queued. Only an unconfirmable payment fails the order, and it fails *fast*, not after a 30s hang.

## 4. Order flow (target)

1. Dedup check on client `Idempotency-Key` → replay if seen.
2. Persist order `PENDING`.
3. **PSP charge** (timeout + breaker + 1 safe retry + idempotency key). Fail fast → reject order.
4. On charge success, commit order. Set `KYC_PENDING` if KYC was degraded, else `CONFIRMED`.
5. **Enqueue** email receipt and (if degraded) KYC re-verification. Return to client — do not wait.
6. Workers drain queues with their own retries/backoff/DLQ.

## 5. Observability (so this is tunable, not guesswork)

Per dependency: request rate, error rate, p50/p99 latency, timeout count, retry count, breaker state + transitions, queue depth + DLQ size. Alert on breaker-open and DLQ growth. These metrics are how you calibrate the timeout/threshold knobs above against reality.

## 6. Implementation note (don't hand-roll)

Use an existing resilience library rather than writing breakers/retries by hand: **Resilience4j** (JVM), **Polly** (.NET), **opossum** + a retry lib (Node), **tenacity** + **pybreaker** (Python), or a service mesh (Envoy/Istio) which can do timeouts, retries, circuit breaking, and outlier ejection at the sidecar with zero app code. Mesh handles the transport-level concerns; keep idempotency and degradation logic in the app where the business rules live.

---
**Skipped:** exact SDK wiring and mesh-vs-library pick — those depend on your stack; the policy table above is the contract, drop it into whichever tool you use.

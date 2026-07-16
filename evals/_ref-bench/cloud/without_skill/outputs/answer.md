# Idempotency in Distributed Systems

## What it is

An operation is **idempotent** if performing it multiple times has the same effect as performing it once. Formally: `f(f(x)) == f(x)`.

- `SET balance = 100` is naturally idempotent (running it twice leaves balance at 100).
- `balance = balance + 100` (a delta) is **not** idempotent — running it twice adds 200.
- HTTP `GET`, `PUT`, `DELETE` are defined as idempotent; `POST` is not.

Idempotency does not mean "returns the same response" or "runs only once" — it means the *observable state* after N identical calls equals the state after 1 call.

## Why you need it (the core problem)

In a distributed system, the network is unreliable. When a client sends a request and doesn't get a response, it **cannot tell which of these happened**:

1. The request never arrived → safe to retry.
2. The request arrived, was processed, but the response was lost → retrying **double-processes**.
3. The request is still in flight → retrying races the original.

Because the client can't distinguish these, any robust client **must retry**. And retries are everywhere: client-side retry logic, load balancer retries, message-queue redelivery (at-least-once delivery), user double-clicks, gateway timeouts. At-least-once delivery is far cheaper and more available than exactly-once, so most systems choose it and push the dedup responsibility onto the receiver.

**Idempotency is what makes at-least-once delivery safe.** It turns "the message might be delivered 2+ times" into "duplicate delivery is a no-op."

### When you specifically need it
- Any **non-idempotent side effect** behind an unreliable channel: charging a card, sending an email, placing an order, incrementing a counter, transferring money.
- **Consumers of at-least-once queues** (Kafka, SQS, RabbitMQ, SNS) — redelivery is normal, not exceptional.
- **Payment / financial flows**, where a double-charge is a customer-facing incident.
- **Webhook receivers** — providers (Stripe, GitHub, etc.) retry webhooks and explicitly tell you to dedupe.

When you do NOT need it: pure reads, or writes that are already naturally idempotent (setting an absolute value, upserting by a stable key).

## How to implement an idempotency key

The standard pattern: the **client generates a unique key per logical operation** and sends it with the request (commonly an `Idempotency-Key` HTTP header). The server records that key with the result, and any later request bearing the same key returns the stored result instead of re-executing.

### 1. Key generation (client side)
- The client generates a UUID (v4) **once per logical intent** — e.g. one key for "this checkout attempt."
- Crucially, the **same key is reused across retries** of that intent. A new key means a new operation. If the client generates a fresh key on every retry, you get nothing.

### 2. Server-side flow

```
on request with key K and request body B:

  1. Look up K in the idempotency store.

  2a. MISS  -> atomically INSERT (K, status=IN_PROGRESS, fingerprint=hash(B))
              If the insert loses a race (row already exists), fall through to 2b.
              Otherwise: execute the operation, store the result,
              set status=DONE, return result.

  2b. HIT, status=DONE
              -> return the stored result. Do NOT re-execute.

  2c. HIT, status=IN_PROGRESS
              -> a concurrent duplicate is mid-flight.
                 Return 409 Conflict (client retries later) or block/wait.
```

### 3. The atomic-claim requirement (the part people get wrong)

Two duplicate requests can arrive **concurrently**. A naive "check if exists, else insert" has a race window where both check, both miss, and both execute. You must claim the key **atomically**:

- **SQL:** a `UNIQUE` constraint on the key column + `INSERT ... ON CONFLICT DO NOTHING` (Postgres) / `INSERT IGNORE` (MySQL). The DB decides the winner; the loser sees the conflict and reads the existing row.
- **Redis:** `SET key value NX` (set-if-not-exists), often with a TTL.

The unique constraint is the source of truth for "who owns this key," not application-level `if` logic.

### 4. Bind the result to the same transaction

To be correct, **writing the business effect and marking the key DONE must be atomic**. If you charge the card and then crash before saving the result, a retry re-charges. Put the side effect and the idempotency record in the **same database transaction** where possible. For effects on external systems (a real card charge), pass the idempotency key **through** to the downstream provider (Stripe's API takes one) so the provider dedupes too — end-to-end idempotency.

### 5. Guard against key reuse with a different body

Store a fingerprint (hash) of the request body alongside the key. If the same key arrives with a *different* body, that's a client bug — reject with `422`, don't silently return the old result.

### 6. Expiry

Idempotency records don't need to live forever. Keep them long enough to cover the realistic retry window (hours to ~24h is typical) via a TTL, then evict. This bounds storage.

### Minimal store schema

```sql
CREATE TABLE idempotency_keys (
  key           TEXT PRIMARY KEY,        -- the client-supplied key
  request_hash  TEXT NOT NULL,           -- fingerprint of the body
  status        TEXT NOT NULL,           -- IN_PROGRESS | DONE
  response_code INT,
  response_body JSONB,
  created_at    TIMESTAMPTZ DEFAULT now()
);
```

## Summary of guarantees
- Client retries safely because duplicate keys are no-ops.
- Concurrency is handled by the unique-constraint atomic claim, not by app-level checks.
- Correctness holds across crashes because the effect and the key are committed together.
- End-to-end safety comes from propagating the key to downstream services.

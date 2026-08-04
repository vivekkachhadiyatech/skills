# Idempotency in Distributed Systems

## What it is

Idempotency is the property that an operation can be applied multiple times without changing the result beyond the first application. Retry it, replay it, run it twice — the system ends in the same state as if it ran once. Essential wherever operations may be retried or executed more than once.

## When you need it

Idempotency is the enabler for safe retries, at-least-once messaging (competing consumers), and hot-hot redundancy — any place a request can be delivered or processed more than once. Top use cases:

1. **RESTful API requests** — use idempotent methods (PUT, DELETE) so retries don't duplicate effects.
2. **Payment processing** — retries and network issues must not double-charge.
3. **Order management** — resubmission yields one order, no duplicate inventory deduction.
4. **Database operations** — reapplying a transaction doesn't change state further.
5. **User account management** — retried registration doesn't create duplicate accounts; a repeated password-reset yields a single reset.
6. **Distributed systems & messaging** — reprocessing a queued message doesn't duplicate side effects.

Rule of thumb: any endpoint behind a retrying gateway needs it, and you should only retry operations that are idempotent (or guarded by an idempotency key).

## How to implement an idempotency key

Two approaches:

- **Natural idempotency** — design the operation so repetition is a no-op: set-to-value instead of increment, upsert instead of insert. Preferred when possible.
- **Idempotency key** — a client-supplied token deduplicated at the server. The pattern:
  1. Client generates a unique key (e.g. a UUID) per logical operation and sends it (commonly an `Idempotency-Key` header).
  2. Server, before doing work, records the key (atomically — a unique constraint or `INSERT ... ON CONFLICT`). Store it alongside the operation's result/status.
  3. If the key is new, perform the operation and persist the result against the key.
  4. If the key already exists, skip the work and return the stored result of the first execution.
  5. Retries reuse the same key, so a duplicate request returns the original outcome instead of repeating the side effect.

Do the record-and-check atomically so two concurrent retries can't both slip through, and set a retention/TTL on stored keys.

## Related patterns

Idempotency underpins safe retries (exponential backoff with jitter), sagas (compensating actions must be idempotent since events may be reprocessed), event sourcing (consumers must be idempotent because events may be replayed), and declarative IaC (describe end state, reconcile — inherently idempotent). Prefer idempotency or single-writer partitioning over distributed locks, which serialize and cap throughput.

*Source: ByteByteGo — Top 6 cases of leveraging idempotency (https://assets.bytebytego.com/diagrams/0377-top-6-cases-of-leveraging-idempotency.png)*

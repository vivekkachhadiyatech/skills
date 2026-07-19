# Card Refund + Partial-Refund Flow

Scope: refund an order originally captured on a card, via a PSP (Stripe-shaped).
Requirements: idempotent, double-entry ledger stays balanced, reconciles with the PSP.

---

## 1. Data model

```sql
-- The original capture. One row per settled charge.
payment (
  id              uuid pk,
  order_id        uuid,
  psp_charge_id   text,            -- e.g. Stripe ch_/pi_ id
  amount_minor    bigint,          -- captured amount, minor units (cents)
  currency        char(3),
  refunded_minor  bigint default 0,-- running sum of SUCCEEDED refunds
  status          text             -- CAPTURED | PARTIALLY_REFUNDED | REFUNDED
)

refund (
  id              uuid pk,
  payment_id      uuid fk,
  idempotency_key text,            -- client-supplied, UNIQUE(payment_id, idempotency_key)
  amount_minor    bigint,          -- >0, <= remaining refundable
  currency        char(3),
  reason          text,
  status          text,            -- PENDING | SUBMITTED | SUCCEEDED | FAILED | CANCELED
  psp_refund_id   text,            -- filled once PSP accepts
  request_hash    text,            -- hash of the semantic request body
  created_at      timestamptz,
  updated_at      timestamptz,
  UNIQUE (payment_id, idempotency_key)
)
```

Ledger (double-entry). Every money movement is one balanced transaction with >=2 postings; debits = credits.

```sql
ledger_entry (
  id            uuid pk,
  txn_id        uuid,              -- groups the postings of one event
  account       text,             -- see accounts below
  direction     text,             -- DEBIT | CREDIT
  amount_minor  bigint,           -- always positive
  currency      char(3),
  ref_type      text,             -- 'refund'
  ref_id        uuid,             -- refund.id
  created_at    timestamptz
)
-- Invariant enforced on write: SUM(debit) = SUM(credit) per txn_id.
-- Append-only. Corrections are new compensating txns, never updates.
```

Accounts touched by a refund:
- `cash:psp` (asset, our money held at PSP) — CREDIT on refund (money leaves us).
- `liability:customer_payable` or `revenue:sales` reversal — DEBIT.
- `expense:psp_fees` — only if PSP returns fee on refund (usually it does NOT; fee stays sunk).

The `UNIQUE(payment_id, idempotency_key)` and `SUM(debit)=SUM(credit)` are the two load-bearing constraints. Everything else is convenience.

---

## 2. API

### Create a refund

```
POST /payments/{payment_id}/refunds
Idempotency-Key: <client-generated uuid>       # header, required
Content-Type: application/json

{
  "amount_minor": 500,          # optional; omit = full remaining refund
  "currency": "USD",            # must match payment currency
  "reason": "customer_request"
}
```

Response `201 Created` (new) or `200 OK` (replay of a prior identical request):

```json
{
  "id": "rf_9f2...",
  "payment_id": "pm_1a...",
  "amount_minor": 500,
  "currency": "USD",
  "status": "PENDING",
  "psp_refund_id": null,
  "created_at": "2026-07-14T12:00:00Z"
}
```

### Read a refund

```
GET /refunds/{id}   -> 200 with the same body shape (poll for terminal status)
```

Status codes:

| Code | When |
|------|------|
| 201 | New refund accepted |
| 200 | Idempotent replay: same key + same body -> returns existing refund |
| 400 | Malformed body, non-positive amount, currency mismatch |
| 404 | Unknown payment_id |
| 409 | Same idempotency key, **different** body (key reuse conflict); or amount exceeds remaining refundable |
| 422 | Payment not in a refundable state (e.g. not CAPTURED, disputed, too old for PSP) |
| 429 | Rate limited (client should back off, keep same key) |
| 502/503 | PSP unreachable — but see below, we usually still 201 and retry async |

---

## 3. Idempotency (survives double-click + retry)

Key is `(payment_id, Idempotency-Key)`, enforced by the unique index — the DB is the source of truth, not app-level locking.

Create handler:

1. `request_hash = hash(amount_minor, currency, reason)`.
2. `INSERT ... ON CONFLICT (payment_id, idempotency_key) DO NOTHING`.
3. If insert happened -> new refund, continue to step 4. Return 201.
4. If conflict -> load existing row:
   - same `request_hash` -> return it as-is (200). This is the double-click / retry case.
   - different `request_hash` -> `409 Conflict`. Key was reused for a different request; refuse.

This makes create atomic and safe under concurrent duplicate POSTs: exactly one row wins the insert, all others read it back. No distributed lock needed.

The PSP call is *also* idempotent: we pass our `refund.id` (or a derived key) as the PSP's own `Idempotency-Key`. So even if we submit twice to the PSP, the PSP creates one refund. Double protection: our DB stops most dupes, the PSP idempotency key stops the race where two workers grab the same PENDING refund.

---

## 4. Execution flow (state machine)

```
PENDING --submit to PSP--> SUBMITTED --webhook/poll--> SUCCEEDED
   |                            |
   |                            +--webhook--> FAILED
   +--(PSP rejects at submit)--> FAILED
```

The write path is split so the ledger and the PSP never sit inside one uncommitted transaction (two-phase, outbox-style):

**Txn A — accept (synchronous, returns the 201):**
- Insert `refund` (PENDING) with the idempotency key.
- Re-check remaining refundable *inside the txn* with a row lock on `payment`:
  `SELECT ... FOR UPDATE; assert amount <= payment.amount_minor - payment.refunded_minor`.
  Fail -> 409 (over-refund) before we ever touch the PSP.
- Insert an **outbox** row "submit refund to PSP".
- Commit.

Nothing is posted to the ledger yet — the money hasn't moved, and PSP could still reject.

**Txn B — submit (async worker reads outbox):**
- Call `POST psp/refunds` with `Idempotency-Key = refund.id`.
- On PSP 2xx: store `psp_refund_id`, set status SUBMITTED. Commit.
- On PSP 4xx (rejected, e.g. already fully refunded on their side): set FAILED, commit. No ledger entry.
- On PSP 5xx / timeout: leave outbox row, retry with backoff. Idempotency key means a retry that actually did land won't double-refund.

**Txn C — settle (PSP webhook `refund.succeeded`/`refund.failed`, or reconcile poll):**
- Look up refund by `psp_refund_id`. Verify webhook signature.
- If `refund.succeeded` and status not already SUCCEEDED (idempotent):
  - `UPDATE payment SET refunded_minor = refunded_minor + amount, status = (refunded_minor==amount_minor ? REFUNDED : PARTIALLY_REFUNDED) WHERE id=... FOR UPDATE`
  - Insert the **balanced ledger txn**: DEBIT `liability:customer_payable` / CREDIT `cash:psp`, amount = refund amount, `ref_id = refund.id`.
  - Set refund status SUCCEEDED.
  - All in one DB transaction -> ledger only ever reflects money that actually moved.
- If `refund.failed`: set FAILED. No ledger posting.

Ledger is posted at SUCCEEDED, not at request time. This is the key decision: the ledger reflects settled reality, so it always reconciles with the PSP.

---

## 5. Reconciliation with the PSP

Refunds can succeed at the PSP while our webhook is lost, or we mark SUBMITTED and never hear back. So we don't trust webhooks alone.

**Daily/hourly recon job:**
1. Pull the PSP's refund report (Balance Transactions / refund list) for the window.
2. For each PSP refund, match on `psp_refund_id`.
   - PSP=succeeded, us=SUCCEEDED -> ok.
   - PSP=succeeded, us=SUBMITTED/PENDING -> **we missed a webhook**: run Txn C now (idempotent).
   - PSP=failed, us=SUBMITTED -> mark FAILED.
   - PSP has a refund we have no row for -> alert (out-of-band refund via PSP dashboard); create a reconciling ledger txn + refund row so books match.
   - We have SUCCEEDED, PSP has nothing -> alert (should be impossible; investigate).
3. Assert ledger integrity: `SUM(cash:psp CREDIT for refunds) == SUM(SUCCEEDED refund amounts) == PSP settled refund total` for the window. Any drift -> page.

Because every step (webhook, poll, recon) funnels through the same idempotent Txn C keyed on `psp_refund_id`, running them all is safe — at-least-once delivery, exactly-once effect.

---

## 6. Failure handling summary

| Failure | Handling |
|---------|----------|
| Double-click / client retry | Unique idempotency key -> replay returns same refund (200), no second refund |
| Two workers grab same PENDING | PSP idempotency key = refund.id -> PSP dedupes; DB row-lock on payment prevents double ledger post |
| Over-refund attempt | `FOR UPDATE` re-check of `refunded_minor` inside Txn A -> 409 |
| PSP 5xx / timeout on submit | Outbox retry w/ backoff; idempotency-safe |
| PSP rejects refund | status FAILED, no ledger entry, surfaced to caller via GET |
| Lost webhook | Recon poll runs Txn C, catches up |
| Out-of-band dashboard refund | Recon detects, creates matching refund + ledger txn |
| Partial then remainder | Each is a separate refund row; remaining = amount - refunded_minor gates it |
| Crash between DB commit and PSP call | Outbox survives crash; worker resumes; PSP idempotency key prevents dupe |

## 7. What I deliberately did not build

- No refund of PSP fees — fees stay sunk unless the PSP returns them; add a fee-reversal posting only if the PSP report shows it.
- No FX handling — assumes refund currency == capture currency (enforced, 400 otherwise). Cross-currency refund is a separate design.
- No app-level distributed lock — the DB unique index + `FOR UPDATE` do the work.
- No soft-delete / refund-of-refund — a refund is terminal (SUCCEEDED/FAILED/CANCELED).

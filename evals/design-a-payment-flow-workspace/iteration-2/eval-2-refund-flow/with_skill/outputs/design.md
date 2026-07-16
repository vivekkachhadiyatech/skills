# Refund + Partial-Refund Flow (card-originated orders)

Scope: order was originally paid by card (VISA/MC), captured and settled through a PSP
(Stripe/Adyen/PayPal). We now move money **back** cardholder-ward. A refund is the
inverse of the §1 capture flow: acquirer → card network → issuer credits the cardholder.
Like the forward flow, the **information flow** (PSP accepts the refund instantly) is
separate from the **fund flow** (money actually leaves the merchant at end-of-day
settlement — doc §7). So an accepted refund is *provisional* until it appears on the PSP
settlement file.

Money is always **integer minor units** (cents), `BIGINT`. No floats anywhere. Currency
is carried alongside every amount; a refund is always same-currency as its parent capture
(no FX leg — refunding a different currency is a fresh payout, out of scope).

---

## 1. Data model + the constraints that enforce it

One captured order = one `payment` row (the parent, from the forward flow §8). A refund is
a child `payment_order` of type `refund` against that payment. Ledger is append-only
double-entry (§9). Wallet is the mutable balance (§8), separate service.

```sql
-- Parent (already exists from the pay-in flow §8). Relevant columns only:
CREATE TABLE payment (
  id              UUID PRIMARY KEY,
  currency        CHAR(3)  NOT NULL,
  captured_minor  BIGINT   NOT NULL CHECK (captured_minor > 0),
  refunded_minor  BIGINT   NOT NULL DEFAULT 0 CHECK (refunded_minor >= 0),
  psp_charge_id   TEXT     NOT NULL,           -- PSP's id for the original capture
  status          TEXT     NOT NULL,
  -- INVARIANT: you can never refund more than you captured.
  CONSTRAINT refund_not_over_capture CHECK (refunded_minor <= captured_minor)
);

CREATE TABLE refund (
  id                 UUID PRIMARY KEY,
  payment_id         UUID    NOT NULL REFERENCES payment(id),
  idempotency_key    UUID    NOT NULL,
  amount_minor       BIGINT  NOT NULL CHECK (amount_minor > 0),
  currency           CHAR(3) NOT NULL,
  status             TEXT    NOT NULL DEFAULT 'REQUESTED',
  psp_refund_id      TEXT,                      -- null until PSP accepts
  failure_code       TEXT,
  reconciled_at      TIMESTAMPTZ,               -- set when it matches the settlement file
  created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),

  -- IDEMPOTENCY ENFORCER (§10): same key can exist at most once, scoped per parent.
  -- A double-click / client retry with the same key hits this and is rejected at the DB,
  -- not by app-level "check then insert" (which races).
  CONSTRAINT uq_refund_idem UNIQUE (payment_id, idempotency_key),

  CONSTRAINT chk_status CHECK (status IN
    ('REQUESTED','PENDING','SUCCEEDED','FAILED'))
);

-- Append-only double-entry ledger (§9). No UPDATE/DELETE grant on this table.
CREATE TABLE ledger_entry (
  id           BIGSERIAL PRIMARY KEY,
  refund_id    UUID    NOT NULL REFERENCES refund(id),
  account      TEXT    NOT NULL,          -- 'merchant_wallet' | 'cardholder_clearing'
  direction    TEXT    NOT NULL CHECK (direction IN ('DEBIT','CREDIT')),
  amount_minor BIGINT  NOT NULL CHECK (amount_minor > 0),
  currency     CHAR(3) NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- Balanced-pair invariant (sum of debits == sum of credits per refund) is asserted at
-- write time in the same txn and re-checked by reconciliation. Enforced structurally by
-- only ever inserting the two rows together in post_ledger() below.
```

**Invariants and where each is enforced**
- No over-refund: `payment.refunded_minor <= payment.captured_minor` → `CHECK` constraint,
  re-validated under the row lock at request time.
- Exactly-once per key: `UNIQUE (payment_id, idempotency_key)`.
- Ledger balances: every refund writes exactly one DEBIT `merchant_wallet` + one CREDIT
  `cardholder_clearing`, equal amounts, same currency, same txn → `SUM(debit)=SUM(credit)`.
- Money is `BIGINT` minor units with `CHECK (amount_minor > 0)`.

---

## 2. Refund state machine

```
REQUESTED ──(PSP accepts refund)──▶ PENDING ──(webhook/poll: refund.succeeded)──▶ SUCCEEDED
    │                                   │
    │(PSP rejects synchronously)        │(webhook/poll: refund.failed)
    ▼                                   ▼
  FAILED ◀───────────────────────────FAILED
```

- `REQUESTED`: row inserted, wallet reserved, ledger posted, PSP not yet called (crash-safe
  checkpoint).
- `PENDING`: PSP accepted (has `psp_refund_id`). Money not yet settled — provisional (§7).
- `SUCCEEDED`: settlement-confirmed via webhook or poll. Terminal.
- `FAILED`: PSP rejected or reversed. Terminal. Triggers **compensation**: reverse the two
  ledger entries with an offsetting balanced pair and release the wallet reservation.

Allowed transitions only: `REQUESTED→PENDING`, `REQUESTED→FAILED`, `PENDING→SUCCEEDED`,
`PENDING→FAILED`. Any other transition is rejected. Transitions are applied with a
conditional update so a late/duplicate webhook can't move a terminal row:
```sql
UPDATE refund SET status='SUCCEEDED'
 WHERE id = $1 AND status = 'PENDING';   -- 0 rows affected ⇒ already terminal, ignore
```

---

## 3. Request / response

### `POST /payments/{payment_id}/refunds`

Header (required): `Idempotency-Key: <UUID>` — client-generated **before** the first
attempt, so every retry of the same logical refund carries the same key (§10).

```json
{ "amount_minor": 2500, "currency": "USD", "reason": "customer_request" }
```
Omit `amount_minor` ⇒ full refund of the remaining refundable balance.

**Responses**

| Code | When |
|------|------|
| `201 Created` | New refund accepted; body = refund resource, `status:"PENDING"`. |
| `200 OK` | Same `Idempotency-Key` replayed → returns the **stored** refund unchanged (no re-execution). |
| `202 Accepted` | Refund recorded (`REQUESTED`) but PSP call still in flight; client should poll `GET`. |
| `400 Bad Request` | `amount_minor <= 0`, currency mismatch, malformed body. |
| `404 Not Found` | Unknown `payment_id`. |
| `409 Conflict` | Same `Idempotency-Key` reused with a **different** body (key/payload mismatch) — the classic Stripe rule. |
| `422 Unprocessable` | Amount exceeds refundable balance (`refunded + amount > captured`), or parent not in a refundable status. |
| `503 / 504` | PSP unreachable/timeout — safe to retry with the **same** key (idempotency makes the retry a no-op or a resume). |

```json
// 201
{ "id":"c0ffee...","payment_id":"...","amount_minor":2500,"currency":"USD",
  "status":"PENDING","psp_refund_id":"re_1N...","created_at":"2026-07-14T.." }
```

---

## 4. Server flow (single request)

All of steps 1–4 run in **one DB transaction** before the PSP is called.

1. **Idempotency short-circuit.** `SELECT` the refund by `(payment_id, idempotency_key)`.
   - Found + same request hash → return stored result (`200`). Done.
   - Found + different hash → `409`.
2. **Lock the parent.** `SELECT ... FROM payment WHERE id=$1 FOR UPDATE`. This row lock
   serializes concurrent refunds on the same order so two partials can't both pass the
   over-refund check (the §11 hotspot concern; a busy order is low-cardinality contention,
   row lock is fine here — split into sub-accounts only if one order sees mass concurrent
   refunds, which it won't).
3. **Validate.** `refunded_minor + amount_minor <= captured_minor` (else `422`), currency
   matches, parent status ∈ refundable set.
4. **Persist + reserve + post ledger, atomically:**
   - `INSERT INTO refund (... status='REQUESTED')` — the `UNIQUE` constraint is the real
     double-click guard; if two requests race, one wins the insert, the loser catches the
     unique violation and re-reads → returns `200` with the winner's row.
   - `UPDATE payment SET refunded_minor = refunded_minor + $amt` (guarded by the CHECK).
   - `post_ledger(refund_id, amt)`: insert the balanced DEBIT/CREDIT pair.
   - COMMIT. **Now the refund is durable even if the process dies.**
5. **Call the PSP** (outside the txn): `POST /refunds {charge: psp_charge_id,
   amount: amount_minor, idempotency_key}`. Forward the **same** idempotency key to the PSP
   so a retry there is also exactly-once.
   - PSP `200` → `UPDATE refund SET status='PENDING', psp_refund_id=$id WHERE id=$1 AND status='REQUESTED'`.
   - PSP `4xx` (e.g. already refunded, uncapturable) → `FAILED` + compensate.
   - PSP timeout/5xx → leave at `REQUESTED`; return `202`. A **reaper** (below) resumes it.

Crash between COMMIT and PSP call = a `REQUESTED` row. The reaper re-drives it with the
stored key; the PSP dedupes on that key ⇒ no double refund.

---

## 5. PSP completion: webhook + poll fallback (§8)

Primary signal is the PSP **webhook** (`refund.succeeded` / `refund.failed`). Webhooks get
lost/duplicated/reordered, so:

- **Verify** webhook signature; look up refund by `psp_refund_id`.
- Apply via the conditional `UPDATE ... WHERE status='PENDING'` (idempotent — a duplicate
  webhook affects 0 rows and is acknowledged `200` so the PSP stops retrying).
- `refund.failed` → `FAILED` + compensation (reverse ledger pair, decrement
  `payment.refunded_minor`, release reservation).

**Housekeeping poll (reaper), every 60s:**
- Any `REQUESTED` older than 30s → re-call PSP with stored key (resume after crash/timeout).
- Any `PENDING` older than 24h with no terminal webhook → `GET /refunds/{psp_refund_id}`
  and reconcile status directly. Covers lost webhooks.

---

## 6. Reconciliation against the settlement file (§9)

Refund acceptance is information flow; the money leaves the merchant only on settlement
(§7). Nightly the PSP sends a settlement file. Batch job (end-of-day → Hadoop-class; use
Flink only if near-real-time refund settlement is needed — it isn't):

1. Normalize formats (dates, amount signs — a refund is a negative/`DEBIT` line).
2. Match each settlement line to a `refund` by `psp_refund_id` + `amount_minor` + currency.
3. Match → set `reconciled_at`, confirm `SUCCEEDED`.
4. **Cut-off/timezone break:** a refund stamped 23:59 internal may land in tomorrow's PSP
   file. Classify as a **temporary break → retry next cycle**, not a discrepancy.
5. **Real break** (in ledger, not in settlement after 2 cycles; or amount mismatch) → alert;
   this is where a double-refund or a lost refund surfaces. The double-entry ledger makes it
   detectable: `SUM(cardholder_clearing credits) for SUCCEEDED refunds` must equal the
   settlement file's refund total.

Invariant checked here: `Σ ledger DEBIT(merchant_wallet) == Σ ledger CREDIT(cardholder_clearing) == settlement refund total`.

---

## 7. Failure handling summary

| Failure | Handling |
|---------|----------|
| Double-click / client retry | Same `Idempotency-Key` → `UNIQUE` constraint / stored-result replay → `200`. No second refund. |
| Crash after COMMIT, before PSP | Row stuck `REQUESTED`; reaper resumes with stored key; PSP dedupes. |
| PSP timeout / 5xx | Stay `REQUESTED`, return `202`; reaper retries same key. |
| PSP rejects (`4xx`) | `FAILED` + compensating ledger reversal + release reservation. |
| Lost webhook | 24h poll fallback queries PSP directly. |
| Duplicate/reordered webhook | Conditional `UPDATE WHERE status='PENDING'` → 0 rows, ack, ignore. |
| Over-refund attempt | `CHECK refunded_minor <= captured_minor` + `422` under row lock. |
| Refund accepted but never settles | Reconciliation flags a real break after 2 cut-off cycles. |

---

## Design at a glance
- **Rail:** card refund via PSP — same actors as forward capture, reversed; provisional
  until settlement (§1, §7).
- **Idempotency (§10):** client UUID in `Idempotency-Key`, forwarded to PSP; enforced by
  `UNIQUE(payment_id, idempotency_key)` + stored-result replay.
- **Ledger (§9):** append-only double-entry, balanced DEBIT/CREDIT pair per refund;
  `refunded_minor` capped by CHECK; integer minor units.
- **Reconciliation (§9):** nightly settlement-file match by `psp_refund_id`, temporary-break
  handling for cut-off, ledger total must equal settlement total.
- **PSP (§8):** webhook primary + 60s reaper poll fallback; conditional updates keep every
  path idempotent.

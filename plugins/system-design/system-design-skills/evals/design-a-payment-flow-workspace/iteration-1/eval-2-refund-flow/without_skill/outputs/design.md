# Refund & Partial-Refund Flow (Card Orders)

Design for refunding orders originally paid by card. Goals: **idempotent** (survives double-clicks / client retries), **ledger-consistent** (double-entry), **reconciled with the PSP** (Stripe-style assumed).

---

## 1. Model

### Entities

```
payment        (id, order_id, psp_charge_id, amount_captured, currency, status)
refund         (id, payment_id, idempotency_key UNIQUE, amount, currency,
                status, psp_refund_id, reason, created_at, updated_at)
ledger_entry   (id, refund_id, account, direction, amount, currency, created_at)
```

`refund.status` state machine:

```
requested → pending → succeeded
                    ↘ failed
```

- **requested**: row written, ledger reserved, not yet sent to PSP.
- **pending**: PSP accepted, awaiting async settlement (some rails settle async).
- **succeeded / failed**: terminal, confirmed by PSP (sync response or webhook).

### Invariants (enforced in DB)

1. `SUM(succeeded + pending + requested refunds for a payment).amount <= payment.amount_captured` — enforced with a `CHECK` via a guarded `UPDATE ... WHERE remaining >= :amount`, not app-side math.
2. `refund.idempotency_key` is `UNIQUE` — the whole idempotency guarantee rides on this one constraint.
3. Currency of refund == currency of payment. No FX on refunds.

---

## 2. Idempotency

Two layers, both keyed on a **client-supplied idempotency key** (UUID in header):

1. **Our API**: `Idempotency-Key` header is stored in `refund.idempotency_key UNIQUE`. First request inserts; any retry with the same key hits the unique constraint and we return the *existing* refund's current state (same body, same status code as a fresh `200`). Double-click, network retry, and client re-send all collapse to one refund row.
2. **The PSP**: we pass the *same* key (or a deterministic derivative) as Stripe's `Idempotency-Key` on the `POST /refunds` call. So even if our process crashes after DB commit but before/ during the PSP call, the retry re-sends and Stripe dedupes on its side too — we never create two PSP refunds.

Key rule: **DB row is created and committed BEFORE the PSP call.** The row is the source of truth; the PSP call is a side effect we can safely retry.

---

## 3. API

### Request

```
POST /payments/{payment_id}/refunds
Idempotency-Key: 550e8400-e29b-41d4-a716-446655440000   (required)
Content-Type: application/json

{
  "amount": 1250,          // minor units (cents). Omit => full remaining refund.
  "currency": "USD",       // must equal payment currency
  "reason": "requested_by_customer"
}
```

- Partial refund = specify `amount`. Full refund = omit `amount` (server computes remaining).
- `amount` in minor units to avoid float. Integer only.

### Response — 201 Created (new) / 200 OK (idempotent replay)

```json
{
  "refund_id": "rf_01H...",
  "payment_id": "pay_01H...",
  "status": "pending",
  "amount": 1250,
  "currency": "USD",
  "psp_refund_id": "re_3Q...",   // null until PSP accepts
  "created_at": "2026-07-14T10:00:00Z"
}
```

### Status codes

| Code | When |
|------|------|
| `201 Created` | New refund accepted (status `pending` or `succeeded`). |
| `200 OK` | Idempotent replay — same key seen before; returns current state. |
| `400 Bad Request` | Missing `Idempotency-Key`, bad currency, non-integer/negative amount. |
| `404 Not Found` | Unknown `payment_id`. |
| `409 Conflict` | Same idempotency key reused with a *different* body (amount/reason mismatch). Also: payment not in a refundable state. |
| `422 Unprocessable` | `amount` exceeds remaining refundable balance. |
| `502 Bad Gateway` | PSP unreachable/5xx *after* our row is committed → status stays `requested`, safe to retry same key. |

### Read

```
GET /refunds/{refund_id}   -> 200 with the object above
```

---

## 4. Happy path (sequence)

```
Client                API                       DB                    PSP
  │  POST + key         │                        │                     │
  │────────────────────>│                        │                     │
  │                     │ BEGIN                   │                     │
  │                     │ INSERT refund(key)  ────>│ (UNIQUE guards dup) │
  │                     │ UPDATE remaining    ────>│ (guarded, >= amt)   │
  │                     │ INSERT ledger x2    ────>│ (double-entry)      │
  │                     │ COMMIT                  │                     │
  │  201 pending  <─────│                        │                     │
  │                     │ POST /refunds (key) ─────────────────────────>│
  │                     │ re_... accepted     <─────────────────────────│
  │                     │ UPDATE refund SET psp_refund_id, status=pending
  │  (webhook later) ...│  refund.updated → status=succeeded            │
```

Note the **201 is returned right after COMMIT**, before the PSP round-trip completes, so double-clicks are already deduped. The PSP call happens synchronously after (or via an outbox worker — see §7).

---

## 5. Double-entry ledger

Every refund writes a balanced pair (debits == credits). Refunding money we owe back to the customer:

```
Refund of 1250 USD:
  DR  revenue / sales          1250     (we give back recognized revenue)
  CR  cash / psp_clearing      1250     (money leaves our clearing account)
```

On confirmed settlement from PSP webhook, a second pair moves it out of `psp_clearing` into settled:

```
  DR  psp_clearing             1250
  CR  bank / settlement        1250
```

Rules:
- Ledger entries are **append-only, immutable**. A `failed` refund is corrected by a *reversing* pair, never a delete.
- The refund row + both ledger legs are written in **one DB transaction**. Either all land or none do. No partial ledger.
- Ledger writes happen in the *same* transaction that decrements the payment's remaining refundable balance, so we can never double-refund past the captured amount even under concurrency (guarded `UPDATE`).

---

## 6. Failure handling

| Failure | Handling |
|---------|----------|
| **Double-click / client retry** | Same `Idempotency-Key` → unique constraint → return existing row (`200`). No second refund, no second ledger pair. |
| **Different body, same key** | `409 Conflict`. Client bug; don't silently overwrite. |
| **Crash after COMMIT, before PSP call** | Row is in `requested`. Outbox/reconciliation worker (§7) picks it up and sends to PSP with the stored key. PSP dedupes. |
| **PSP returns 5xx / timeout** | Row stays `requested`. Return `502`. Retry (worker or client, same key) is safe. |
| **PSP returns 4xx (e.g. already refunded, charge disputed)** | Mark `failed`, write **reversing ledger pair** to release the reserved balance, surface reason. |
| **PSP async settlement fails (webhook `refund.failed`)** | Move `pending → failed`, write reversing ledger pair. |
| **Over-refund attempt** | Guarded `UPDATE ... WHERE remaining >= :amount` affects 0 rows → roll back → `422`. Concurrency-safe by construction. |
| **Duplicate PSP webhook** | Webhook handler is idempotent: keyed on `psp_refund_id` + event id; second delivery is a no-op. |

---

## 7. Reconciliation with PSP

Two mechanisms, belt and suspenders:

1. **Webhooks (near-real-time)**: subscribe to `refund.updated` / `refund.failed`. Verify signature. Map `psp_refund_id → refund`, advance state machine, write settlement ledger pair. Idempotent on event id.

2. **Daily sweep (source of truth)**: pull the PSP's refund report (or list `/refunds` since last cursor) and reconcile against our `refund` table:
   - Refunds `requested` in our DB with **no** PSP record → the PSP call never landed → re-send (outbox) or fail after N attempts.
   - Refunds `pending` in our DB, `succeeded` at PSP → we missed a webhook → advance state, write settlement pair.
   - Refunds at PSP with **no** DB row → alert (out-of-band refund via PSP dashboard); back-fill a refund + ledger pair so books match.
   - Amount/currency mismatches → alert, never auto-correct money.

**Outbox pattern** (recommended over inline PSP call): the transaction in §4 also writes an `outbox` row. A worker sends `requested` refunds to the PSP and advances to `pending`. This makes crash-after-commit automatically recoverable and keeps the API fast. `ponytail: if traffic is low, the inline call + daily sweep is enough — add the outbox worker when you actually see stuck-requested rows.`

---

## 8. What this buys you

- **No double refunds**: one `UNIQUE` key does the work end-to-end (our API + PSP).
- **No over-refunds**: guarded `UPDATE` on remaining balance, DB-enforced, concurrency-safe.
- **Books always balance**: refund row + double-entry pair in one transaction; corrections are reversing entries, never deletes.
- **Self-healing**: daily sweep catches any refund the webhook path missed, in either direction.

## 9. Deliberately skipped (add when needed)

- Multi-currency / FX on refunds — refunds always match capture currency. Add when you support cross-currency settlement.
- Approval workflow / refund limits per agent — add when fraud/ops require it.
- Partial-capture edge cases beyond `remaining` tracking — the guarded balance covers the common case.

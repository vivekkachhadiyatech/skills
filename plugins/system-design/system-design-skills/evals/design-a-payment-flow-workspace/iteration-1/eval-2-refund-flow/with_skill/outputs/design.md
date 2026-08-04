# Refund + Partial-Refund Flow (Card-Originated Orders)

## 1. Rail + why

The original order was paid by **card** (§1). A refund rides the **same card rail
in reverse**: we don't move money ourselves, we instruct the **PSP** (Stripe/Adyen/
PayPal, §8) to refund the original capture back to the cardholder's issuing bank.

- **Geography/acceptance:** card is global; refund must go to the *same* card that
  paid, so the rail is fixed by the original charge — no rail choice to make.
- **Speed reality (§1):** just as the original capture/settlement moves money at
  **end-of-day in batches**, a refund is **not instant**. The PSP accepts the
  refund request in real time (info flow) but the money settles back to the
  cardholder days later via the nightly settlement cycle (fund flow). We model the
  refund as `pending → succeeded/failed`, never "done" at request time.
- **This is a pay-out, not a pay-in (§7):** refund = money leaving the merchant
  back to the payer. Recording the request does not move funds; clearing/settlement
  moves reserves end-of-day. Balances are provisional until the settlement file
  confirms (§7, §9).

Full vs partial refund is the *same* flow — a partial refund just carries an
`amount` less than the remaining refundable balance. Multiple partials against one
order are allowed until the cumulative refunded amount reaches the captured amount.

## 2. Actors & steps — info flow vs settlement

Actors (§1, §8): Client/Agent → Refund Service → Payment Executor → **PSP** → Card
Network → Issuing bank → Cardholder. Ledger and Wallet are internal side services
(§8).

**Info flow (real-time, at request):**
1. Client `POST /refunds` with an idempotency key and the target `payment_order_id`.
2. Refund Service validates: order exists, was **captured** (not just authorized —
   you can only refund settled money, §1), and `amount ≤ remaining_refundable`.
3. Refund Service creates a `refund` row (`status=pending`) + a **pending
   double-entry ledger pair** (§9) inside one DB transaction, keyed by the
   idempotency key.
4. Payment Executor (§8) calls the PSP `POST /refunds` with **its own PSP-scoped
   idempotency key** derived from our `refund_id` (so our retries to the PSP are
   also exactly-once, §10).
5. PSP accepts → returns `psp_refund_id`, `status=pending`. We store it, return
   `201/200` to the client.

**Settlement flow (end-of-day, real money — §1, §7):**
6. PSP **webhook** `refund.succeeded` / `refund.failed` flips our refund status and
   posts the **final ledger entries** (§8 primary completion signal).
7. **Housekeeping poll** re-queries the PSP for any refund stuck `pending` past a
   threshold, in case the webhook was lost (§8 fallback).
8. Nightly **settlement file** from the PSP is reconciled against our ledger; the
   refund's fund movement (reserve → cardholder) only truly lands here (§7, §9).

Auth-vs-settled discipline (§1): a captured charge can still fail its own
settlement, and a refund can fail at the PSP even after we accepted it — so
"we returned 201" ≠ "customer got money back." Only the webhook + settlement-file
match closes the loop.

## 3. Idempotency — exactly-once (§10)

Exactly-once = at-least-once (client retries) **AND** at-most-once (idempotency
key). Both halves, or double-clicks double-refund.

- Client generates a **UUID idempotency key before the first attempt** (Stripe/
  PayPal convention, §10) and sends it in the header on every retry:
  `Idempotency-Key: <uuid>`.
- Key is scoped **per refund request** (§10 "scope per payment order"), stored as a
  `UNIQUE` column on the `refund` table.
- Server: on a **new** key → create refund, call PSP, persist `key → result`.
  On a **repeat** key → return the **stored result** (same `refund_id`, same status
  code), do **not** call the PSP again. This is the double-refund guard.
- Second-level guard the key can't cover — a client that legitimately wants a
  *second distinct* partial refund sends a *new* key, so we also enforce
  `sum(refunds where status != failed) ≤ captured_amount` under a **row lock on the
  order's refundable balance** (see §6 hotspot note). This stops over-refunding even
  across different keys.
- Downstream: our call to the PSP uses a **deterministic PSP idempotency key**
  (`refund_id`), so our own retries to the PSP are exactly-once too.
- Expiry: keys retained 24–72h (well past the client-retry window), then GC'd (§10).

### Request

```
POST /v1/refunds
Idempotency-Key: 9f1c2e7a-...-uuid        # client-generated, required
Content-Type: application/json

{
  "payment_order_id": "po_abc123",         # the captured order to refund
  "amount": 4200,                          # minor units (cents); omit = full remaining refund
  "currency": "USD",                       # must equal original; no FX on card refunds
  "reason": "customer_request"
}
```

### Response — new refund accepted

```
201 Created
{
  "refund_id": "rf_001",
  "payment_order_id": "po_abc123",
  "amount": 4200,
  "currency": "USD",
  "status": "pending",                     # NOT "succeeded" — settles end-of-day
  "psp_refund_id": "re_psp_888",
  "remaining_refundable": 800,
  "created_at": "2026-07-14T10:00:00Z"
}
```

### Response — idempotent replay (same key)

```
200 OK                                     # replay of an accepted request
{ ...identical body to the original response, current status... }
```

## 4. Status codes & failure handling

| Situation | Code | Behavior |
|---|---|---|
| New refund accepted | `201 Created` | PSP called, `status=pending` |
| Replay of same idempotency key (same params) | `200 OK` | Stored result returned, PSP **not** re-called |
| Same key, **different** params (amount/order mismatch) | `409 Conflict` | Key reuse with different body is a client bug; reject |
| Amount > remaining refundable | `422 Unprocessable Entity` | `{"error":"exceeds_refundable","remaining_refundable":800}` |
| Order not found / not captured (only authorized) | `422` | Can't refund unsettled funds (§1) |
| Missing/empty `Idempotency-Key` | `400 Bad Request` | Key is mandatory at this trust boundary |
| Refund request in flight for same key (concurrent double-click) | `409 Conflict` + `Retry-After` | Row lock held; client retries and gets the stored result |
| PSP transient error / timeout | `502` / `504` | Our record stays `pending`; **housekeeping poll** reconciles. Client may safely retry with the **same** key |
| PSP hard-declines refund | `201` then async `refund.failed` webhook | We accepted; status flips to `failed`, ledger pending pair reversed |
| Idempotency store / DB down | `503` | Fail closed — never call PSP without a persisted key (that's how you double-refund) |

Key rule: **never call the PSP before the idempotency key + pending ledger pair are
committed.** If we crash after PSP call but before persisting, the retry (same key)
finds no stored result and re-calls — safe only because our PSP-side key
(`refund_id`) is deterministic and the PSP dedupes it.

## 5. Ledger — double-entry (§9)

Ledger is **append-only / immutable** and separate from the **wallet** (balances)
(§8). Every refund is a **balanced debit + credit** (§9). Original $200 charge was
`buyer debit 200 / seller(merchant) credit 200`. A $42 refund reverses proportionally:

**On refund accepted (pending):**
```
merchant_revenue   DEBIT   4200      (merchant gives money back)
refund_clearing    CREDIT  4200      (owed to cardholder, not yet settled)
```
**On PSP `refund.succeeded` webhook (settled):**
```
refund_clearing    DEBIT   4200
cardholder_payable CREDIT  4200      (fund actually left toward issuer)
```
**On `refund.failed`:** post the exact **reversing** entries of the pending pair, so
the net ledger effect is zero. Never delete rows — the ledger is immutable (§8/§9).

The `refund_clearing` account is the **provisional bucket** that embodies "info flow
happened, fund flow hasn't" (§7). It must net to zero once the settlement file
confirms. Wallet balance (merchant available funds) is decremented via the wallet
service, distinct from the ledger (§8).

## 6. Reconciliation against the PSP settlement file (§9)

Because info flow and fund flow are async, reconciliation is **mandatory, first-
class** (§7, §9). Nightly:

1. Ingest PSP **settlement file** (its record of refunds paid out that cycle) (§8).
2. **Normalize** formats before matching — dates (`2022/01/01` vs `Jan 1, 2022`),
   amount units, IDs (§9).
3. Match each internal refund ledger entry ↔ settlement-file line on
   `psp_refund_id` + amount. Three-way agreement target: our `refund` record, the
   PSP transaction record, and the ledger double-entry (§9).
4. **Batch (Hadoop-style) end-of-day** is fine here — refund settlement is inherently
   next-day; no need for streaming/Flink (§9).
5. **Cut-off / timezone breaks (§9):** a refund we stamped `23:59:55` may land in the
   PSP's *next* day file. Classify as a **temporary break → retry against tomorrow's
   file**; do **not** flag as a real discrepancy. Only a break that survives N cycles
   becomes a true exception for manual review.
6. Any refund still `pending` with no settlement line after the expected window →
   escalate (money may be stuck at PSP).

Housekeeping poll (§8) covers lost webhooks between settlement cycles; the settlement
file is the source of truth that everything inside the boundary must match (§8).

## 7. Hotspot note (§11) — conditional

A single high-volume merchant/order refunded en masse (e.g. a recalled Prime-Day
product) makes its **refundable-balance row a hotspot** — the row lock in §3
serializes refunds and bottlenecks (§11). If that load materializes:
- **Split the refundable balance into sub-accounts** (§11) — lock one shard per
  refund, sum shards for the true remaining-refundable figure. Preferred: keeps
  balances durable and accurate under load.
- Cache-first (§11) only if throughput beats consistency needs — pair with the
  reconciliation above. Rate-limit is the blunt backstop only.

Default (single row lock) is correct until a hotspot is measured — don't shard
speculatively.

## 8. Not applicable

- **FX (§15):** card refunds return to the *same card in the original currency*, so
  no FX leg. If a cross-currency refund is ever needed, record **both legs + the
  rate** (§15) — out of scope here.
- **Rail selection:** fixed by the original charge (card), so no rail decision.

## Checklist coverage
- [x] Rail = card-reverse, real settlement timing (end-of-day, pending not instant) (§1,§7)
- [x] Captured-vs-authorized modeled; only settled funds refundable (§1)
- [x] Client-UUID idempotency key in header + server key→result store (§10)
- [x] Immutable double-entry ledger separate from wallet, with reversing entries (§8,§9)
- [x] Reconciliation vs settlement file with temporary-break handling (§9)
- [x] Refund = pay-out info/fund flow split (§7)
- [x] PSP webhook + housekeeping poll fallback (§8)
- [x] Hotspot strategy noted, conditional (§11)
- [x] FX N/A justified (§15)

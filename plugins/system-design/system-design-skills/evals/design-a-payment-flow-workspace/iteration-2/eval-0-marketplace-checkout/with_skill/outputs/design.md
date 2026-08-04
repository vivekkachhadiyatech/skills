# Marketplace Checkout Payment Flow — Design

Buyer pays by card at checkout. We hold funds, then pay out to the seller minus a platform fee.
Grounded in `knowledge/payment-and-fintech.md` §1,2,7,8,9,10,11.

## Inputs (fixed for this design)
- **Payer/payee geography:** card-present-online buyer → seller, both domestic, single currency (no FX; see "Out of scope").
- **Direction:** both — **pay-in** (buyer → us) and **pay-out** (us → seller) are two separate flows (§7).
- **Latency:** authorization real-time; money to seller is deferred (card settles end-of-day, payout after that).
- **Balances:** we hold balances (wallet + ledger); the card money itself lives at the PSP until settlement.
- **Retry surface:** mobile/web clients on flaky networks → idempotency is mandatory (§10).

## 1. Rail: Card via a PSP (§1, §2)
**Why card:** broad acceptance, buyer-present online, global. Cost: not our lever here — the merchant discount fee stack (§2) is interchange (~$1.75/$100 to issuer) + acquiring markup (~$0.25) + network assessment (VISA 0.11% + $0.0195/swipe). We ride an external PSP (Stripe/Adyen/PayPal), so the PSP owns acquiring; **our margin lever is our platform fee, layered on top of the PSP fee**, not the interchange.

**Non-negotiable consequence of the card rail (§1):** authorization freezes funds in real time, but money actually moves at **end-of-day capture + settlement**. Authorization success ≠ money received. The ledger models **frozen/authorized** funds separately from **captured** and from **settled**.

## 2. Actors & steps — info flow vs fund flow (§1, §7, §8)

**Internal decomposition (§8):** one checkout = one **payment event** → one or more **payment orders** (one per seller). Payment Service → Payment Executor (per order) → external PSP. Wallet (balances) and Ledger (immutable double-entry) are separate services, each with its own DB. This gives per-order idempotency and partial success (one seller can fail while others succeed).

```
Buyer app ──POST /checkout──▶ Payment Service ──┬─▶ Payment Executor(order) ─▶ PSP ─▶ Card network ─▶ Issuer
                                                 ├─▶ Wallet Service (balances)
                                                 └─▶ Ledger Service (append-only double-entry)
                          ◀── webhook / settlement file ── PSP  (Inside | Outside boundary)
```

### In-flow (real-time, information)
1. Buyer submits checkout. Payment Service writes the **event** + **orders** (status `PENDING`), amounts in **integer minor units** (cents).
2. Payment Executor calls PSP to **authorize** each order's card charge. Issuer freezes funds (§1).
3. Auth result → order `AUTHORIZED`. Buyer sees "confirmed". **No real money has moved yet** — funds are frozen, not captured.
4. **Capture** (immediately for instant-fulfilment marketplaces, or on ship). PSP submits capture; order → `CAPTURED`.

### Fund flow (end-of-day, real money) (§1, §7)
5. PSP batches captures; card network does **clearing** (netting who owes whom), issuer transfers to acquirer, acquirer to PSP — end-of-day. Balances are **provisional until settlement**.
6. PSP sends us the **nightly settlement file**. Order → `SETTLED` only when it appears matched in that file. This is the only point money is real to us.
7. **Pay-out** (§7, separate flow): after settlement, we instruct the PSP to pay the seller `captured_amount − platform_fee`. Payout is recorded at both banks but **money moves at the next settlement cycle**, not instantly. Order gets a linked `Payout` row: `PAYOUT_PENDING → PAYOUT_PAID`.

## 3. State machines (explicit)

**PaymentOrder**
```
PENDING ──auth ok──▶ AUTHORIZED ──capture ok──▶ CAPTURED ──settlement match──▶ SETTLED ──payout─▶ (Payout FSM)
   │                     │                          │
   ├─auth fail─▶ FAILED  ├─void─▶ VOIDED            └─refund─▶ REFUNDED
   └─timeout──▶ PENDING (retried, same idempotency key)
```
Allowed transitions ONLY as drawn. Any other transition is rejected. Enforced by conditional update (below), never a blind `UPDATE status=`.

**Payout** (created after SETTLED)
```
PAYOUT_PENDING ──psp payout ok──▶ PAYOUT_PAID
       └──psp payout fail──▶ PAYOUT_FAILED ──retry──▶ PAYOUT_PENDING
```

**Every transition is a conditional update — this is the enforcer, not the diagram:**
```sql
UPDATE payment_order
   SET status = 'CAPTURED'
 WHERE id = :id AND status = 'AUTHORIZED';   -- 0 rows updated => illegal transition, abort
```

## 4. No double-charge on client retry — exactly-once (§10)
Exactly-once = at-least-once (client retries on timeout) AND at-most-once (idempotency). Both halves required; retry without idempotency double-charges.

- **Client generates a UUID `idempotency-key` BEFORE the first attempt** and sends it in the header on every retry: `Idempotency-Key: <uuid>`. Scope = **per payment order** (§8, §10).
- **Enforcer = a DB unique constraint on the key, not app-level "if exists" logic** (which races):
```sql
CREATE TABLE idempotency (
  key           uuid PRIMARY KEY,           -- UNIQUE is the guard
  order_id      uuid NOT NULL,
  request_hash  text NOT NULL,              -- reject same key + different body
  status_code   int,                        -- stored result
  response_body jsonb,
  created_at    timestamptz NOT NULL DEFAULT now()
);
```
- First request: `INSERT ... ON CONFLICT (key) DO NOTHING`. If **1 row inserted** → we own it, call the PSP (passing the same key downstream so the PSP is idempotent too), then persist `status_code`/`response_body`. If **0 rows** → key already seen:
  - result already stored → return it verbatim (**HTTP 200/201**, the original code).
  - still in flight (no stored result yet) → **HTTP 409 Conflict**, client retries later.
  - same key, different `request_hash` → **HTTP 422 Unprocessable Entity** (key reused for a different charge).
- **Invariant:** at most one PSP authorization per idempotency key, guaranteed by `PRIMARY KEY(key)`. Key TTL: 24h (covers realistic retry windows; expiry cleans the table).

## 5. Ledger + reconciliation (§8, §9)
**Ledger = double-entry, append-only, immutable (§9).** Money in **integer minor units** (cents), never floats. Every event writes a **balanced set of rows**:

Buyer pays $200.00 for a $200 order, our fee $10.00:
```
entry_id  account            debit(cents)  credit(cents)
E1        buyer_receivable        20000
E1        seller_payable                       19000
E1        platform_fee_revenue                  1000
```
**Invariant, checked on every write:** `SUM(debit) = SUM(credit)` per `entry_id`. Enforced by a `CHECK`/trigger on the entry, plus a DB constraint that ledger rows are insert-only (no `UPDATE`/`DELETE` grant on the table). Wallet balances (mutable) are a **separate** service derived from the ledger — never the source of truth.

**Reconciliation (first-class subsystem, not an afterthought — §9):** nightly, match internal ledger/wallet against the PSP **settlement file** across the Inside/Outside boundary.
- **Normalize** formats first (dates `2022/01/01` vs `Jan 1, 2022`, amounts to cents) in a transform layer.
- **Batch (Hadoop-style)** end-of-day is fine here; switch to **streaming (Flink)** only if near-real-time recon is needed.
- **Cut-off/timezone breaks:** a record stamped `23:59:55` internally may be `00:00:30` next-day at the PSP. Classify as a **temporary break → re-run against the next day's file**; clear if matched. Do **not** flag as a real discrepancy.
- Only unmatched-after-retry rows become real breaks → alert + manual review. A settled-in-ledger-but-absent-in-file (or vice-versa) is the signal we exist to catch.

## 6. External PSP callbacks / webhooks (§8, §12)
Primary completion signal = **PSP webhook** flips order state (as in scan-to-pay §12, where the gateway marks paid and notifies both parties). Webhooks are lossy and can be replayed, so:
- **Verify signature** on every webhook (PSP HMAC). Bad signature → **HTTP 401**, drop.
- **Idempotent handler:** dedupe on PSP `event_id` via `INSERT ... ON CONFLICT DO NOTHING` on a `webhook_event(event_id PRIMARY KEY)` table. Replays are no-ops.
- Apply the state change with the **conditional update** from §3 (webhooks can arrive out of order; a `captured` webhook after we already saw `settled` is a 0-row no-op, not a regression).
- Respond **HTTP 200** fast to stop PSP retries; do heavy work async.
- **Fallback = housekeeping poll (§8):** a job periodically queries PSP status for orders stuck `PENDING`/`AUTHORIZED` past a threshold (e.g. 15 min), since a webhook can be lost. Everything is still reconciled against the nightly settlement file — webhook and poll are convenience; the settlement file is truth.

## 7. Hotspot accounts (§11)
A single seller balance row under a promotion becomes a write hotspot — the default **row lock** on that balance serializes writes and bottlenecks (§11). If/when a seller melts under load:
- **Preferred: split the balance into sub-accounts** (shard the seller's balance row N ways; each write locks one shard, true balance = `SUM(shards)`). Best for durable, accurate balances under load.
- **Cache-first** absorbs updates in memory, persists async — trades consistency for throughput; pair with reconciliation.
- **Rate-limit** is the blunt backstop, not the primary strategy.
- ponytail: don't shard preemptively — single row lock is fine until a specific seller is measurably hot. Add sub-accounts when that seller's write contention shows up.

## Out of scope (deliberate)
- **FX:** single-currency assumption. If sellers get paid in another currency, add an FX step (§15): record both legs + the rate, settle from a pre-funded funding pool. Not built until multi-currency is real.
- **ACH/UPI payout rail:** payout goes through the same PSP. Revisit only if we move money out of the PSP directly.

## Checklist (skill)
- [x] Rail chosen (card via PSP) with real settlement timing acknowledged.
- [x] Frozen/authorized vs captured vs settled modeled separately.
- [x] Idempotency: client UUID in header + `PRIMARY KEY(key)` store, per order.
- [x] Immutable double-entry ledger (debits==credits, cents) separate from wallet.
- [x] Reconciliation vs settlement file with temporary-break handling.
- [x] Pay-in and pay-out as separate info/fund flows.
- [x] Webhook (signed, dedup'd, conditional-update) + housekeeping poll fallback.
- [x] Hotspot strategy noted (sub-accounts), deferred until measured.
- [x] FX flagged out of scope with the upgrade path.

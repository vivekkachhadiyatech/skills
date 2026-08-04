# Marketplace Checkout Payment Flow — Design

Buyer pays by card; funds later paid out to the seller minus our platform fee. This is a
hand-to-the-team design grounded in the payment reference (§ = payment-and-fintech.md).

## Inputs (assumed — confirm before build)
- Buyer and seller both domestic, single currency → **no FX** (§15 skipped).
- Direction: **both** — pay-in (buyer→us) and pay-out (us→seller) are two separate flows (§7).
- Balances held by the **PSP** (Stripe/Adyen/PayPal); we keep our own ledger + wallet for truth (§8).
- Retry surface: mobile clients on flaky networks → idempotency is mandatory (§10).
- Latency: card settlement is end-of-day; we do **not** promise sellers instant funds.

## 1. Rail: Card (VISA/Mastercard via a PSP)
Chosen by geography → speed → cost (§1, §2):
- **Broad acceptance**, buyer is card-present-online. That's the requirement, so card wins.
- **Authorization is real-time** (funds frozen at the issuer) but **money moves at end-of-day
  capture + settlement** (§1). We accept deferred settlement — payouts are scheduled around it.
- Fee stack we must model per transaction (§2): merchant discount fee = **interchange**
  (~$1.75 of $100 to issuer) + **acquiring markup** (~$0.25) + **network assessment**
  (VISA 0.11% + $0.0195/swipe). Our **platform fee** is layered on top of that and comes out of
  the seller's payout, not the buyer's charge.

We do not build acquiring/issuing ourselves — we sit at the **gateway** seam and call a PSP (§3).

## 2. Actors & steps — in-flow vs settlement (§1, §7, §8)
Keep **information flow** (instant-looking instructions) separate from **fund flow** (real money
between bank reserves, end-of-day). Auth success ≠ money received.

**Authorization (real-time, at checkout) — §1**
```
Buyer → Checkout (our Payment Service) → Payment Executor → PSP → Card Network → Issuing Bank
                                                                         │
                                                              funds FROZEN (held, not moved)
```
- One checkout = one **payment event**; it fans out to one **payment order per seller** (§8).
  Multi-seller cart → multiple orders under one event, each independently authorized/captured.
- On auth approval we record the order as `AUTHORIZED` (held funds), **not** `PAID`.

**Capture + settlement (end-of-day, batch) — §1, §7**
```
Executor issues capture → PSP batches → Card Network CLEARS (nets) → Issuing bank moves money
   → funds land in acquirer/PSP reserve → nightly settlement file back to us
```
- **Clearing** = compute who owes whom (netting). **Settlement** = money actually moves between
  pre-deposited reserves at the settlement bank (§7). Balances are **provisional until settlement**.
- We model funds in three states, never collapsing them:
  `AUTHORIZED (held/frozen)` → `CAPTURED (capture requested)` → `SETTLED (confirmed in settlement file)`.

**State machine per payment order**
```
PENDING → AUTHORIZED → CAPTURED → SETTLED
   │           │            │
   └─ FAILED   └─ VOIDED     └─ REFUNDED / CHARGEBACK
```

## 3. No double-charge on client retries — exactly-once (§10)
Exactly-once = at-least-once (retry) AND at-most-once (idempotency). Retry without idempotency
double-charges — this is the top pitfall.

- **Client generates a UUID idempotency key BEFORE the first attempt**, reuses it on every retry,
  sends it as HTTP header `Idempotency-Key: <uuid>` (Stripe/PayPal convention).
- **Scope the key per payment order** (§8), not per checkout, so a multi-seller cart doesn't
  collapse into one key.
- Server persists `idempotency_key → result`. On a repeat key: **return the stored result, do not
  re-execute**. Give the key a sensible TTL (e.g. 24h).
- Propagate the **same key downstream to the PSP** — Stripe/Adyen accept an idempotency key too, so
  our own retry to the PSP can't double-charge at their boundary either.

```
POST /orders  {Idempotency-Key: UUID, seller, amount}
  → first time:  execute, store (key → charge result), return it
  → retry(same key): return stored result, no re-charge
```

## 4. Handling the PSP: webhooks + poll fallback (§8, §12)
The PSP is the external boundary (§8 Inside/Outside).
- **Primary completion signal = PSP webhook callback.** PSP flips the charge to captured/settled and
  calls us; we transition the order state (as in scan-to-pay §12, where the gateway flips state and
  notifies both parties).
- Webhook handling rules:
  - **Verify the signature** on every callback (reject unsigned/forged).
  - **Idempotent consumption**: webhooks are at-least-once and can arrive duplicated/out-of-order —
    key on the PSP event id, ignore already-processed and stale transitions.
  - **Ack fast, process async**: 200 immediately, enqueue the work.
- **Fallback = housekeeping poll.** Webhooks get lost. A periodic job queries PSP status for any
  order **stuck in `AUTHORIZED`/`CAPTURED` past an SLA** and reconciles it forward. Poll + webhook
  together guarantee no order is orphaned.

## 5. Ledger + wallet + reconciliation (§8, §9)
- **Ledger = double-entry, append-only/immutable** (§9). Every movement is a balanced debit+credit
  so discrepancies are detectable. Example for a $200 sale with a $20 platform fee:
  ```
  Buyer            debit  $200
  Seller payable   credit $180
  Platform revenue credit $20
  ```
- **Wallet = balances**, a **separate** service from the ledger (§8). Wallet says "seller X is owed
  $180"; ledger is the immutable record behind it.
- **Reconciliation is a first-class subsystem, not an afterthought** (§7, §9) — because info flow and
  fund flow are async, everything inside the boundary must match the PSP's nightly **settlement
  file**.
  - **Normalize formats** first (`2022/01/01` vs `Jan 1, 2022`) via a transform layer (§9).
  - **Batch (Hadoop-style) end-of-day** is fine here — we don't need streaming/Flink for card
    settlement (§9). Reconcile last night's settlement file against ledger+wallet.
  - **Cut-off/timezone breaks**: a record stamped 23:59:55 our side may be 00:00:30 next day in the
    PSP file. Classify as a **temporary break → retry against the next cycle**; only escalate a real
    discrepancy if it survives the following reconciliation run (§9). Do not flag these as fraud.

## 6. Money movement: pay-in vs pay-out (§7)
Two distinct flows — do not conflate.
- **Pay-in** (Buyer → us): PSP charges the buyer's card on their behalf; funds clear+net at the
  network, settle into our/the PSP's reserve end-of-day.
- **Pay-out** (us → Seller, minus platform fee): recorded at both banks but **no real money moves
  until settlement**; clearing nets, then reserves move (§7). We schedule payouts on a cadence
  (e.g. daily/weekly) that sits **after** pay-in settlement — never pay out funds that haven't
  settled in, or a buyer chargeback leaves us short.
- **Platform fee** is deducted at the pay-out step: seller gets `sale − platform_fee` (and the
  card fee stack per §2 is already accounted against the gross).

## 7. Hotspot accounts (§11) — build the seam, don't over-engineer yet
A single seller's balance row can become a hotspot under a promotion (many concurrent orders →
row-lock serializes writes → bottleneck) (§11). Do not pre-shard everything.
- Default: single balance row with row lock — fine for normal load.
- **When a seller's write contention actually shows up**, split that seller's balance into
  **sub-accounts** (lock one shard, sum shards for true balance) — the preferred durable-under-load
  option (§11). Cache-first and rate-limit are backstops, not the primary strategy.
- `# ponytail: sub-account sharding only for sellers that measurably contend; not day one.`

## 8. Not in scope (say so, don't build)
- **FX (§15)** — single currency assumed. Add the convert-as-a-distinct-step + funding-pool design
  only if payer/payee currencies diverge.
- **ACH/UPI/SWIFT rails** — card is the stated requirement; ACH could later back cheaper seller
  payouts (next-day, batched, §4) but that's a follow-on, not this flow.
- **Building acquiring/issuing** — we stay at the gateway seam behind a PSP (§3).

## Checklist (from the skill)
- [x] Rail = card, chosen by geography/speed/cost; end-of-day settlement acknowledged.
- [x] Held/frozen vs captured vs settled modeled as distinct states (auth ≠ captured).
- [x] Idempotency key (client UUID, in header), scoped per order, server key→result store, propagated to PSP.
- [x] Double-entry immutable ledger separate from wallet balances.
- [x] Reconciliation against PSP settlement file, batch, with temporary-break handling.
- [x] Pay-in and pay-out modeled as separate flows; payout scheduled after settlement; platform fee at payout.
- [x] PSP webhook (signed, idempotent, ack-fast) + housekeeping poll fallback.
- [x] Hotspot seam identified (sub-accounts on demand); FX explicitly out of scope.
```

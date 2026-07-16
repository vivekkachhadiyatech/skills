# Wallet Top-ups & P2P Transfers — Money-Movement Design (India / UPI)

## Scope
Two flows:
1. **Wallet top-up (pay-in):** user funds their in-app wallet from a bank account via UPI.
2. **P2P transfer:** user A sends wallet balance to user B (internal book transfer), with optional **wallet→bank withdrawal (pay-out)** via UPI/IMPS.

## 1. Rails choice

| Flow | Rail | Why |
|------|------|-----|
| Top-up | **UPI Collect / UPI Intent** via a PSP (Razorpay / Cashfree / PhonePe PG) | UPI is the dominant India rail: zero MDR on P2P/wallet-load, instant, ubiquitous. Intent (deep-link to GPay/PhonePe) converts best on mobile; Collect (push request to VPA) for edge cases. |
| P2P (in-app) | **Internal ledger transfer only** — no external rail | Both users hold balance in our PPI wallet. Moving money between two of our own liability accounts is a book entry, not a payment. Instant, free, fully in our control. |
| Withdraw (pay-out) | **UPI Payout / IMPS** via PSP payout API | Push credit to user's bank/VPA. IMPS as fallback when UPI payout unavailable. |

**Regulatory note (do not skip):** holding user balance = we are a **Prepaid Payment Instrument (PPI)** issuer under RBI. Either get a PPI license or partner with a licensed PPI issuer / use an escrow + partner-bank model. KYC (min-KYC ≤ ₹10k, full-KYC for higher limits/withdrawal) is mandatory. This design assumes a licensed partner holds the pooled escrow account; our ledger mirrors it.

## 2. Idempotency

Every money-moving request carries a client-generated **`Idempotency-Key`** (UUID) in the header. Server stores it in an `idempotency_keys` table:

```
idempotency_keys(
  key            text primary key,
  request_hash   text not null,      -- hash of endpoint + body
  status         text,               -- in_progress | completed
  response_body  jsonb,
  ledger_txn_id  uuid,
  created_at     timestamptz,
  expires_at     timestamptz         -- 24h
)
```

Flow on request:
1. `INSERT ... ON CONFLICT DO NOTHING`. If insert wins → first attempt, proceed.
2. If key exists + `request_hash` differs → **409** (key reused for different payload).
3. If exists + `completed` → replay stored `response_body`, do nothing else.
4. If exists + `in_progress` → **409 retry-later** (or block on row lock).

**PSP-side idempotency:** we pass the same key (or our `payment_id`) as the PSP's idempotency/order reference so a retried pay-in/pay-out does not create a duplicate charge/payout at the PSP either.

**Webhook idempotency:** webhooks are keyed by PSP `event_id`; processed events stored in `processed_webhook_events` and skipped on redelivery. Webhook handlers are idempotent — re-applying the same settled event is a no-op because the ledger entry already exists.

## 3. Ledger — double-entry model

Immutable, append-only, double-entry. Every transaction is **balanced** (sum of debits = sum of credits). Money is stored in **integer paise** (never floats).

### Accounts (chart of accounts)
Two account classes:
- **User liability accounts** — one per user wallet. We *owe* the user their balance → these are **liabilities** (credit-normal).
- **Internal/system accounts** — assets & control accounts:
  - `escrow_bank` (asset) — mirrors pooled bank/escrow balance.
  - `psp_clearing` (asset, control) — in-flight money at PSP, pre-settlement.
  - `fees_revenue` (revenue) — our fees.
  - `psp_fees_expense` (expense).
  - `suspense` (control) — unmatched/unknown money parked here until reconciled.

### Tables
```
accounts(
  id uuid pk, owner_user_id uuid null, type text,   -- liability|asset|revenue|expense
  normal_side text,                                 -- debit|credit
  currency char(3) default 'INR'
)

ledger_transactions(
  id uuid pk, kind text,                            -- topup|p2p|withdrawal|fee|reversal
  external_ref text,                                -- PSP payment_id / utr
  idempotency_key text,
  status text,                                      -- pending|posted|failed|reversed
  created_at timestamptz
)

ledger_entries(                                     -- the double-entry lines
  id uuid pk,
  txn_id uuid fk,
  account_id uuid fk,
  direction text,                                   -- debit|credit
  amount_paise bigint check (amount_paise > 0),
  created_at timestamptz
)
-- INVARIANT: per txn_id, SUM(debit) = SUM(credit)
```

Balance of an account = `SUM(credits) - SUM(debits)` for credit-normal, inverse for debit-normal. Optionally maintain a materialized `account_balances` row updated in the same transaction (with a row lock) for O(1) reads; the entries table is the source of truth and can always rebuild it.

Entries are **never updated or deleted**. Corrections = new **reversal** transaction.

### Entry examples (all amounts paise)

**Top-up ₹500, PSP fee ₹0 (UPI):** on settlement confirmation
```
DR escrow_bank            50000
  CR user:A (liability)     50000
```
(In-flight, before settlement, the `pending` txn sits against `psp_clearing`; on settlement we move `psp_clearing → escrow_bank`. See pay-in state machine below.)

**P2P A→B ₹200:**
```
DR user:A (liability)     20000
  CR user:B (liability)     20000
```
Pure book transfer; escrow untouched. Balanced.

**P2P with ₹2 fee:**
```
DR user:A                 20200
  CR user:B                 20000
  CR fees_revenue             200
```

**Withdrawal ₹300 to bank, ₹5 fee:**
```
DR user:A                 30500
  CR escrow_bank            30000     -- leaves our escrow to user's bank
  CR fees_revenue             500
```

## 4. Pay-in vs Pay-out state machines

### Pay-in (top-up) — money moving TOWARD us
States: `INITIATED → PENDING_AT_PSP → SETTLED | FAILED | EXPIRED`

1. User taps "Add ₹500". We create `payment` row + `ledger_transaction(kind=topup, status=pending)` and an idempotency key. **No user credit yet.**
2. Call PSP: create UPI order → return intent deep-link / collect request. Post the *pending* leg against `psp_clearing` (or hold entirely off-ledger until confirmed — simpler; credit only on webhook).
3. User approves in their UPI app.
4. **PSP webhook `payment.captured/settled`** (verify signature) → post the balanced credit to `user:A`, mark txn `posted`. This is the **authoritative** credit event — never credit on client callback (spoofable) or on the redirect URL alone.
5. Timeout / `payment.failed` → mark `failed`/`expired`, no ledger effect.

**Key rule:** credit the wallet only on a signature-verified server-to-server webhook (or a reconciled settlement-file line), never on the client's "success" screen.

### Pay-out (withdrawal) — money moving AWAY from us
States: `REQUESTED → DEBITED → SUBMITTED_TO_PSP → PAID | FAILED(reversed)`

1. Validate: KYC done, sufficient balance, within limits, velocity checks.
2. **Debit the wallet immediately** and post to `escrow_bank` in one atomic txn (status `pending`) — reserve the funds so balance can't be double-spent.
3. Submit payout to PSP with our `payment_id` as idempotency ref.
4. Webhook `payout.processed` → mark `posted` (money confirmed left escrow).
5. Webhook `payout.failed` / `reversed` → post a **reversal txn** crediting `user:A` back, refunding fee. Never silently drop.

Payouts are the dangerous direction: always debit-first (reserve), submit second, and reconcile the UTR against the settlement file before treating as final.

## 5. Reconciliation against PSP settlement file

The PSP settles pooled money to our escrow bank on T+1 and provides a **settlement report** (CSV/API) per settlement batch: rows of `payment_id, utr, gross, psp_fee, gst, net, settled_at, status`.

### Daily recon job
1. **Ingest** the settlement file into `settlement_lines` (raw, immutable).
2. **Match** each settlement line to our ledger transaction by `external_ref` (PSP `payment_id`) → then verify `utr`.
3. **Three-way tie-out** for the day:
   - Our ledger `escrow_bank` movement
   - PSP settlement file net total
   - Actual **bank statement** credit to escrow account (MT940 / bank API)
   These three must agree to the paise.
4. **Amount check:** our recorded amount == settlement `gross`; post any `psp_fee`/`gst` we hadn't booked as `psp_fees_expense` (settlement is when true PSP fees are known).

### Exception handling
| Case | Meaning | Action |
|------|---------|--------|
| In ledger, in settlement, amounts match | Happy path | Mark `reconciled` |
| In settlement, **not** in ledger | Webhook missed | Replay: create/credit txn from settlement line (idempotent), alert |
| In ledger `posted`, **not** in settlement | Credited but PSP never settled | Move to `suspense`, investigate; possible clawback |
| Amount mismatch | Fee/partial/FX diff | Book difference to `psp_fees_expense` or `suspense`, alert |
| Duplicate settlement line | PSP double-report | Dedup by `payment_id`+`utr` |

**Suspense account** is the safety valve: any money we can't confidently attribute goes to `suspense` (never silently into a user wallet), and a human clears it. A non-zero aged `suspense` balance is an ops alert.

### Controls
- Recon runs daily; break report = anything not `reconciled`.
- Ledger self-check: nightly assert `SUM(all debits) = SUM(all credits)` globally, and `escrow_bank balance == sum(user liabilities) + fees - withdrawals in flight` (assets == liabilities).
- All amounts in paise, single currency (INR) — no FX in v1.

## What was deliberately left out (add when needed)
- **FX / multi-currency:** skipped — India-only, INR-only. Add currency dimension to accounts when a second currency appears.
- **Sharding / hotspot on `escrow_bank`:** single control account is a write hotspot under high TPS. Ponytail ceiling: fine to launch; shard the control account or batch-post settlement legs when write contention shows up in metrics.
- **Materialized balances:** optional; derive from entries until read latency demands the cache.
- Full RBI PPI licensing path — flagged, not designed here; it's a legal/partnership decision, not code.

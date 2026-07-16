# Money Movement Design — Wallet Top-ups + P2P Transfers (India / UPI)

## Scope

Two flows:
1. **Wallet top-up (pay-in):** user funds their in-app wallet from a bank account via UPI.
2. **P2P transfer:** user moves wallet balance to another user (in-app), and optionally a **pay-out** to withdraw wallet balance back to a bank account (UPI/IMPS).

The wallet is a **closed/semi-closed prepaid instrument (PPI)**. In-app P2P is a pure ledger move — no rail hit. Only pay-in and pay-out touch external rails.

---

## 1. Rails choice

| Flow | Rail | Why |
|---|---|---|
| Top-up (pay-in) | **UPI collect + UPI intent** via a PSP (Razorpay/Cashfree/PayU) | Zero MDR on P2M in India, instant, ubiquitous. Support both **intent** (app → UPI app deep link, best UX) and **collect** (we push a request to user's VPA). |
| In-app P2P | **No rail** — internal ledger transfer | Both parties hold balance with us. Instant, free, atomic DB txn. |
| Pay-out (withdraw) | **UPI payout** (primary) / **IMPS** (fallback) via PSP payout API | UPI payout to VPA is instant + cheap; IMPS to account+IFSC as fallback for users without a VPA. NEFT only for large-batch/off-hours if needed. |

**Do not** build against NPCI directly. Go through a PSP that is a PA (Payment Aggregator) / has PPI licensing partnership. We are not a bank; balance is held in an **escrow/nodal account** at the PSP's partner bank. RBI PPI + PA-PG rules apply.

Rail decision is config-driven per corridor, not hardcoded. `# ponytail: single PSP to start; the rail table is the seam if we add a second PSP for failover.`

---

## 2. Idempotency

Every money-moving request carries a client-generated **`Idempotency-Key`** (UUID). Rules:

- **Pay-in / pay-out API calls** to the PSP: we generate a unique `merchant_txn_id` (our order id) per intent. Retries reuse the *same* id — PSP dedupes on it. We store it before the outbound call.
- **Our own inbound API** (client → us): unique constraint on `(user_id, idempotency_key)` in a `request_dedup` table. Second identical request returns the cached response, never re-executes the ledger write.
- **Webhooks from PSP** are **at-least-once** → treat every handler as idempotent. Dedup on PSP's `event_id` (unique index). Processing is: `INSERT event → if conflict, ack and return`.
- **Ledger writes** are idempotent by construction: each ledger entry group keyed by a unique `transaction_id`; re-applying the same `transaction_id` is a no-op (unique constraint on the transaction, entries inserted in the same DB txn).

Idempotency key TTL: 24h for client keys is enough; PSP `merchant_txn_id` kept forever (it's the recon key).

---

## 3. Ledger — double-entry

Single source of truth is a **double-entry ledger**. Never mutate a balance column directly; balance is derived from (or a cached projection of) ledger entries. Every transaction has entries that **sum to zero**.

### Accounts (chart of accounts)

| Account | Type | Meaning |
|---|---|---|
| `user:{id}:wallet` | Liability | What we owe the user (their balance) |
| `psp_escrow` | Asset | Money sitting in the nodal/escrow bank account |
| `psp_receivable` | Asset | Money PSP has captured but not yet settled to escrow |
| `fees_expense` | Expense | PSP fees / MDR we bear |
| `pool_pending_payin` | Liability | In-flight top-ups not yet confirmed |

Signs: assets debit-positive, liabilities credit-positive. Every entry row: `(transaction_id, account, direction[DR/CR], amount, currency)`. All amounts in **integer paise** (never floats).

### Entry examples

**Top-up ₹500 (confirmed):**
```
DR  psp_receivable       50000
CR  user:U1:wallet        50000
```
When PSP settles to escrow (T+1):
```
DR  psp_escrow           49500   (net after fee)
DR  fees_expense           500
CR  psp_receivable       50000
```

**In-app P2P U1 → U2, ₹200:**
```
DR  user:U1:wallet       20000
CR  user:U2:wallet       20000
```
Single atomic DB transaction. Guard `user:U1:wallet` balance ≥ amount inside the txn (row lock / `SELECT ... FOR UPDATE` on U1's balance projection, or an append-only check). `# ponytail: row lock on the payer's balance row; per-account lock is fine until a single user is a throughput hotspot.`

**Pay-out ₹300 (initiated):**
```
DR  user:U1:wallet       30000
CR  psp_payout_pending   30000
```
On PSP payout success webhook:
```
DR  psp_payout_pending   30000
CR  psp_escrow           30000
```
On failure/reversal webhook: reverse the initiation entry (credit wallet back) with a linked `reversal_of` transaction_id — never delete, always compensate.

### Balance table

Keep a `balances(account, amount_paise, version)` projection updated in the **same DB transaction** as the ledger insert (optimistic `version` for concurrency). Ledger is authority; balances is the fast read. A periodic job asserts `sum(ledger) == balances` per account.

---

## 4. Pay-in vs Pay-out state machines

**Pay-in (top-up):**
```
CREATED → PENDING (user at UPI app) → SUCCESS | FAILED | EXPIRED
```
- `CREATED`: we write `pool_pending_payin` intent + `merchant_txn_id`, return UPI intent/collect to client.
- Wallet credited **only** on PSP webhook `SUCCESS` (or verified poll). Never credit on client callback — client callback is a UX hint only, always confirm server-side.
- `EXPIRED`/`FAILED`: release the pending pool entry, no wallet credit.
- **Late success** (webhook after expiry): PSP is authoritative → credit anyway, it's just late. Idempotent handler makes this safe.

**Pay-out (withdraw):**
```
REQUESTED → DEBITED (wallet debited, funds reserved) → PROCESSING → SUCCESS | FAILED(reversed)
```
- Debit wallet **first** (reserve), then call PSP payout. If PSP call itself fails synchronously → reverse immediately.
- On async `FAILED` webhook → reverse (credit wallet back).
- Payout requires: KYC check on the PPI, per-txn and daily limits (RBI PPI limits), velocity/fraud checks before `DEBITED`.

Money is **never** created or destroyed — a top-up moves it from PSP→wallet, a payout moves wallet→PSP. In-app P2P conserves total wallet liability.

---

## 5. Reconciliation against the PSP settlement file

PSP drops a **daily settlement file** (CSV/report via S3/SFTP/API) listing every captured txn, its fee, and the net amount settled to our escrow account, plus payouts debited.

### Three-way recon
1. **Our ledger** (what we recorded)
2. **PSP settlement file** (what PSP says happened)
3. **Bank statement** of the escrow/nodal account (what actually hit the bank)

### Process (daily batch job)
1. Ingest settlement file → `settlement_line(psp_txn_id, merchant_txn_id, gross, fee, net, status, settled_at)`.
2. **Match** each line to our ledger transaction on `merchant_txn_id` (our primary recon key; fall back to `psp_txn_id`).
3. Classify:
   - **Matched & equal** → mark `reconciled`, post the settlement entries (escrow debit, fee expense) if not already.
   - **In our ledger, missing in file** → possibly not yet settled (T+1 timing) → carry forward N days, then flag.
   - **In file, missing in ledger** → PSP recorded a txn we lost (missed webhook) → replay: create the wallet credit from the settlement line (self-healing; this is why webhooks being lossy is tolerable).
   - **Amount mismatch** (fee differs, partial) → flag to exceptions queue for human review. Never auto-adjust money silently.
4. **Reconcile net settlement amount** in the file against the actual **bank credit** on the escrow account (via bank statement / account API). If PSP says it settled ₹X and the bank shows ₹Y, that's a PSP-side break.
5. Output: `recon_run` summary (counts per bucket) + an **exceptions table** that must reach zero before books are considered closed for the day. Alert if exceptions > threshold.

### Keys that make recon work
- Always send our `merchant_txn_id` to the PSP on every call — it's the join key.
- Store PSP's `psp_txn_id` / `payment_id` when we get it (webhook or sync response).
- All amounts in paise; fees itemized separately so gross/fee/net always reconcile.

`# ponytail: start with file-based daily recon; move to intraday only if float/exposure risk demands it — daily is standard and enough for launch.`

---

## Data model summary

- `ledger_transaction(id, type, status, idempotency_key, merchant_txn_id, psp_txn_id, created_at, reversal_of)`
- `ledger_entry(id, transaction_id, account, direction, amount_paise)`  — entries per txn sum to zero
- `balances(account, amount_paise, version)`  — projection, updated in-txn
- `webhook_event(psp_event_id UNIQUE, payload, processed_at)`  — dedup
- `request_dedup(user_id, idempotency_key, response, UNIQUE(user_id, idempotency_key))`
- `settlement_line(...)`, `recon_run(...)`, `recon_exception(...)`

## Invariants (assertable / testable)
1. Every `ledger_transaction`'s entries sum to zero.
2. `sum(ledger_entry per account) == balances.amount_paise`.
3. Total user wallet liability == escrow + receivable + payout_pending assets (system solvency).
4. No wallet credit exists without a matching PSP SUCCESS (webhook or settlement line).
5. Every webhook processed exactly once (dedup on `psp_event_id`).

## Deliberate simplifications
- Single PSP, single currency (INR), no FX. Multi-PSP failover is the rail-table seam.
- Closed-loop wallet; not building a full banking-grade ledger service — one Postgres ledger with the invariants above.
- Daily (not intraday) recon at launch.

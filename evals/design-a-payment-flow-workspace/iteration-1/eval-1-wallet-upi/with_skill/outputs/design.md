# Wallet Top-ups + P2P Transfers — India / UPI money-movement design

## Inputs (gathered per skill §Inputs)
- **Geography:** payer + payee both in India → UPI is the native rail (doc §6).
- **Direction:** two flows — **pay-in** (bank → wallet top-up) and **pay-out/internal** (P2P). Modeled separately (doc §7).
- **Latency:** instant. UPI is real-time (doc §6), so no "next-day funds" promise.
- **Amount profile:** low-value retail, many concurrent. Our own **pooled/master account** at the sponsor bank is the hotspot risk (doc §11).
- **FX:** none — INR-only. FX section skipped.
- **Who holds balances:** we do — a wallet + double-entry ledger. UPI/PSP hold real money at the bank.

---

## 1. Rail choice — UPI (doc §6), and where it does/doesn't apply

| Money-move | Rail | Why |
|---|---|---|
| **Wallet top-up** (bank → wallet) | **UPI collect / intent via PSP** | India, real-time, interoperable, no exposed account numbers (VPA indirection). Broad acceptance, instant credit. |
| **P2P inside our app** (wallet → wallet) | **Internal ledger transfer, no rail** | Both balances live in our ledger. No NPCI hop needed — just a double-entry move. Instant, zero rail cost. |
| **P2P to an external UPI VPA / bank** (wallet → someone outside) | **UPI payout via PSP** | Recipient is on another app/bank; NPCI switch resolves their VPA → account. |

**Why UPI over cards/ACH:** UPI settles in real time through the NPCI switch (VPA `alice@ybl` → account resolution, PIN 2FA at the issuing bank) (doc §6). Cards defer money to end-of-day capture (doc §1); ACH is US-only and next-day (doc §4). Neither fits instant Indian retail.

**Critical UPI reality:** the money moves instantly at NPCI, but **you still reconcile against the PSP settlement file** (doc §9) — the info flow (NPCI "SUCCESS" callback) and the fund flow (settlement into your pooled bank account) are still separated (doc §7). Instant ≠ skip reconciliation.

---

## 2. Actors & steps — in-flow vs settlement (doc §6, §7, §8)

Internal decomposition (doc §8): a user action = one **payment event** → one or more **payment orders** (per-order idempotency + partial success). `Payment Service → Payment Executor → PSP`. `Payment Service` also fans out to `Wallet` (balances) and `Ledger` (immutable double-entry), each its own DB.

### A. Wallet top-up (PAY-IN) — Alice adds ₹500 from her bank
**Information flow (real-time, looks instant):**
1. Client generates idempotency key (UUID), calls `POST /topups` `{amount, idempotency-key}`.
2. Payment Service creates a payment event + one payment order (state `PENDING`), persists.
3. Payment Executor calls PSP → PSP initiates a **UPI collect/intent**; Alice approves with UPI PIN (2FA at her issuing bank, doc §6).
4. NPCI switch resolves VPA → debits Alice's bank, credits **our pooled account** at the sponsor bank; returns SUCCESS.
5. PSP fires **webhook** → order `PAID`. Payment Service credits Alice's **wallet** (+₹500) and appends a balanced **ledger** entry.

**Fund flow (settlement):** NPCI moves money into our pooled account near-real-time, but the authoritative record is the PSP **settlement file** delivered nightly (doc §8, §9). Wallet balance is **provisional until reconciled** (doc §7).

### B. P2P internal (Alice → Bob, both our users) — no rail
1. Idempotency key (UUID), `POST /transfers {from, to, amount, idempotency-key}`.
2. Payment Service validates Alice's available balance, writes **one atomic double-entry ledger transaction** (debit Alice, credit Bob) and updates both wallet rows.
3. No PSP, no NPCI, no settlement gap — money never left our pooled account. Instant and final.
   `ponytail: internal P2P is a ledger move, not a payment rail. Don't route wallet-to-wallet through UPI — it's a bank round-trip and a reconciliation break for money that never left the building.`

### C. P2P external (Alice → an outside VPA) — UPI PAY-OUT
1. Idempotency key, `POST /transfers` with an external VPA.
2. Payment Service debits Alice's wallet, appends ledger (debit Alice / credit `UPI_payout_clearing`), order `PENDING`.
3. Payment Executor calls PSP → **UPI payout**; NPCI resolves recipient VPA, moves money out of our pooled account to recipient's bank.
4. Webhook `PAID` → clearing entry cleared against settlement file. On `FAILED` → **reverse** the ledger (credit Alice back). Payout is recorded at both banks but real reserve movement nets at settlement (doc §7 pay-out).

---

## 3. Idempotency — exactly-once (doc §10)

Exactly-once = at-least-once (retry) **AND** at-most-once (idempotency). Retry without idempotency double-charges.

- **Client generates a UUID** *before* the first attempt (Stripe/PayPal convention), sends it in header `idempotency-key: <uuid>` on top-ups and transfers. Retries on flaky mobile networks carry the **same** key.
- Server stores `idempotency_key → (order_id, result)`, **scoped per payment order** (doc §8), with an expiry (e.g. 24h).
- On a repeat key: **return the stored result, do not re-execute** — the core double-charge guard.
- Also pass the same key to the PSP so the *PSP* dedupes the UPI collect/payout too.

```
key seen?  no  → execute, persist key→result, return result
           yes → return stored result  (no second charge)
```

---

## 4. Ledger + Wallet (doc §8, §9)

- **Ledger = double-entry, append-only/immutable.** Every transaction is a balanced debit + credit — this is what makes discrepancies detectable (doc §9).
- **Wallet = balances**, a *separate* service/DB (doc §8). Wallet is derived; the ledger is the source of truth.

**Accounts:** each user wallet is a ledger account; plus system accounts `pooled_bank`, `upi_payin_clearing`, `upi_payout_clearing`.

| Event | Debit | Credit |
|---|---|---|
| Top-up ₹500 (Alice) | `upi_payin_clearing` 500 | `alice_wallet` 500 |
| P2P internal ₹200 (Alice→Bob) | `alice_wallet` 200 | `bob_wallet` 200 |
| P2P external ₹200 (Alice→outside) | `alice_wallet` 200 | `upi_payout_clearing` 200 |

Clearing accounts are the bridge to the outside: settlement-file reconciliation zeroes them out. A non-zero clearing balance after reconciliation = a break to investigate.

---

## 5. Reconciliation against the PSP settlement file (doc §9)

Mandatory, first-class subsystem — because info flow and fund flow are async even on "instant" UPI (doc §7, §9).

- **Nightly:** PSP sends a settlement file (our pooled-account balance + every day's UPI txn). Reconcile our ledger/wallet against it (Inside vs Outside boundary, doc §8). Everything inside must match the outside file; `*_clearing` accounts must net to what actually settled.
- **Normalize formats** first — dates (`2022/01/01` vs `Jan 1, 2022`), amount/paise representation (doc §9).
- **Engine:** start **batch (nightly)** — end-of-day is fine for launch (doc §9). `ponytail: batch Hadoop/SQL job is enough. Add Flink streaming reconciliation only if we need near-real-time break detection — YAGNI at launch.`
- **Cut-off / timezone breaks:** a txn stamped `23:59:55` internally may land in the *next* day's PSP file. Classify as a **temporary break → retry against next cycle**, clear if matched. Do **not** flag as a real discrepancy (doc §9).
- **True breaks** (money in settlement file, no ledger entry, or vice-versa) → alert + hold, manual/auto-remediate.

---

## 6. PSP callback + poll fallback (doc §8, §12)

- **Primary:** PSP **webhook** flips the order to `PAID`/`FAILED` (as in scan-to-pay, doc §12).
- **Fallback:** a **housekeeping poll** — periodically query PSP status for orders stuck `PENDING` past a threshold, since webhooks get lost (doc §8). UPI has a defined terminal state per txn; poll until terminal, then apply the same ledger/wallet transition (idempotent via the order id).
- All of it still reconciles against the nightly file — the webhook/poll is the fast path, the settlement file is the source of truth.

---

## 7. Hotspot account (doc §11)

Our **pooled bank account / master ledger account** takes every top-up and every external payout → its balance row is a write hotspot under load. A single row lock serializes writes and melts under a spike (doc §11).

- **Primary: split the pooled account into sub-accounts** (shards); one write locks one shard, others stay writable; **sum shards for the true balance** (doc §11). Best for durable, accurate balances under concurrency.
- `ponytail: shard the pool only when contention shows up. Ship single-account first, watch lock wait; the sub-account split is the known upgrade path. Cache-first / rate-limit are the blunter backstops (doc §11), not the primary.`

Individual user wallets are naturally low-contention (one owner) — no sharding needed there.

## 8. Not applicable
- **FX (doc §15):** INR-only, skipped.
- **Card fee stack, SWIFT, blockchain:** wrong rail for this market, skipped.

---

## Checklist (skill)
- [x] Rail by geography/speed/cost, real settlement timing acknowledged (UPI instant info-flow, nightly settlement file).
- [x] Provisional-until-settled modeled (wallet provisional; clearing accounts bridge to settlement).
- [x] Idempotency key (client UUID, header) + server key→result store, per order.
- [x] Double-entry immutable ledger separate from wallet balances.
- [x] Reconciliation vs PSP settlement file, temporary-break (cut-off) handling.
- [x] Pay-in and pay-out modeled as separate flows; internal P2P is a pure ledger move.
- [x] PSP webhook + housekeeping poll fallback.
- [x] Hotspot strategy (pooled account → sub-account split).
- [x] FX N/A (single currency).

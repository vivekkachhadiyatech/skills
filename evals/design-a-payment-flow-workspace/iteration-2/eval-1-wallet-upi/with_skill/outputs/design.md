# Wallet Top-ups + P2P Transfers (India / UPI) — Money-Movement Design

Scope: two flows. **Top-up** = pay-in, bank/UPI → user's wallet balance we hold. **P2P** = internal transfer, one wallet balance → another (no external rail hop). Single currency: INR. We hold balances, so we own a ledger + wallet, and we reconcile against the PSP settlement file.

All money is **integer paise** (`BIGINT`, INR × 100). Never float, never rupees-as-decimal. `₹123.45` = `12345` paise. Every amount column is `amount_paise BIGINT NOT NULL CHECK (amount_paise > 0)`.

---

## 1. Rail choice

| Flow | Rail | Why |
|---|---|---|
| **Top-up (pay-in)** | **UPI** via a PSP (Razorpay/Cashfree/PayU), collect-request or intent | India, real-time (§6). NPCI switch resolves the payer's VPA → issuing bank, PIN 2FA happens at the issuing bank, not our app. No account numbers exposed. Alternatives (card, netbanking) can ride the same PSP later; UPI is default for cost + instant UX. |
| **P2P (wallet→wallet)** | **Internal ledger transfer** — no rail at all | Both balances live in our ledger. This is a book entry, not a bank movement. Instant, free, fully our-side. UPI is only involved if a user later **withdraws** wallet→bank (a pay-out, out of scope here but noted §7). |

Key consequence of §6/§7: even for UPI top-up, **NPCI/PSP "success" is information flow, not settled funds.** The PSP credits us at end-of-day settlement (T+0/T+1 into our nodal/escrow account). So a top-up webhook = "provisional credit"; the settlement file is the confirmation. We still credit the wallet on webhook (instant UX) but the ledger models it as owed-by-PSP until reconciled (§4).

Regulatory note (India-specific, drives the whole model): a wallet is a **PPI (Prepaid Payment Instrument)** under RBI. Customer float sits in an **escrow/nodal account** at a partner bank, not our operating account. The ledger's "bank leg" accounts map to that escrow. KYC tiers cap balances (min-KYC ₹10,000 = `1000000` paise). These are invariants, enforced below.

---

## 2. Actors & steps — info flow vs settlement

### Top-up (pay-in), UPI collect/intent
Info flow (real-time, seconds):
1. User taps "Add ₹500". App → **Payment Service**: `POST /topups` with client-generated `Idempotency-Key`.
2. Payment Service creates a **payment order** (`status=CREATED`), calls PSP to create a UPI collect/intent for `50000` paise.
3. PSP → NPCI switch → user's issuing bank; user approves with UPI PIN (2FA at issuer, §6).
4. NPCI confirms; PSP fires **webhook** `payment.captured` → Payment Service flips order `PENDING→CAPTURED`, writes ledger entry, credits wallet. User sees balance instantly.

Settlement / fund flow (end-of-day, §7):
5. PSP nets the day's captures and settles net INR into our **escrow account** at the partner bank (T+0 or T+1).
6. Nightly the PSP sends a **settlement file** (per-transaction + account balance). Reconciliation (§4) matches each `CAPTURED` order against a settlement-file row; only then is the ledger's `psp_receivable` cleared to `bank_escrow`.

So auth/webhook ≠ money received (§1 pitfall carried to UPI): webhook credits the *wallet* for UX, but the *ledger* holds a receivable against the PSP until the settlement file proves the cash landed in escrow.

### P2P (internal transfer)
No settlement leg. Entirely info + fund flow collapsed into one atomic DB transaction (like §16 blockchain: record = settlement):
1. Alice → Payment Service: `POST /transfers` with `Idempotency-Key`, `to=bob_wallet`, `amount_paise=10000`.
2. Single DB transaction: lock both wallet rows, check Alice's available balance, write **two-legged ledger entry** (debit Alice, credit Bob), update both wallet balances. Commit.
3. Return `201`. Both users notified. Done — no external rail, no reconciliation-against-PSP needed (internal ledger is self-consistent by the balanced-entry constraint §3).

---

## 3. Ledger + wallet model (double-entry, enforced)

Two separate services/tables (§8): **ledger** = immutable append-only double-entry record; **wallet** = mutable current balances. Wallet is a cache of the ledger; ledger is the source of truth.

### Accounts
Every movement is between two internal accounts. Account types:
- `user_wallet:<uuid>` — one per user.
- `bank_escrow` — the nodal/escrow account (real cash at partner bank).
- `psp_receivable:<psp>` — money PSP owes us for captured-but-not-settled top-ups.
- `fees_expense`, `revenue` — PSP fees, if we absorb/charge.

### Tables

```sql
-- Immutable double-entry. Never UPDATE, never DELETE.
CREATE TABLE ledger_entry (
  id            BIGSERIAL PRIMARY KEY,
  txn_id        UUID NOT NULL,              -- groups the legs of one transaction
  account       TEXT NOT NULL,
  direction     TEXT NOT NULL CHECK (direction IN ('DEBIT','CREDIT')),
  amount_paise  BIGINT NOT NULL CHECK (amount_paise > 0),
  order_id      UUID,                        -- links to payment_order for pay-in
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ON ledger_entry (txn_id);
CREATE INDEX ON ledger_entry (account);

-- Balances = materialized sum of ledger. Row-locked on write.
CREATE TABLE wallet (
  user_id       UUID PRIMARY KEY,
  balance_paise BIGINT NOT NULL DEFAULT 0 CHECK (balance_paise >= 0),  -- no overdraft, ever
  kyc_cap_paise BIGINT NOT NULL DEFAULT 1000000,                        -- ₹10k min-KYC
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

### Invariants and where each is enforced
1. **Debits == Credits per txn.** Every `txn_id` sums to zero (Σdebit = Σcredit). Enforced by application writing both legs in one transaction, plus a nightly assertion: `SELECT txn_id FROM ledger_entry GROUP BY txn_id HAVING SUM(CASE WHEN direction='DEBIT' THEN amount_paise ELSE -amount_paise END) <> 0` must return **zero rows**. (Postgres has no cheap cross-row per-group CHECK; the guard is the single-transaction write + this reconciliation query.)
2. **No overdraft.** `wallet.balance_paise >= 0` CHECK. A P2P debit that would go negative violates the CHECK → transaction aborts → transfer rejected. This is the enforcer, not an app `if`.
3. **KYC cap on top-up.** `balance_paise <= kyc_cap_paise` checked in the credit's conditional UPDATE (§ below); over-cap top-up rejected with `422`.
4. **Wallet == ledger.** `wallet.balance_paise` for a user must equal the signed sum of that user's `user_wallet` ledger legs. Nightly reconciliation query; mismatch = alert, rebuild wallet from ledger (ledger wins).

### The two entries

Top-up ₹500 (order captured):
```
txn_id=T1  DEBIT  psp_receivable:razorpay  50000
txn_id=T1  CREDIT user_wallet:alice        50000
```
Then at settlement, receivable → escrow (real cash arrives):
```
txn_id=T1s DEBIT  bank_escrow              50000
txn_id=T1s CREDIT psp_receivable:razorpay  50000
```

P2P ₹100 Alice→Bob:
```
txn_id=T2  DEBIT  user_wallet:alice        10000
txn_id=T2  CREDIT user_wallet:bob          10000
```

### Wallet update is a conditional UPDATE, not read-modify-write
Debit (P2P sender / withdrawal) — the `WHERE` is the overdraft enforcer at the balance level too:
```sql
UPDATE wallet SET balance_paise = balance_paise - 10000, updated_at = now()
WHERE user_id = :alice AND balance_paise >= 10000;
-- 0 rows affected → insufficient funds → 422, roll back, no ledger written
```
Credit with KYC cap (top-up receiver):
```sql
UPDATE wallet SET balance_paise = balance_paise + 50000, updated_at = now()
WHERE user_id = :alice AND balance_paise + 50000 <= kyc_cap_paise;
-- 0 rows → over cap → 422
```
P2P locks both rows in a consistent order (`ORDER BY user_id` / `SELECT ... FOR UPDATE` on the two ids sorted) to avoid deadlock.

---

## 4. Idempotency (exactly-once, §10)

Exactly-once = at-least-once (client retries flaky mobile network) + at-most-once (server dedupes). Both halves required.

- Client generates a **UUID idempotency key before the first attempt**, sends it in header `Idempotency-Key: <uuid>` on `POST /topups` and `POST /transfers`. Retries reuse the same key.
- Server-side store, and the enforcer is a **UNIQUE constraint**, not an app check:

```sql
CREATE TABLE idempotency_key (
  key           UUID PRIMARY KEY,           -- UNIQUE by being PK
  endpoint      TEXT NOT NULL,
  request_hash  TEXT NOT NULL,              -- reject same key + different body → 422
  response_code INT,
  response_body JSONB,
  status        TEXT NOT NULL CHECK (status IN ('IN_PROGRESS','DONE')),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at    TIMESTAMPTZ NOT NULL DEFAULT now() + INTERVAL '24 hours'
);
```
Flow: `INSERT ... ON CONFLICT (key) DO NOTHING`.
- Insert **won** (1 row) → first time → process, then `UPDATE ... SET status='DONE', response_*`.
- Insert **lost** (0 rows, `ON CONFLICT`) → replay: if `status='DONE'` return stored `response_code`/`response_body`; if `IN_PROGRESS` return `409 Conflict` (retry later). Same key + mismatched `request_hash` → `422`.

Scope: **one key per payment order / per transfer** (§8/§10). The key + the `psp_order_id` UNIQUE (below) together stop double top-ups. For PSP webhooks, dedupe separately on the PSP's event id:
```sql
CREATE UNIQUE INDEX ON payment_order (psp_order_id);  -- one order per PSP charge
CREATE TABLE processed_webhook (event_id TEXT PRIMARY KEY);  -- webhook replay guard
```
A redelivered `payment.captured` webhook hits the `processed_webhook` PK conflict → ignored, no second credit.

---

## 5. Payment-order state machine (top-up)

```sql
CREATE TABLE payment_order (
  id           UUID PRIMARY KEY,
  user_id      UUID NOT NULL,
  amount_paise BIGINT NOT NULL CHECK (amount_paise > 0),
  status       TEXT NOT NULL CHECK (status IN
                 ('CREATED','PENDING','CAPTURED','SETTLED','FAILED','EXPIRED')),
  psp_order_id TEXT,     -- UNIQUE index above
  idem_key     UUID NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

Allowed transitions (anything else is rejected — enforce in the `UPDATE ... WHERE status = <expected>`, 0 rows = illegal transition):

```
CREATED ──create PSP order──▶ PENDING
PENDING ──webhook captured──▶ CAPTURED   (writes psp_receivable→wallet ledger entry, credits wallet)
PENDING ──webhook failed / timeout──▶ FAILED
PENDING ──no action, TTL 10 min──▶ EXPIRED
CAPTURED ──settlement file match──▶ SETTLED   (writes escrow←psp_receivable ledger entry)
```
Terminal: `SETTLED`, `FAILED`, `EXPIRED`. `CAPTURED` is the only state that has credited the wallet but not yet been proven by settlement — that's the reconciliation target set.

P2P has no state machine: it's one atomic transaction, either commits (`201`) or rolls back (`422`/`409`). No PENDING, because there's no external rail to wait on.

---

## 6. PSP callback + poll fallback (§6/§8)

- **Primary:** PSP **webhook** `payment.captured` / `payment.failed` drives `PENDING→CAPTURED/FAILED`. Verify HMAC signature; dedupe via `processed_webhook` PK.
- **Fallback (webhooks get lost):** a **housekeeping poll** every 2 min queries PSP status for every order stuck in `PENDING` older than 60s. Same transition logic, same idempotent credit (a captured order already credited won't double-credit because the `PENDING→CAPTURED` UPDATE affects 0 rows the second time). Orders `PENDING` > 10 min with no PSP record → `EXPIRED`.

---

## 7. Reconciliation against the settlement file (§9)

Runs against **top-ups only** (P2P is internal, self-consistent by the balanced-entry invariant §3 — no external record to match).

Nightly batch (end-of-day, so **Hadoop-style batch, not Flink** — we don't need real-time recon; §9). Steps:
1. **Normalize** the PSP file: amounts → paise, timestamps → UTC, PSP txn id → our `psp_order_id` (§9 normalization: `2022/01/01` vs `Jan 1, 2022` classes of break).
2. Match each settlement-file row to a `CAPTURED` `payment_order` by `psp_order_id` + `amount_paise`.
3. On match: `CAPTURED→SETTLED` and post the `bank_escrow ← psp_receivable` ledger entry (real cash now in escrow).
4. Assert the two ledger invariants from §3 (per-txn debits==credits; wallet==ledger).

Break handling:
- **Cut-off / timezone break (§9):** an order captured at `23:59:55 IST` may land in *tomorrow's* settlement file. Do **not** flag as discrepancy → mark `TEMPORARY_BREAK`, retry against next cycle; clear if it matches. Only a break unresolved after N cycles becomes a real `DISCREPANCY` alert.
- Settlement row with no `CAPTURED` order → PSP credited us for something we don't know → investigate (possible lost webhook that poll also missed).
- `CAPTURED` order with no settlement row after 2 cycles → PSP says paid but no cash → escalate; wallet may need clawback.

Reconcile-break states: `MATCHED` | `TEMPORARY_BREAK` | `DISCREPANCY`.

---

## 8. Hotspot accounts (§11) — deferred

P2P/top-up to normal users won't contend. The one hotspot risk: a single "cashback" or "merchant" wallet receiving thousands of concurrent credits melts under the row lock on `wallet.balance_paise`.

`// ponytail: default single-row lock on wallet.balance_paise. Ships fine for launch. When one account shows lock contention (a promo payout wallet), split it into sub-accounts (§11) — lock one shard, sum shards for true balance. Don't build sharding speculatively.`

Add sub-account splitting **when** a specific account demonstrably serializes; not before.

## 9. FX — not applicable

Single currency (INR). No FX legs, no funding pool. If you later add cross-border top-up, revisit §15 (record both legs + rate, pre-funded pool).

---

## Checklist coverage
- Rail: UPI for top-up (real-time, §6), internal ledger for P2P; settlement timing acknowledged (webhook ≠ settled, psp_receivable held until file).
- Held/provisional vs settled: `CAPTURED` (wallet credited, receivable open) vs `SETTLED` (escrow funded).
- Idempotency: client UUID in `Idempotency-Key` header + `idempotency_key` PK store + `psp_order_id` UNIQUE + `processed_webhook` PK.
- Double-entry immutable `ledger_entry` separate from mutable `wallet`; balanced-txn + wallet==ledger invariants with their check queries.
- Reconciliation batch vs PSP settlement file with temporary-break (cut-off) handling.
- Pay-in (top-up) and P2P modeled as separate flows; pay-out (withdrawal) noted as future UPI leg.
- Webhook primary + 2-min poll fallback + expiry.
- Hotspot deferred with named upgrade path; FX N/A.
```

---
name: design-a-payment-flow
description: 'Use when a user is designing a payment / money-movement flow and needs a design — not just a concept explained. Triggers on: "design the checkout/charge flow", choosing rails (card/ACH/UPI/wallet/scan-to-pay), ensuring idempotency / no double-charge, reconciliation and ledger design, handling an external PSP (webhooks), payouts, hotspot accounts, or FX. Fires even for one decision (e.g. "how do I avoid double-charging on retry?", "card or ACH for this?"). Do NOT use for explaining a payments concept in the abstract (use payment-and-fintech), or integrating one specific SDK.'
---
# Design a Payment Flow

## When to use / when not to
- USE when you are designing a new money-movement path: taking a payment in, paying a party out, or moving funds across banks/currencies — and need to pick a rail, guarantee no double-charge, and reconcile.
- USE when integrating an external PSP (PayPal/Stripe/Adyen) and deciding callback vs polling, ledger shape, and settlement handling.
- NOT for a pure concept question ("what is interchange?", "how does SWIFT ACK work?") — read `../knowledge/payment-and-fintech.md` directly instead.
- NOT for the trading/e-commerce-catalog parts of the doc unless payment is the node in question.

## Inputs to gather first
1. Geography of payer and payee (US / India / cross-border / crypto) — drives the rail.
2. Direction: pay-in, pay-out, or both (they are separate flows; see doc §7 money-movement).
3. Latency need: instant vs next-day acceptable.
4. Amount profile: low-value retail vs high-value; single vs many concurrent (hotspot risk).
5. Same or different currency (FX needed?).
6. Who holds balances: you (wallet/ledger) or only the PSP.
7. Expected retry/failure surface (mobile clients, flaky networks).

## Decision procedure

### 1. Select the rail (doc §1,4,5,6,12,13,16 — payment-system flows)
Pick by geography → speed → cost, using the doc's actual flows:
- **Card / VISA** (§1,2): global, cardholder-present or online. Real-time **authorization** (funds frozen) but money moves at **end-of-day capture & settlement**. Fee stack (§2): merchant discount fee = interchange ($1.75 of $100 to issuer) + acquiring markup ($0.25) + network assessment (VISA 0.11% + $0.0195/swipe). Use when you need broad acceptance and can tolerate deferred settlement.
- **ACH** (§4): US retail, batched, **next-day** (Same-Day ACH since 2018). Hard **7 PM Day-1 cut-off** → operator (FedACH/EPN) clears ~midnight → RDFI credits 6 AM Day-2. Only banks initiate directly (via ODFI). Use for payroll/recurring low-value; never promise instant funds.
- **UPI** (§6): India, **real-time**. NPCI switch resolves a **VPA** (`bob@axis`) → account across acquiring/issuing banks; PIN 2FA at issuer. Use for instant Indian retail with interoperability and no exposed account numbers.
- **SWIFT** (§5): cross-border **messaging, not money** — store-and-forward with per-hop ACK/NAK (send) and UAK/UNK (delivery). Settlement rides a separate rail; reconcile the message trail against it. Use for international bank-to-bank.
- **Wallet / scan-to-pay** (§12,13): digital wallet + QR. Choose the mode from the 2×2: consumer- vs merchant-presented, dynamic vs static. Prefer **dynamic QR** (amount bound server-side, short-lived) for variable amounts; static QR is a cheap sticker but payer-enters-amount (error/fraud prone).
- **Blockchain wallet** (§16): one self-custody address, near-real-time on-chain confirmation, settlement = record (no end-of-day gap). Key management is the whole security surface.

### 2. Lay out actors & steps of the chosen flow — in-flow vs settlement (doc §1,7,8)
Separate the **information flow** (instructions, instant-looking) from the **fund flow** (real money between reserves, end-of-day) — doc §7.
- Card: Cardholder → Merchant/POS → Acquiring bank → Card network → Issuing bank. Auth freezes funds in real time; **capture & settlement** moves money in batches end-of-day. Model held/frozen funds separately from settled — auth success ≠ money received (§1).
- Money movement (§7): **clearing** = compute who owes whom (netting), **settlement** = money moves between pre-deposited reserves at the settlement bank. Balances are provisional until settlement.
- Internal decomposition (§8): payment **event** (one checkout) → many payment **orders** (per seller/PSP). Payment service → payment **executor** → external PSP. This enables partial success and per-order idempotency.

### 3. Avoid double payment — exactly-once (doc §10)
Exactly-once = at-least-once AND at-most-once. You need BOTH halves; retry without idempotency double-charges.
- **At-least-once:** client retries on network error/timeout.
- **At-most-once:** client generates a unique **idempotency key (UUID**, per Stripe/PayPal) BEFORE the first attempt, sends it in the HTTP header `idempotency-key: <value>`, so retries carry the same key.
- Server persists `key → result`; on a repeat key, return the stored result instead of re-executing. Scope the key **per payment order** (§8), set a sensible expiry.

### 4. Design reconciliation (doc §9)
Because info flow and fund flow are async, reconciliation is mandatory, not optional.
- **Ledger = double-entry bookkeeping**: every transaction is a balanced debit + credit (buyer debit $200, seller credit $200). This makes discrepancies detectable. Ledger is append-only/immutable; **wallet** (balances) is a separate service (§8).
- Reconcile internal ledger/wallet against the external PSP **settlement file** (nightly). Decide **inside vs outside** the boundary: everything inside must match the outside settlement file.
- Handle known break causes: **normalize** formats (`2022/01/01` vs `Jan 1, 2022`); pick **streaming (Flink)** for near-real-time or **batch (Hadoop)** for end-of-day; treat cut-off/timezone mismatches (23:59:55 internal vs 00:00:30 external) as a **temporary break → retry next cycle**, not a false discrepancy.

### 5. Money movement: pay-in vs pay-out (doc §7)
Design them as two distinct flows:
- **Pay-in** (Bob → Amazon): PSP transfers on payer's behalf to merchant's bank; both banks statement the clearing institution → net → settlement bank moves reserves.
- **Pay-out** (Amazon → seller): transfer request recorded at both banks but **no real money moves yet**; clearing nets, then settlement bank moves reserves.
- In both, info flow makes money "appear" moved instantly; real transfer is end-of-day. Net at the clearing layer to cut settlement volume.

### 6. Handle the external PSP (doc §8)
- Payment executor calls the PSP to finish the charge; the PSP is the external boundary (§8 Inside/Outside).
- Primary completion signal: PSP **webhook callback** marks the order paid (as in scan-to-pay §12, where the PSP gateway flips state and notifies both parties).
- **Fallback:** a **housekeeping poll** — periodically query PSP status for orders stuck pending, since webhooks can be lost. Reconcile all of it against the nightly settlement file.

### 7. Hotspot accounts (doc §11) — only if a single account sees many concurrent updates
Default row lock on a balance serializes writes → bottleneck (e.g., big merchant on Prime Day). Options in preference order:
- **Split into sub-accounts** — locks one shard, others stay writable; sum shards for true balance. Best for durable accurate balances under load.
- **Cache-first** — absorb updates in memory, persist async; trades consistency for throughput, pair with reconciliation.
- **Rate limit** — cheapest/bluntest backstop; degrades UX. Not the primary strategy.

### 8. Foreign exchange (doc §15) — only if payer/payee currencies differ
- Convert as a distinct step with its own rate/spread (100 USD → 88 EUR); record **both legs and the rate** for reconciliation.
- Use a pre-funded **funding pool** at the retail layer to settle FX instantly for the user while sourcing currency in bulk upstream (wholesale → top-level). Model the pool balance and its replenishment threshold.

## Checklist
- [ ] Rail chosen by geography/speed/cost, with its real settlement timing acknowledged.
- [ ] Held/frozen vs settled funds modeled separately (auth ≠ captured).
- [ ] Idempotency key (UUID, client-generated, in header) + server key→result store.
- [ ] Double-entry ledger (immutable) separate from wallet (balances).
- [ ] Reconciliation against the PSP settlement file, with temporary-break handling.
- [ ] Pay-in and pay-out modeled as separate info/fund flows.
- [ ] PSP webhook callback + housekeeping poll fallback.
- [ ] Hotspot strategy if any account is high-contention.
- [ ] FX legs + rate recorded if multi-currency.

## Common pitfalls
- Treating authorization success as money received — it can still fail capture/settlement (§1).
- Retry without idempotency → double charge (§10).
- Promising instant funds on a batched rail (ACH next-day, card end-of-day) (§1,4).
- Trusting the amount decoded from a static QR client-side instead of the server-authoritative amount (§12,13).
- Reconciliation as an afterthought — the async info/fund gap requires it as a first-class subsystem (§7,9).
- Ignoring cut-off/timezone breaks and flagging them as real discrepancies (§9).
- Single row-lock balance melting under a promotion (§11).

## Deeper reference
Read `../knowledge/payment-and-fintech.md`:
- **Rails / flows:** §1 VISA, §2 economics, §4 ACH, §5 SWIFT, §6 UPI, §12–13 QR/scan-to-pay, §16 blockchain wallet.
- **Payment-system architecture:** §8 (payment service / executor / wallet / ledger).
- **Double-payment:** §10 (retry + idempotency / exactly-once).
- **Reconciliation:** §9 (double-entry, settlement file, breaks).
- **Money-movement:** §7 (clearing/settlement, info vs fund flow, pay-in/pay-out).
- **Scaling & FX:** §11 hotspot accounts, §15 foreign exchange.

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output
Produce a short design doc: chosen rail + why (geography/speed/cost); actor/step diagram split into in-flow vs settlement; idempotency scheme; ledger + reconciliation plan against the settlement file; PSP callback + poll fallback; and hotspot/FX notes if applicable. Ground every actor, step, and fee in the doc — do not invent flow steps.

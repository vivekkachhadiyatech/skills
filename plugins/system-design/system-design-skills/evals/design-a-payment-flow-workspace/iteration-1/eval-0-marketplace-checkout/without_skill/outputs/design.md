# Marketplace Checkout Payment Flow — Design

Buyer pays by card → we hold funds → later payout to seller minus platform fee.
Assumes a PSP that supports auth/capture split and delayed transfers (Stripe Connect, Adyen for Platforms, Braintree). Design is PSP-agnostic; concrete field names use Stripe-style terms.

## 1. Roles & money model

- **Buyer** — cardholder, pays gross amount.
- **Seller** — connected/sub-merchant account, receives net.
- **Platform (us)** — takes fee, is merchant of record for the charge.
- **PSP** — VISA/MC network access, holds funds until settlement, moves money on our instruction.

We use the PSP's **separate charges + transfers** model, not "destination charges", so the platform controls timing of the payout independently of the capture. Funds land in the platform balance on capture; we `Transfer` to the seller later minus the fee.

```
gross = item price
fee   = platform_fee(gross)     # e.g. 10% + $0.30
net   = gross - fee - psp_fee   # psp_fee is on the platform, or passed through — decide per contract
```

## 2. Lifecycle: authorization → capture → settlement

Three distinct events. Do not collapse them.

| Stage | What happens | Money moved? | Our state |
|-------|-------------|--------------|-----------|
| **Authorization** | PSP asks issuer to hold `gross` on the card. Reversible, expires in ~5–7 days. | No (hold only) | `AUTHORIZED` |
| **Capture** | We tell PSP "take the held funds". | Yes, into PSP/platform balance | `CAPTURED` |
| **Settlement** | PSP nets the day's captures and wires to platform bank account (T+1/T+2). | Yes, to our bank | tracked via PSP payout report, not per-order |
| **Transfer/Payout** | We move `net` to seller's connected account. | Yes, platform→seller | `PAID_OUT` |

**When to capture — pick per marketplace type:**
- **Auth now, capture on fulfillment** (default for physical goods / services): authorize at checkout, capture when seller confirms/ships. Avoids charging for orders that can't be fulfilled. Must capture within the auth window or re-auth.
- **Auth + immediate capture** (digital goods, instant delivery): single `capture: true` charge. Simpler, refund instead of void if it falls through.

**Void vs refund:** before capture → **void** the authorization (releases hold, no money moved, no fees). After capture → **refund** (money moves back, may cost fees). Cheaper and cleaner to void; that's the reason for the auth/capture split.

**Payout hold:** don't transfer to seller at capture time. Hold `net` until a policy window passes (delivery confirmed / return window closed) to cover chargebacks and refunds. Chargeback on already-paid-out funds = clawback headache.

## 3. State machine

```
CREATED ──auth──> AUTHORIZED ──capture──> CAPTURED ──(hold window)──> RELEASABLE ──transfer──> PAID_OUT
   │                  │                       │                                                    │
   │                  └──void──> VOIDED       └──refund──> REFUNDED                                └─chargeback─> CLAWED_BACK
   └──auth fail──> FAILED
```

Persist state transitions in a `payment_events` append-only log (event id, order id, from→to, PSP ref, amount, timestamp). This log is the source of truth for reconciliation and disputes.

## 4. No double-charge on client retries — idempotency

The core risk: client submits, network drops the response, client retries, buyer gets charged twice.

**Two layers:**

**Layer A — our API is idempotent.** Client generates an `Idempotency-Key` (UUID) per checkout attempt and sends it on the create-payment request. We store `(idempotency_key → order_id, response)` unique-indexed.
- First request with a key: process, store the result.
- Any retry with the same key: return the stored response, do not re-charge.
- Key is tied to the request body hash; same key + different body = 422 (client bug, don't silently serve stale).

```sql
-- unique index is the actual guard; the app check is just a fast path
CREATE UNIQUE INDEX ux_idem ON payment_attempts (idempotency_key);
```
Insert the row first; a duplicate insert throws → we know it's a retry → return stored response. The DB constraint, not application logic, is what prevents the race between two concurrent retries.

**Layer B — pass idempotency through to the PSP.** Every PSP call (authorize, capture, transfer) carries its own idempotency key derived deterministically from our order id + operation, e.g. `capture:{order_id}`. So even if *our* retry logic re-fires, the PSP dedupes. Stripe/Adyen both support this natively — use it, don't build dedup on top.

Result: buyer can mash the button, the client can retry on timeout, our server can retry the PSP — at most one authorization exists per checkout attempt.

## 5. Webhooks / PSP callbacks

Card outcomes are asynchronous. The HTTP response to your capture call is **not** the final word — 3DS challenges, delayed captures, disputes, and payouts all arrive as webhooks. Treat webhooks as the authoritative signal, the synchronous API response as an optimistic hint.

**Handling rules:**
1. **Verify the signature** on every webhook (HMAC with the PSP signing secret). Reject unsigned/invalid — the endpoint is public.
2. **Return 2xx fast.** Ack within the PSP timeout (~10–20s), then process async off a queue. Slow handlers → PSP marks delivery failed → retries → duplicate processing.
3. **Idempotent processing.** PSPs deliver at-least-once and will replay. Dedupe on the PSP event id (store seen ids, ignore repeats). Same guard pattern as §4: unique index on event id.
4. **Out-of-order tolerant.** `captured` can arrive before `authorized` under retries. Drive state off the event type against the current state machine (§3); ignore transitions that don't apply rather than forcing them.
5. **Don't trust webhook amounts blindly** — reconcile against what we recorded for that order; alert on mismatch.

**Events we subscribe to:** `payment_intent.succeeded`, `payment_intent.payment_failed`, `charge.captured`, `charge.refunded`, `charge.dispute.created`, `transfer.paid`, `payout.paid`, `payout.failed`.

**Reconciling sync vs async:** the synchronous capture call updates state optimistically to `CAPTURED`; the `charge.captured` webhook confirms it. If the sync call times out (we never learn the result), a reconciliation sweep (§6) or the webhook fills the gap. Never leave an order stuck because one channel dropped.

## 6. Reconciliation against the PSP

Two independent ledgers must agree: **our DB** and **the PSP's records**. They drift (dropped webhooks, timed-out calls, PSP-side fees). Reconcile daily; don't wait for a customer complaint.

**Daily batch job:**
1. Pull the PSP's **settlement/balance-transactions report** for the prior day (charges, refunds, transfers, fees, payouts).
2. For each PSP line item, match to our `payment_events` by PSP ref id.
3. Classify each into buckets:
   - **Matched** — amounts and state agree. Done.
   - **In PSP, not in us** — we missed a webhook / dropped a response. Backfill our state from the PSP record.
   - **In us, not in PSP** — we recorded a capture the PSP never did (e.g. optimistic update after a timeout that actually failed). Roll our state back / re-drive.
   - **Amount mismatch** — fee/FX/partial-refund discrepancy. Flag for manual review.
4. Reconcile the **payout total**: sum of our `net` per settled order + platform fee retained + PSP fees == the PSP payout wired to our bank. This is the money-actually-in-the-bank check.

**Store the PSP's fee per transaction** (from the balance-transaction record) so `net` uses actuals, not our estimate. Estimated fees cause slow-drift reconciliation breaks.

**Alerting:** any unmatched item older than 24h, or any amount mismatch, pages the on-call. Auto-heal the safe cases (missed webhook backfill); require a human for money-doesn't-add-up cases.

## 7. Failure handling summary

| Failure | Handling |
|---------|----------|
| Auth declined | Return decline to buyer, state `FAILED`, no retry (issuer said no). |
| Capture call times out | Idempotent retry with same PSP key; confirm via webhook + recon sweep. |
| Duplicate client submit | Idempotency key returns first result (§4). |
| Missed webhook | Recon backfills next day; critical events also polled. |
| Refund after payout | Clawback from seller's next payout / balance; that's why we hold (§2). |
| Chargeback | `dispute.created` webhook → freeze related payout, gather evidence, debit seller. |

## 8. What we deliberately skip (for now)

- **Own stored PAN / tokenization** — PSP-hosted fields (Stripe Elements). Keeps us out of full PCI-DSS scope. Add a vault only if we ever go multi-PSP.
- **Multi-currency / FX** — single currency v1. The balance-transaction fee capture (§6) already leaves room to add FX later.
- **Split payments across multiple sellers per checkout** — one seller per order v1; the transfer model already generalizes to N transfers per charge when needed.
- **Saved cards / subscriptions** — out of scope for one-off marketplace checkout.

The load-bearing decisions: separate charges+transfers (control payout timing), auth/capture split (cheap voids, fulfillment-gated capture), DB-unique-index idempotency at both our API and the PSP, webhooks as source of truth, and a daily three-way reconciliation (our DB ↔ PSP txns ↔ bank payout).

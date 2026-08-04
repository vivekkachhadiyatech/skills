# Marketplace Checkout Payment Flow — Design

Buyer pays by card → we hold funds → later payout to seller minus platform fee.
Assumes a PSP that supports separate charges + transfers/payouts (Stripe Connect
style, or Adyen for Platforms). This design is PSP-agnostic where possible and
names the PSP-specific piece explicitly.

---

## 1. Money model: authorization → capture → settlement → payout

Four distinct states. Do not collapse them.

| Stage | What happens | Money moved? | Who triggers |
|-------|--------------|--------------|--------------|
| **Authorization** | PSP asks issuer to hold funds on buyer's card. Reversible, expires (~7 days). | No — hold only | Us, at checkout |
| **Capture** | We tell PSP to actually pull the authorized funds. | Yes — buyer → PSP | Us, when order is confirmed/fulfilled |
| **Settlement** | PSP nets the day's captures and deposits to our platform balance (T+1/T+2). | Yes — PSP → our balance | PSP, batched |
| **Payout** | We instruct PSP to transfer (order − fee) to the seller's connected account. | Yes — our balance → seller | Us, per payout schedule |

**Auth-then-capture vs auth+capture in one shot.**
- Physical goods / anything with fulfillment delay → **auth at checkout, capture at
  fulfillment**. Don't charge for something you haven't shipped; auth reserves the
  money without a refund liability.
- Instant digital delivery → **capture immediately** (auth+capture same call).

**Reauthorization.** Auth holds expire (~7 days card, shorter for some issuers). If
fulfillment can exceed the window, either capture within it or reauthorize. Track
`auth_expires_at` and run a sweep that flags orders approaching expiry.

**Fee split — separate charge + transfer (recommended over destination charges).**
- Charge the full order amount to our platform account.
- After settlement, run a separate **transfer** of `amount − platform_fee` to the
  seller's connected account.
- Why separate over destination charges: refunds, disputes, and multi-seller carts
  are far cleaner when the platform holds funds first and pays out on its own
  schedule. Platform fee is just `full_amount − transfer_amount`; store it explicitly.

---

## 2. Idempotency — no double charge on client retries

The buyer's phone drops the response after we authorized. They retry. We must
**not** create a second authorization.

### Idempotency key
- Client generates a UUID **per checkout attempt** (one cart → one key), sends it as
  `Idempotency-Key` header. The key survives retries of the *same* attempt.
- We store it and scope it to the buyer to prevent cross-account collision.

### Server-side table
```
idempotency_keys(
  key            text primary key,
  buyer_id       uuid not null,
  request_hash   text not null,     -- hash of amount+cart+seller
  status         text not null,     -- in_progress | done
  response_body  jsonb,             -- cached response to replay
  charge_id      text,              -- our internal payment id
  created_at     timestamptz,
  expires_at     timestamptz        -- ~24h
)
```

### Request handling
1. `INSERT ... ON CONFLICT (key) DO NOTHING`.
   - **Insert won** → we're first. Proceed to call PSP.
   - **Conflict** → key exists:
     - `status = done` → **replay `response_body`**. No PSP call. Return same result.
     - `status = in_progress` → concurrent duplicate. Return `409` (client retries) or
       block briefly then replay. Never start a second PSP call.
2. **Guard against replay-with-different-body**: if incoming `request_hash` ≠ stored
   hash for the same key → `422`. Same key must mean same request.
3. On success, write `response_body` + `charge_id`, set `status = done`.

### Double-safety: pass the key to the PSP too
Every major PSP accepts its own idempotency key on the charge/auth call. Pass ours
through. Even if our row-lock logic has a gap, the PSP dedupes and returns the
original authorization instead of creating a second one. **Belt and suspenders — the
PSP key is the real guarantee against a double charge; our table is the fast path and
the audit record.**

### The write-after-PSP crash window
If we call the PSP, it succeeds, and we crash before writing `charge_id`:
- Row is still `in_progress`. Reconciliation (§4) and a `GET /payments?idempotency_key=`
  probe against the PSP recover the real `charge_id`. Because we sent the PSP our key,
  the PSP holds exactly one charge for it — safe to re-query and adopt.

---

## 3. Ledger — the source of truth (not the PSP)

Double-entry ledger. Every money event = balanced debits/credits. The ledger is
append-only; you never UPDATE a posted entry, you post a compensating one.

```
ledger_entries(
  id, txn_id, account, direction (debit|credit),
  amount_minor int, currency, ref_type, ref_id, created_at
)
```
Accounts: `buyer_receivable`, `platform_cash`, `platform_fee_revenue`,
`seller_payable:{seller_id}`, `psp_clearing`.

Example — order of $100, fee $10:
- **Capture:** debit `psp_clearing` 100, credit `buyer_receivable` 100.
- **Settlement:** debit `platform_cash` 100, credit `psp_clearing` 100.
- **Fee + payable split:** debit `buyer_receivable` 100; credit `platform_fee_revenue` 10, credit `seller_payable:S` 90.
- **Payout:** debit `seller_payable:S` 90, credit `platform_cash` 90.

`seller_payable` balance = what we owe each seller right now. Payout job drains it.

**Payment state machine** (drives the ledger; every transition is logged):
`initiated → authorized → captured → settled → paid_out`
plus branches: `auth_failed`, `capture_failed`, `refunded`, `disputed`, `payout_failed`.

---

## 4. Reconciliation against the PSP

**Principle: the PSP is the authority on what actually moved; our ledger is the
authority on what we *intended*. Reconciliation finds the delta.** Do not trust our
own state alone, and do not trust webhooks alone.

### Daily recon job
1. Pull the PSP settlement/balance report for date D (Ber report, Stripe balance
   transactions, Adyen settlement detail — all downloadable).
2. For each PSP line, match on our stored `charge_id` / `transfer_id`.
3. Classify:
   - **Matched, amounts equal** → mark `reconciled`.
   - **In PSP, not in us** → orphan charge. Likely the §2 crash window or a missed
     webhook. Adopt it: create/repair our record.
   - **In us, not in PSP** → we think we charged but PSP has nothing. Investigate;
     usually a stuck `in_progress` that never actually hit the PSP → cancel.
   - **Amount mismatch** → fees/FX/partial refund we didn't record. Post the delta.
4. Emit metrics: unmatched count, unmatched $ amount, oldest unmatched age. **Alert
   if any unmatched line is older than 48h** — that's real money unaccounted for.

Reconciliation is the safety net that makes webhook loss survivable: even if we drop
every webhook for a day, the daily report catches up the truth.

---

## 5. PSP webhooks / callbacks

Webhooks are **asynchronous truth pushes** (capture succeeded, dispute opened, payout
paid/failed, refund completed). Treat them as advisory-but-authoritative: they tell us
state changed, but they are unreliable in delivery.

### Rules
1. **Verify the signature.** Every PSP signs webhooks (HMAC with your endpoint
   secret). Reject unsigned/invalid — this is the security boundary; an unverified
   webhook could move money.
2. **Idempotent processing.** Store `webhook_events(event_id primary key, ...)`.
   `INSERT ON CONFLICT DO NOTHING`; if the event_id already exists, ack `200` and stop.
   PSPs deliver at-least-once — you *will* get duplicates.
3. **Ack fast, process async.** Return `200` within the PSP's timeout (~5–20s) *after*
   durably persisting the raw event. Do the ledger work in a worker off a queue. Slow
   processing → PSP retries → duplicate storms.
4. **Ordering is not guaranteed.** `payout.paid` can arrive before `payout.created`.
   Make handlers order-independent: key off object state, not event sequence. Ignore
   an event that would move state backward.
5. **Never treat webhook absence as failure.** A missing `capture.succeeded` doesn't
   mean it failed — it means we don't know yet. The daily recon (§4) and an active
   `GET` poll on aging pending payments resolve it. Belt-and-suspenders again:
   webhook = fast path, poll + recon = guarantee.
6. **Retry endpoint hardening.** If our worker throws, return `5xx` so the PSP retries;
   but cap our own downstream retries and dead-letter after N attempts for manual review.

### Events we care about
`payment_intent.succeeded` / `charge.captured`, `charge.refunded`,
`charge.dispute.created`, `payout.paid`, `payout.failed`, `transfer.failed`.

---

## 6. End-to-end sequence

```
Buyer          Our API                 Ledger        PSP
  | checkout(cart, Idempotency-Key)     |             |
  |------------------------------------>|             |
  |            insert idem key (win)     |             |
  |            create payment=initiated  |             |
  |            authorize(amount, psp_key)------------->| hold funds
  |            <----- auth_id -----------|<------------|
  |            payment=authorized         post(auth)   |
  |<-- 200 {payment_id, status} ---------|             |
  | (retry? same key -> replay cached response, no 2nd auth)
  |                                      |             |
  | ... fulfillment ...                  |             |
  |            capture(auth_id, psp_key)-------------->| pull funds
  |            webhook: charge.captured  |<------------|
  |            verify sig, dedupe, post capture         |
  |                                      |             |
  | ... T+1 ...                          |             |
  |            webhook: settlement / recon report      |
  |            post settlement, split fee+payable       |
  |                                      |             |
  | ... payout schedule ...             |             |
  |            transfer(seller, amount-fee, psp_key)-->| pay seller
  |            webhook: payout.paid -> post payout      |
```

---

## 7. Refunds & disputes (don't skip — they invert the flow)

- **Refund before payout:** reverse the capture (or refund the charge), reverse
  `buyer_receivable`/`seller_payable`/`fee` postings. Seller never got paid → clean.
- **Refund after payout:** money already left to the seller. Either claw back from the
  seller's connected balance (PSP supports negative balance / transfer reversal) or
  debit `seller_payable` on their next payout. Record it; never silently eat it.
- **Dispute/chargeback:** issuer pulls funds + a fee. Post debit immediately on
  `dispute.created`; reverse if we win. Decide policy: does the seller bear the
  chargeback? Usually yes — debit `seller_payable`.

---

## 8. What we are deliberately NOT building yet

- **Multi-currency / FX.** Single currency assumed. Add per-currency ledger accounts
  and an FX-rate snapshot at capture time when a second currency appears.
- **Partial captures / partial refunds** beyond amount-delta posting — add when the
  product needs split shipments.
- **Hotspot/high-throughput seller-payable contention.** The `seller_payable` row is a
  write hotspot at scale; shard by seller or batch-post. Not needed until payout volume
  proves it. // ponytail: single row per seller now, shard when contention shows up.
- **A custom cache/queue.** Use the PSP's webhook retries + a standard queue (SQS/etc);
  don't build bespoke delivery infra.

---

## 9. Team checklist

- [ ] `idempotency_keys` table + `INSERT ON CONFLICT` handler, key passed through to PSP.
- [ ] Double-entry `ledger_entries`, append-only, balanced-post assertion.
- [ ] Payment state machine + transition log.
- [ ] Auth/capture split wired to fulfillment; `auth_expires_at` sweep.
- [ ] Separate charge + transfer for fee split.
- [ ] Signed, idempotent, ack-fast-process-async webhook endpoint + `webhook_events` dedupe table.
- [ ] Daily PSP recon job with unmatched-$ + oldest-unmatched-age alerts (>48h pages).
- [ ] Active poll on aging pending payments (webhook-loss fallback).
- [ ] Refund/dispute reversal postings + seller claw-back policy.
```

**Invariant to test first:** post a duplicate checkout with the same idempotency key
and assert exactly one PSP authorization exists and both responses are identical.

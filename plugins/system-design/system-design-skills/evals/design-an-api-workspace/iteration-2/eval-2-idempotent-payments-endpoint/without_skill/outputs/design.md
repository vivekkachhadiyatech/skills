# POST /v1/charges — Idempotent Payment Endpoint

## Idempotency (the core requirement)

Client generates a UUIDv4 **once per logical charge attempt** and sends it in the `Idempotency-Key` header. The same key is reused on every retry of that same charge; a genuinely new charge gets a new key.

Server-side flow, all inside one DB transaction where possible:

1. `INSERT` a row into `idempotency_keys` with `UNIQUE(key, merchant_id)`.
   - Insert wins → this is the first time we've seen this key. Proceed to charge.
   - Insert hits a duplicate-key violation → we've seen it. Go to step 4.
2. Store the **request fingerprint** (SHA-256 of the canonical request body) on the row.
3. Once the charge resolves, store the final `status_code` + response body JSON on the row.
4. On duplicate: if the row's fingerprint ≠ the current request's fingerprint → the client reused a key for a different payload. Return `422`. Otherwise replay the stored response verbatim (same status, same body).

Two states matter while in-flight: a row exists but the charge hasn't finished (concurrent retry arrived before the first completed). Handle with a row lock / status column (`in_progress`); a second request seeing `in_progress` returns `409 Conflict` with `Retry-After` so the client backs off rather than issuing a parallel charge.

```
idempotency_keys
  key           text
  merchant_id   text
  fingerprint   text          -- sha256 of canonical body
  status        enum(in_progress, completed)
  response_code int
  response_body jsonb
  created_at    timestamptz
  PRIMARY KEY (merchant_id, key)
```

Keys expire after 24h (a retry after that long is not a network retry — it's a new intent). Cleanup via TTL / partition drop.

> The PSP call itself must also be idempotent: pass the same `Idempotency-Key` (or a derived key) downstream to Stripe/Adyen so even our own retries into the processor don't double-charge. Idempotency is end-to-end or it's nothing.

## Request

```
POST /v1/charges
Authorization: Bearer <token>
Idempotency-Key: 5f3e...uuid
Content-Type: application/json

{
  "amount": 4999,              // integer, minor units (cents). No floats.
  "currency": "USD",
  "source": "pm_1abc",         // tokenized payment method, never raw PAN
  "customer_id": "cus_123",
  "description": "Order #8842",
  "metadata": { "order_id": "8842" }
}
```

Amount in integer minor units — floats for money are a bug waiting to happen.

## Response (success)

```
201 Created
{
  "id": "ch_9xyz",
  "status": "succeeded",       // succeeded | pending | failed
  "amount": 4999,
  "currency": "USD",
  "customer_id": "cus_123",
  "created_at": "2026-07-16T10:00:00Z"
}
```

## Status codes

| Case | Code | Notes |
|------|------|-------|
| Charge created | `201 Created` | fresh charge, money moved |
| Duplicate retry, same payload | `201` (or `200`) | **replay stored response**, do not re-charge |
| Idempotency key reused with different body | `422 Unprocessable Entity` | fingerprint mismatch |
| Missing `Idempotency-Key` header | `400 Bad Request` | require it; don't silently allow non-idempotent charges |
| Validation error (bad amount, unknown currency, missing field) | `422` | body lists field errors |
| Concurrent retry, first still in flight | `409 Conflict` + `Retry-After` | client backs off |
| Auth missing/invalid | `401 Unauthorized` | |
| Authenticated but not allowed to charge this customer/merchant | `403 Forbidden` | |
| Rate limited | `429 Too Many Requests` + `Retry-After` | |
| Downstream PSP timeout / 5xx / network failure | `502` / `503` + `Retry-After` | **transient — safe for client to retry with same key** |
| Card declined by issuer | `402 Payment Required` | terminal decline; body has decline reason. Not a retry case. |

Key distinction on failures: a **declined card is a settled outcome** (`402`, don't retry), while a **PSP outage is transient** (`5xx`, retry with the same key). Getting these two confused is how you either double-charge or drop a payment.

Error body shape:

```
{ "error": { "code": "card_declined", "message": "...", "decline_code": "insufficient_funds",
             "fields": [{ "name": "amount", "issue": "must be > 0" }] } }
```

## Security

- **TLS only** (HTTPS), HSTS. Reject plaintext.
- **Auth**: OAuth2 client-credentials bearer token or scoped API key (`charges:write`). Server-to-server, so no cookies/CSRF concerns; do enforce that the token's merchant matches the target.
- **Authz**: token scope must permit charging *this* customer/merchant → else `403`.
- **Never touch raw card data.** Accept only PSP-issued tokens (`pm_...`) so you stay out of PCI-DSS scope. Raw PAN in a request body = compliance incident.
- **Idempotency key is namespaced per merchant** — one merchant can't replay or probe another's charges.
- **Rate limit + amount ceiling** per key/merchant to blunt abuse and runaway retries.
- **Idempotency also caps replay/tampering**: because the fingerprint is checked, a proxy can't quietly alter the amount and reuse the key.
- Log the key, merchant, and outcome for reconciliation; never log the token secret or full response body with PII in plaintext.

---
skipped: multi-currency FX, partial captures, webhooks/async settlement, ledger design — add when the flow actually needs auth-then-capture or async PSPs.

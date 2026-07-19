# Idempotent Charge Endpoint

## Endpoint

```
POST /v1/charges
```

Charges a customer. Safe to retry on network failure without double-charging.

## Idempotency

**Client sends an `Idempotency-Key` header** (a client-generated UUIDv4) that is unique per logical charge attempt. Retries of the *same* charge reuse the *same* key.

```
Idempotency-Key: 6f1a2b3c-...-9de4
```

Server-side flow:

1. On request, `INSERT` a row into an `idempotency_keys` table keyed by `(api_key_id, idempotency_key)` with a **unique constraint**. Store: key, request fingerprint (hash of method + path + body), status (`pending`/`completed`), the eventual response (status code + body), and `created_at`.
2. **First time**: insert succeeds → process the charge → persist the response on the row → return it.
3. **Duplicate**: insert hits the unique constraint → look up the existing row.
   - If `completed` → **replay the stored response verbatim** (same status code, same body).
   - If `pending` → the original is still in flight → return `409 Conflict` (client retries later). This is the concurrent-retry race guard.
4. **Fingerprint mismatch**: same key, *different* request body → return `422` with `idempotency_key_reuse`. Prevents a key being accidentally reused for a different charge.

The insert-and-catch-unique-violation is the atomic gate — no read-then-write TOCTOU. The DB unique index does the locking; no distributed lock needed.

```
-- ponytail: DB unique constraint is the whole idempotency mechanism.
-- No Redis/distributed lock until throughput proves the DB insert is a bottleneck.
CREATE TABLE idempotency_keys (
  api_key_id       text NOT NULL,
  idempotency_key  text NOT NULL,
  request_hash     text NOT NULL,
  status           text NOT NULL,         -- 'pending' | 'completed'
  response_code    int,
  response_body    jsonb,
  charge_id        text,
  created_at       timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (api_key_id, idempotency_key)
);
```

Keys expire after 24h (a nightly job or partial index TTL); a retry after that window is treated as a new charge, which is acceptable because clients don't retry that long.

**Belt-and-suspenders at the money layer**: the actual capture call to the payment processor also passes the same idempotency key (Stripe/Adyen support this), so even a bug in our layer can't double-move money at the rail.

## Request

```http
POST /v1/charges HTTP/1.1
Authorization: Bearer sk_live_...
Idempotency-Key: 6f1a2b3c-...-9de4
Content-Type: application/json

{
  "customer_id": "cus_8823",
  "amount": 4999,                 // integer, minor units (cents). Never floats.
  "currency": "usd",
  "payment_method_id": "pm_4421",
  "description": "Order #1180",
  "metadata": { "order_id": "1180" }
}
```

- `amount` is an integer in the smallest currency unit — no floating point for money.
- `currency` is ISO-4217 lowercase.

## Response

### Success — `201 Created`

```json
{
  "id": "ch_9f2",
  "status": "succeeded",
  "amount": 4999,
  "currency": "usd",
  "customer_id": "cus_8823",
  "created_at": "2026-07-14T10:00:00Z"
}
```

A **duplicate** (retry of a completed charge) returns the **same `201` and identical body**, plus header `Idempotent-Replayed: true` so the client can observe it was a replay.

### Errors

Consistent error envelope:

```json
{
  "error": {
    "type": "validation_error",
    "code": "amount_too_small",
    "message": "amount must be at least 50",
    "param": "amount"
  }
}
```

## Status codes

| Situation | Code | Notes |
|---|---|---|
| Charge created | `201 Created` | |
| Duplicate of a completed charge | `201` + `Idempotent-Replayed: true` | Stored response replayed verbatim |
| Original still processing (retry mid-flight) | `409 Conflict` | Client backs off and retries |
| Same key, different body | `422 Unprocessable Entity` | `idempotency_key_reuse` |
| Missing `Idempotency-Key` header | `400 Bad Request` | Header is required |
| Malformed JSON | `400 Bad Request` | |
| Validation failure (bad amount/currency/missing field) | `422 Unprocessable Entity` | |
| Not authenticated | `401 Unauthorized` | |
| Authenticated but not allowed to charge this customer | `403 Forbidden` | |
| Customer / payment method not found | `404 Not Found` | |
| Charge declined by issuer (insufficient funds, etc.) | `402 Payment Required` | Business decline, **not** a retryable error — body carries `decline_code` |
| Rate limited | `429 Too Many Requests` | `Retry-After` header |
| Our bug | `500 Internal Server Error` | Retryable — key lets client retry safely |
| Payment processor down / timeout | `502` / `503` / `504` | Retryable; `Retry-After` on `503` |

Key distinction: **`402` (declined) is terminal** — retrying with the same idempotency key replays the same decline, it won't magically succeed. **`5xx` is retryable** — that's exactly what idempotency protects.

## Security

- **Transport**: TLS 1.2+ only, HSTS. No plaintext.
- **AuthN**: `Authorization: Bearer <secret API key>`. Keys are stored hashed (Argon2/bcrypt), shown once at creation. Distinct `sk_live_` / `sk_test_` prefixes.
- **AuthZ**: the API key is scoped to a merchant account; the endpoint verifies the `customer_id` and `payment_method_id` belong to that account before charging (else `403`/`404`). Prevents charging someone else's customer.
- **Idempotency scope**: keys are namespaced by `api_key_id`, so one tenant can't collide with or read another's keys.
- **Input validation** at the boundary: strict schema, reject unknown fields, cap `amount`, validate currency enum.
- **Rate limiting** per API key (`429`) to blunt brute-force / abuse.
- **Idempotent processor call**: forward the idempotency key to the payment rail so the no-double-charge guarantee holds end-to-end even under our own retries.
- **Audit log** every charge attempt (who, when, amount, key, result) for reconciliation and dispute handling.

## Self-check

```
# ponytail: the one path that must not break — replay returns identical response, no second charge.
def test_retry_does_not_double_charge():
    key = "idem-1"
    r1 = post_charge(key, amount=4999)
    assert r1.status == 201
    r2 = post_charge(key, amount=4999)          # network-retry replay
    assert r2.status == 201
    assert r2.json["id"] == r1.json["id"]        # same charge, not a new one
    assert r2.headers["Idempotent-Replayed"] == "true"
    assert charges_created_count() == 1          # money moved exactly once

def test_same_key_different_body_rejected():
    post_charge("idem-2", amount=4999)
    r = post_charge("idem-2", amount=100)
    assert r.status == 422
```

---
**Skipped**: distributed lock / Redis (DB unique constraint suffices), async webhook flow, multi-currency FX. Add when scale or product need them.

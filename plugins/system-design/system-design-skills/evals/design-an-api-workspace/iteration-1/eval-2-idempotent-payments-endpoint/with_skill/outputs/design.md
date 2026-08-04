# Design: Idempotent Charge Endpoint

API design decision record for a POST that moves money and is safe to retry.

## Inputs (from skill "Inputs to gather first")
- **Consumers:** first-party server-side callers and/or a mobile/SPA checkout — assumed a mix, so auth must cover both a logged-in user context and machine-to-machine.
- **Who controls both ends:** typically yes (our clients), but treated as a hardened public-facing surface because money moves.
- **Read shape:** single-resource create (a charge), not aggregation → REST, not GraphQL.
- **Real-time:** request/response only. Downstream PSP call may be slow → the endpoint may return async (202) status; no streaming transport needed.
- **Trust boundary:** authenticated caller acting on a customer; downstream is an external Payment Service Provider (PSP).
- **Compliance:** PCI. We never touch raw PAN — the client sends a PSP payment-method token, not a card number.

## 1. Protocol
**REST over HTTPS.** Resource-shaped single create, public-facing, HTTP-native status codes and caching semantics. gRPC/GraphQL add nothing here and gRPC isn't browser-friendly.

## 2. Resource & URL
```
POST /v1/charges
```
- Plural noun, version-first (`/v1/charges`, not `/charges/v1`).
- A charge is a real resource; a successful call yields `GET /v1/charges/{id}` for status polling and reconciliation.
- No verbs in the path (`/chargeCustomer` is wrong).

## 3. Idempotency — the core requirement

Retries must never double-charge. POST is **not** idempotent by default (skill §22: "two identical POSTs duplicate creation"), so we make it idempotent with a client-supplied key (skill §5 idempotency rule: `POST /carts {requestId: 4321}`).

**Mechanism:**
1. Client generates a unique **`Idempotency-Key`** (UUIDv4) per logical charge attempt and sends it as a header. The *same* key is reused for every network retry of that attempt.
2. Server has a unique DB constraint / dedicated table on `(caller_id, idempotency_key)`.
3. On request:
   - **First time seen:** insert a row `(key, request_fingerprint, status=in_progress)` inside the same transaction, then perform the charge. Persist the final response body + status code against the key.
   - **Key seen, prior request completed:** return the **stored original response verbatim** (same body, same status) — do not re-charge.
   - **Key seen, still in_progress:** the first attempt is racing → return **409 Conflict** ("request with this key is being processed, retry later"). Client backs off and retries the same key.
   - **Key seen but request body differs** from the stored fingerprint (hash of amount+currency+customer+payment_method): return **422 Unprocessable Entity** — a reused key with different parameters is a client bug, never silently accepted.
4. **Key TTL:** persist keys ~24h (long enough to outlive client retry windows). After TTL the key may be reaped.
5. **Second line of defense against duplicate money movement:** pass the same key (or a derived idempotency token) through to the PSP's own idempotency mechanism, so even a bug on our side can't double-submit to the rail.

Idempotency-Key covers *accidental* replays (retries). It is separate from authorization — a stolen key still needs valid auth.

## 4. Request / response shape

### Request
```
POST /v1/charges HTTP/2
Host: api.example.com
Authorization: Bearer <access-token>
Idempotency-Key: 4f1a...-uuid
Content-Type: application/json

{
  "amount": 4999,                     // integer minor units (cents) — never floats for money
  "currency": "USD",                  // ISO 4217
  "customer_id": "cus_123",
  "payment_method_token": "pm_tok_abc", // PSP token, NOT a card number (PCI: no PAN in our system)
  "description": "Order #55123",
  "metadata": { "order_id": "55123" }
}
```

### Success response (synchronous settle)
```
201 Created
Location: /v1/charges/ch_789

{
  "id": "ch_789",
  "status": "succeeded",
  "amount": 4999,
  "currency": "USD",
  "customer_id": "cus_123",
  "created_at": "2026-07-14T10:00:00Z"
}
```
If the PSP call is slow/async, return **202 Accepted** with `status: "processing"` and let the client poll `GET /v1/charges/ch_789`.

### Error response (uniform envelope)
```
{
  "error": {
    "type": "validation_error",
    "code": "amount_too_small",
    "message": "amount must be a positive integer in minor units",
    "field": "amount"
  }
}
```
Clean, consistent error handling is itself a security control (skill step 5).

## 5. HTTP status codes (kept small and standard — skill §23)

| Situation | Code | Notes |
|---|---|---|
| Charge created & settled | **201 Created** | `Location` header to the charge |
| Accepted, settling async | **202 Accepted** | client polls `GET /v1/charges/{id}` |
| **Duplicate retry, original succeeded** | **replay original 201/202 response** | idempotency: return stored body+code, do NOT re-charge |
| **Duplicate key, still processing** | **409 Conflict** | first attempt in flight; retry the same key later |
| Validation error (bad amount, missing field, key reused w/ different body) | **422 Unprocessable Entity** | (400 if the JSON itself is malformed) |
| Unauthenticated | **401 Unauthorized** | missing/invalid token |
| Authenticated but not allowed | **403 Forbidden** | RBAC/scope denies charge |
| Rate limited | **429 Too Many Requests** | not the deprecated 420; include `Retry-After` |
| Downstream PSP declined the card | **402 Payment Required** | business decline (insufficient funds, card declined) — a definitive answer, not a server fault |
| Downstream PSP timeout / unreachable / our fault | **502 / 503 / 504** | transient; client retries with the **same** Idempotency-Key. 503 with `Retry-After` for circuit-open. |

Distinction that matters for retries: **402 = declined, do not blindly retry** (money answer is final); **5xx = try again with same key** (outcome unknown → idempotency protects you).

## 6. Front door (skill step 6)
API gateway in front of the service to centralize: TLS termination, authN, rate limiting, and request logging. L7 load balancer behind it. This keeps rate-limiting/auth out of the service code and gives one place to enforce the money-path controls.

## 7. Auth (skill step 7)
- **OAuth 2.0 bearer token** (Authorization Code + PKCE for user-facing checkout; Client Credentials for machine-to-machine backend callers) — matches a mixed consumer set and delegated access.
- **Server-to-server callers additionally sign requests with HMAC** (`X-API-KEY` + `X-EXPIRY` + `X-REQUEST-SIGNATURE = hmac(URL + query + body + timestamp + nonce)`, skill §11/§12). This binds each charge request to its exact contents and resists replay via timestamp+nonce — important when the payload is money movement.
- **No Basic auth. Ever.**
- Tokens are short-lived; secrets are high-entropy and never placed in the JWT payload or logs.

## 8. Security controls (defense-in-depth — skill step 8, §10)
- **HTTPS everywhere** — money in transit; MITM protection.
- **Rate limiting & throttling** at the gateway, per user + per IP + per action (charge creation is a sensitive action group) — the single biggest pitfall the docs call out.
- **Input validation** on headers, params, and payload: `amount` is a positive integer in minor units (reject floats/negatives/overflow), `currency` in an allow-list, `Idempotency-Key` present and well-formed, request body fingerprint matched against stored key.
- **RBAC** — only roles/scopes permitted to move money can hit this endpoint; least privilege.
- **PCI scope reduction via tokenization** (skill §16): we accept a PSP `payment_method_token`, never a raw card number, so PAN never enters our systems or logs.
- **Monitoring that never logs secrets** — no card data, tokens, or credentials in logs; alert on decline spikes and duplicate-key rates.
- Measure against the **OWASP API Security** list, not an ad-hoc checklist.

## Summary of decisions
- **Protocol:** REST/HTTPS — single resource create.
- **URL:** `POST /v1/charges`, version-first plural noun; charge is a fetchable resource.
- **Idempotency:** client `Idempotency-Key` header + unique `(caller, key)` constraint; replay stored response on duplicate, 409 while in-flight, 422 on same-key-different-body; key also forwarded to PSP.
- **Request/response:** integer minor-unit amount, PSP token (no PAN), uniform error envelope.
- **Status codes:** 201/202 success, replay-original on duplicate, 409 in-flight, 422/400 validation, 401/403 auth, 429 rate limit, 402 decline (final), 5xx transient (retry same key).
- **Front door:** API gateway (TLS, authN, rate limit) + L7 LB.
- **Auth:** OAuth2 bearer + HMAC-signed requests for server-to-server; no Basic auth.
- **Security:** HTTPS, rate limiting, input validation, RBAC, PCI tokenization, no-secret logging, OWASP-measured.

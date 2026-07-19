# Design record: `POST /v1/charges` — idempotent customer charge

Money movement, retried by clients on network failure. Must not double-charge.
Following `design-an-api` decision procedure; each choice tied to a criterion.

## Inputs (gathered first)
- **Consumers**: our own backend services + trusted server-side merchant integrations (machine-to-machine). Not a browser SPA — the raw card path never touches this endpoint (see PCI below).
- **Who controls both ends**: no. Third-party server clients call it → public-ish contract, HTTP/JSON, not gRPC.
- **Read shape**: single write action, no aggregation → REST, not GraphQL.
- **Real-time**: request/response. Async settlement result delivered later via webhook (out of scope here).
- **Trust boundary**: machine-to-machine.
- **Compliance**: PCI-DSS — this endpoint takes a **card token**, never a PAN.

## 1. Protocol / style
**REST over HTTPS (JSON).** Public-facing, resource-shaped, single uniform action, browser-and-language-agnostic. gRPC rejected (don't control both ends, not browser-safe). GraphQL rejected (no field selection / aggregation need).

## 2. Resource & URL
- `POST /v1/charges` — plural noun, **version first** (`/v1/` not `/charges/v1/`).
- A charge is a real resource: `GET /v1/charges/{id}` returns its current state (also how a client recovers a lost response — see idempotency).
- Money is a sub-concept of the charge; no sub-resources needed for v1.

## 3. Pagination
N/A for the write. `GET /v1/charges` (list, admin/reconciliation) uses **cursor-based** pagination — charge volume grows unbounded, deep offset would scan skipped rows.

## 4. Idempotency + method set — the core of this design

POST is **not** idempotent, so a naive retry double-charges. Enforcement, concretely:

### Client contract
- Client generates one UUID per **logical** charge and sends it in header `Idempotency-Key: <uuid>`. Retries of the same charge reuse the **same** key. Header is **required**; missing → `400`.
- Key is scoped per API client (`client_id`) so two merchants can't collide.

### Server enforcement — the actual enforcer, not just "make it idempotent"
Table that makes a double-charge structurally impossible:

```sql
CREATE TABLE idempotency_records (
  client_id      TEXT        NOT NULL,
  idempotency_key TEXT       NOT NULL,
  request_fingerprint TEXT   NOT NULL,   -- SHA-256 of the canonical request body
  charge_id      TEXT,                   -- set once the charge row exists
  status         TEXT        NOT NULL,   -- 'in_progress' | 'succeeded' | 'failed'
  response_code  INT,                    -- cached HTTP status to replay
  response_body  JSONB,                  -- cached response to replay verbatim
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  locked_until   TIMESTAMPTZ,            -- lease for the in_progress row
  PRIMARY KEY (client_id, idempotency_key)   -- UNIQUE: the real enforcer
);
```

Request flow (single DB transaction for the claim):

1. `INSERT ... (status='in_progress', locked_until = now() + 30s) ON CONFLICT (client_id, idempotency_key) DO NOTHING`.
   - **Row inserted (we won the race)** → we own this charge. Proceed to step 4.
   - **Conflict (row already exists)** → this is a retry or a concurrent duplicate. Go to step 2.
2. Read the existing row. Compare `request_fingerprint`:
   - **Mismatch** (same key, different body) → `422 Unprocessable Entity`, code `idempotency_key_reused`. Same key MUST mean same request.
   - **Match + status `succeeded`/`failed`** → replay `response_code` + `response_body` verbatim. Header `Idempotent-Replayed: true`. No second charge.
   - **Match + status `in_progress` and `locked_until` not passed** → `409 Conflict`, code `request_in_progress`, `Retry-After: 1`. Original is still running; client retries shortly.
   - **Match + `in_progress` but `locked_until` passed** (crashed mid-flight) → the lease expired; re-drive step 4 (safe, because the PSP call in step 4 is itself keyed — below).
3. (covered above)
4. **Charge the PSP idempotently too.** Forward `Idempotency-Key` (or a derived key) to the payment service provider. The no-double-charge guarantee is only end-to-end if the money-mover also dedupes — our DB row protects our side, the forwarded key protects theirs. Record the ledger entries (double-entry, see invariants) and the `charge_id` in the **same transaction** that flips the record to `succeeded`/`failed`, then cache the response.

`locked_until` is the crash-recovery lease. `# ponytail: 30s lease is a fixed guess; make it configurable per PSP timeout if a provider runs slower.`

### Charge state machine
```
                 ┌──────────────► failed  (declined / PSP error) ──► [terminal]
created ─► pending ─► authorized ─► captured (succeeded) ──────────► [terminal]
                 └──────────────► canceled (client void pre-capture) ► [terminal]
```
- Allowed transitions only: `pending→authorized`, `authorized→captured`, `pending→failed`, `authorized→canceled`, `pending→canceled`. Any other transition is rejected by a `CHECK`-guarded conditional update:
  `UPDATE charges SET status='captured' WHERE id=$1 AND status='authorized'` — 0 rows affected ⇒ illegal transition ⇒ abort. This is the enforcer, not a comment.
- Terminal states never transition again → a captured charge cannot be captured twice even if replay logic failed.

### Invariants
- **Money is integer minor units** (`amount BIGINT`, currency ISO-4217 `char(3)`). Never floats.
- **Double-entry ledger**: every capture writes a debit + credit; `SUM(debits) == SUM(credits)` per charge, enforced by a reconciliation job + a `CHECK` that both legs share one `charge_id`. A charge with unbalanced legs is a hard alert.
- **One captured charge per (`client_id`, `idempotency_key`)** — guaranteed by the PK above.

### Method set
Only `POST` (create/charge) and `GET` (read state) on this surface. No `PATCH` (partial-update ambiguity is a known team foot-gun). Refund is a separate resource `POST /v1/refunds` with its own idempotency key — not a mutation of the charge.

## 5. Status codes (small, standard surface)
| Situation | Code | Body `code` |
|---|---|---|
| Charge created & captured | **201 Created** (`Location: /v1/charges/{id}`) | — |
| Retry of an already-succeeded key (replay) | **200 OK** + `Idempotent-Replayed: true` | — |
| Same key, **different** request body | **422 Unprocessable Entity** | `idempotency_key_reused` |
| Missing `Idempotency-Key`, bad amount/currency, malformed body | **400 Bad Request** | `validation_error` (field list) |
| Original request still in flight | **409 Conflict** + `Retry-After` | `request_in_progress` |
| Card declined (valid request, issuer said no) | **402 Payment Required** | `card_declined` (+ decline reason) — **terminal, do not retry** |
| Authn failed / bad signature | **401 Unauthorized** | `unauthenticated` |
| Client lacks `charges:write` scope | **403 Forbidden** | `forbidden` |
| Rate limit exceeded | **429 Too Many Requests** + `Retry-After` | `rate_limited` |
| PSP timeout / downstream unavailable | **503 Service Unavailable** + `Retry-After` | `downstream_unavailable` — **safe to retry with the same key** |
| Unexpected server fault | **500** | `internal_error` |

Key distinctions: **402** = money declined, terminal, retrying is pointless. **503** = we don't yet know if money moved → retry with the **same** idempotency key, which is exactly what the record protects. Never use joke codes (418/218/420); rate limit is **429**, not 420.

Error body (consistent shape — clean errors are a security control):
```json
{ "error": { "code": "card_declined", "message": "Issuer declined the charge.",
             "request_id": "req_9f2c", "charge_id": "ch_abc" } }
```

## 6. Versioning
SemVer, path-major: `/v1/`. Breaking change (field removal, semantics change) → `/v2/`. Additive fields stay in `/v1/`. Version early.

## 7. Front door
**L4 NLB → API gateway → charge service.** Gateway centralizes: TLS termination, **authN**, **rate limiting**, request-size limits, routing, observability, circuit-breaking to the PSP. Don't duplicate these per service. NLB in front for raw connection distribution / DDoS absorption.

## 8. Auth (machine-to-machine trust boundary)
- **Primary: HMAC-signed requests.** Client sends `X-Api-Key` (public client id) + `X-Timestamp` + `X-Nonce` + `X-Signature`, where signature = `HMAC-SHA256(secret, method + path + query + sha256(body) + timestamp + nonce)`.
  - Binds each request to its exact body — a replayed or tampered charge fails verification.
  - **Replay defense**: reject if `|now - timestamp| > 300s`; reject if `nonce` already seen (store nonces in Redis with 300s TTL). Timestamp + nonce is the replay killer, not the HMAC alone.
  - Secret never transmitted; stored encrypted at rest, HTTPS in transit.
- Alternative for internal callers: **OAuth 2.0 Client Credentials** (client id + secret → short-lived token) — pure machine-to-machine, no user context.
- **No API-key-only** for a money endpoint (a leaked key = free charges), and **never Basic auth**.
- **RBAC scopes**: token/key carries `charges:write`; read-only reconciliation tooling gets a separate `charges:read` credential. A leaked read credential can't move money.

## 9. Security controls (defense-in-depth, compounding)
- **HTTPS/TLS everywhere** — non-TLS requests refused at the gateway.
- **Rate limiting + throttling** per `client_id` at the gateway (missing rate limits = the top DDoS gap). Return **429** + `Retry-After`.
- **Input validation** at the trust boundary: amount > 0 and within per-client ceiling, valid ISO currency, card **token** format, required headers — before any DB or PSP call.
- **PCI: tokenization.** This endpoint accepts a `payment_method` **token** (vaulted PAN lives only in a PCI-scoped vault / the PSP), never a raw card number → keeps this service out of PCI-DSS cardholder-data scope.
- **Sensitive data**: encrypt at rest (ledger, records), TLS in transit; card data tokenized (not merely encrypted).
- **Monitoring never logs secrets** — no PAN, no HMAC secret, no full token in logs. Log `request_id`, `charge_id`, `client_id`, decision.
- Measure against the **OWASP API Security Top 10**, not an ad-hoc list.

## Request / response shapes

**Request**
```
POST /v1/charges
Idempotency-Key: 3f9a1c2e-...          (required)
X-Api-Key / X-Timestamp / X-Nonce / X-Signature   (HMAC auth)
Content-Type: application/json
```
```json
{
  "amount": 4999,                 // integer minor units (cents)
  "currency": "USD",             // ISO-4217
  "customer_id": "cus_123",
  "payment_method": "pm_tok_abc", // vault token, never a PAN
  "description": "Order #5567",
  "metadata": { "order_id": "5567" }
}
```

**Response — 201 Created**
```json
{
  "id": "ch_9f2c8b",
  "object": "charge",
  "status": "captured",
  "amount": 4999,
  "currency": "USD",
  "customer_id": "cus_123",
  "created_at": "2026-07-16T10:00:00Z"
}
```

**Response — 402 (declined, terminal)**
```json
{ "error": { "code": "card_declined", "message": "Insufficient funds.",
             "decline_reason": "insufficient_funds", "request_id": "req_9f2c" } }
```

---
### What was deliberately left out (YAGNI, add when needed)
- Refunds/partial captures → separate `/v1/refunds`, `/v1/charges/{id}/capture`; only sketched.
- Settlement/webhook delivery of async PSP results → out of scope, noted as the async path.
- FX / multi-currency conversion → single-currency per charge for v1.

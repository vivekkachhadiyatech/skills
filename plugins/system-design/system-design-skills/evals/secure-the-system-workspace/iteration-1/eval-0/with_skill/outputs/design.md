# Auth Design — Multi-Tenant Admin App

Two access paths, two mechanisms. Do not force one scheme to serve both.

| Path | Client | Scheme | Why |
|---|---|---|---|
| Staff UI | Browser only | **Server-side session + cookie** | Instant revocation (fire a staffer, kill session now), server controls login lifecycle, no token in JS |
| Partner API | Machine-to-machine | **OAuth2 Client Credentials** | No end user, backend-to-backend, scoped least-privilege tokens |

Skipped: JWT for the UI (revocation-before-expiry is hard, and we have no cross-device/mobile client needing statelessness). Skipped: SSO/OAuth-as-login (single first-party app — YAGNI). Add JWT/SSO when a mobile app or second property appears.

---

## 1. Staff authentication (browser)

**Mechanism:** username/password → server-side session. 2FA (TOTP) required for `admin` and `manager`.

**Password storage:** `Argon2id(password, per_user_salt)`. Unique 16-byte random salt per user, stored plaintext alongside the hash (salt need not be secret). Argon2id params: `m=64MB, t=3, p=1` (tune `t` up until verify ≈ 200ms on prod hardware). Never plaintext, never bare/unsalted hash, never fast hash (no SHA-256 alone).

```
login(email, pw):
  u = users.find(email)                 # constant-time-ish; always run hash even if no user
  if not argon2.verify(u.hash, pw + u.salt): reject (generic "invalid credentials")
  if u.role in {admin, manager}: require TOTP step
  create session; set cookie
```

**Session store:** Redis, key = 256-bit random session ID (from CSPRNG), value = `{user_id, tenant_id, role, created_at, absolute_exp}`. Server-side so we get **instant revocation** (`DEL session:<id>`).

- Idle timeout: **30 min** sliding.
- Absolute timeout: **8 h** — re-login required regardless of activity.
- On password change / role change / logout: delete **all** sessions for that user (`SMEMBERS user_sessions:<uid>` → pipeline DEL).

**Cookie flags (all mandatory):**
```
Set-Cookie: sid=<256-bit-random>; HttpOnly; Secure; SameSite=Lax; Path=/; Max-Age=1800
```
- `HttpOnly` → JS can't read it → session-theft-via-XSS mitigated.
- `Secure` → HTTPS only, never sent in clear.
- `SameSite=Lax` → cookie not sent on cross-site POST → primary CSRF defense.
- No `Domain` attribute → host-only, not shared to subdomains.

**2FA (TOTP):** per-user 160-bit secret, enrolled via `otpauth://totp/AdminApp:{email}?secret=...&issuer=AdminApp` QR. Secret stored **encrypted at rest** (AES-256-GCM, key from vault — see §5), decrypted only to verify. 6-digit code, 30s window, accept ±1 step for clock drift. **Rate-limit verification: 5 attempts / 15 min / account**, then lock. A plaintext TOTP-secret breach forges every code, so encryption here is load-bearing.

---

## 2. Web-attack defenses (concrete)

**CSRF** — defense in depth:
1. `SameSite=Lax` cookie (blocks the classic cross-site form POST).
2. **Double-submit + synchronizer token** for all state-changing requests (`POST/PUT/PATCH/DELETE`): server issues a random `csrf_token` bound to the session; client echoes it in the `X-CSRF-Token` header; server compares against the session-bound value. `GET` never mutates state.
```
if method in {POST,PUT,PATCH,DELETE} and header[X-CSRF-Token] != session.csrf_token: 403
```

**XSS** (the reason session theft is even possible):
- Session cookie is `HttpOnly` → token not scriptable.
- Output-encode all user/tenant data by default (rely on the framework's auto-escaping; never `innerHTML`/`dangerouslySetInnerHTML` with untrusted data).
- **CSP** header: `default-src 'self'; script-src 'self'; object-src 'none'; frame-ancestors 'none'; base-uri 'self'` — blocks inline/injected script and clickjacking.
- Validate/sanitize all input at the trust boundary (allowlist, not denylist).

**Session theft:**
- `HttpOnly` + `Secure` + TLS everywhere (HSTS: `Strict-Transport-Security: max-age=63072000; includeSubDomains; preload`).
- Rotate session ID on privilege change and on login (prevents fixation).
- Bind nothing brittle (no IP-pinning — breaks mobile/VPN); rely on short idle timeout + revocation instead.

**IDOR** — the multi-tenant killer. Every row is tenant-owned; **every query is scoped by `tenant_id` from the session, never from the request.**
```sql
-- WRONG: SELECT * FROM invoices WHERE id = :id
-- RIGHT:
SELECT * FROM invoices WHERE id = :id AND tenant_id = :session_tenant_id
```
- `tenant_id` comes **only** from the server-side session, never a query param / body / header the client controls.
- Enforce with Postgres **Row-Level Security** as a backstop so a forgotten `WHERE` can't leak cross-tenant:
```sql
ALTER TABLE invoices ENABLE ROW LEVEL SECURITY;
CREATE POLICY tenant_isolation ON invoices
  USING (tenant_id = current_setting('app.tenant_id')::uuid);
-- app sets: SET app.tenant_id = '<session tenant>' per request/txn
```
- Use random UUIDs (v4) for resource IDs, not sequential ints — reduces enumeration.

---

## 3. Partner API authentication (machine-to-machine)

**OAuth2 Client Credentials grant.** Each partner integration = one client: `client_id` + `client_secret`.
```
POST /oauth/token
  grant_type=client_credentials
  client_id=... & client_secret=...   (or HTTP Basic)
→ { access_token, token_type: "Bearer", expires_in: 3600, scope: "invoices:read" }
```

**Token format:** these tokens live inside the trust boundary (same service verifies) → **opaque random token backed by the session/Redis store**, not a JWT. Opaque = instant revocation (drop a compromised partner immediately). Skipped JWT here too; add asymmetric JWT (RS256, distribute public key only) only if independent services must verify without minting.

- `access_token`: 256-bit random, 1 h expiry, stored server-side `{client_id, tenant_id, scopes, exp}`.
- `client_secret`: stored **hashed** (Argon2id, same as passwords) — a DB breach must not yield usable secrets.
- **Scopes** = least privilege: `invoices:read`, `invoices:write`, etc. Partner gets only what its integration needs.
- Partner tokens are **tenant-scoped**: token carries the partner's `tenant_id`; same IDOR rule + RLS applies — a partner can never reach another tenant's rows.
- **Rate-limit** per `client_id` (e.g. 600 req/min, token-bucket) → 429 with `Retry-After`.
- **Input validation** on every field at the API boundary (types, lengths, allowlisted enums).
- **mTLS optional** for high-value partners (transport identity via client cert).

---

## 4. Authorization / permission model

**RBAC** — the pragmatic default. Three roles, permissions attached to roles, checked server-side on every request.

Permission matrix (least privilege):
| Action | viewer | manager | admin |
|---|---|---|---|
| Read tenant data | ✓ | ✓ | ✓ |
| Create/edit records | ✗ | ✓ | ✓ |
| Delete records | ✗ | ✓ | ✓ |
| Manage staff & roles | ✗ | ✗ | ✓ |
| Manage partner API clients/secrets | ✗ | ✗ | ✓ |
| View audit log | ✗ | ✓ | ✓ |

**Enforcement — deny by default**, checked at the handler, not the UI (hiding a button is not authorization):
```
@require(role >= manager, tenant_scoped=True)
def delete_invoice(id, session):
    # tenant_id already pinned from session; RLS is the backstop
```
Every authorization check answers three questions together: **(1) authenticated?** (valid session/token) **(2) role allows this action?** (RBAC) **(3) resource in caller's tenant?** (IDOR/RLS). Missing any one is the bug.

Skipped ABAC — no attribute/time/context rules requested; three flat roles don't justify a policy engine. Add ABAC when rules like "managers can edit only their region during business hours" appear.

---

## 5. Secret & credential handling

- **Never commit secrets to the repo.** Vault (HashiCorp Vault / cloud KMS-backed secrets manager) holds: DB creds, Redis creds, the AES-256-GCM key that encrypts TOTP secrets at rest, TLS private keys, partner `client_secret` pepper.
- **Rotate**: DB/service creds quarterly or on staff departure; partner secrets on demand + support rotation without downtime (allow two active secrets per client during rollover).
- **Encryption:** TLS 1.3 in transit everywhere (asymmetric handshake → symmetric session key, standard hybrid). At rest: DB-level encryption (symmetric AES-256 for bulk PII); TOTP secrets column-encrypted with the vault key.
- **Separation of duties:** the app service reads secrets at boot via short-lived vault token; humans don't see raw prod secrets. Revoke developer prod-data access once live.
- Passwords/partner-secrets hashed (Argon2id), **not** encrypted (no need to reverse them).

---

## 6. 12-domain checklist (pre-launch gate)

1. **Authentication** — Argon2id + salt; TOTP for admin/manager. ✓
2. **Authorization** — deny-by-default RBAC, least privilege, tenant scoping. ✓
3. **Encryption** — TLS 1.3 in transit; AES-256 at rest; vault key mgmt. ✓
4. **Vulnerability** — dependency scanning + patching in CI. **GAP: schedule regular pen-test / SAST-DAST — not yet specced.**
5. **Audit & Compliance** — append-only audit log of auth events, role changes, partner-token issuance, cross-tenant-denied attempts. Confirm GDPR if EU tenant PII. **GAP: retention policy + compliance regime unconfirmed with stakeholders.**
6. **Network Security** — WAF at edge, DB/Redis in private subnet (no public ingress), rate limiting. ✓ (partial — segmentation is infra-team work)
7. **Terminal Security** — out of app scope; flag to IT for staff-device MDM/disk-encryption. **GAP (org policy).**
8. **Emergency Response** — incident playbook: "compromised partner" = revoke tokens + rotate secret; "leaked session" = kill user sessions. **GAP: write the runbook + define on-call.**
9. **Container Security** — trusted minimal base images, image scanning in CI. ✓ (if containerized)
10. **API Security** — OAuth2 client-credentials, scoped tokens, rotation, rate limiting, input validation. ✓
11. **3rd-Party Management** — per-partner client isolation, tenant-scoped, monitored/rate-limited access, secret rotation. ✓
12. **Disaster Recovery** — DB backups + PITR, Redis persistence/replica, tested restore. **GAP: define RTO/RPO and run a restore drill.**

Gaps flagged (4,5,7,8,12) are process/infra items, not design holes — none block the auth architecture; they must be closed before go-live.

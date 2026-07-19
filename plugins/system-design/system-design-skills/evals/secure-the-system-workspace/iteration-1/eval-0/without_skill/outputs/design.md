# Auth Design — Multi-Tenant Admin App

## 1. Two front doors, two mechanisms

Staff and partners have different threat models and clients. Don't force one mechanism to serve both.

| Consumer | Client | Auth mechanism | State |
|---|---|---|---|
| Staff (admin/manager/viewer) | Browser | Server session, cookie-based | Session in server-side store (Redis/DB) |
| Partner integrations | Server-to-server | API key or OAuth2 client-credentials | Stateless bearer, hashed key in DB |

Rationale: browsers already have the perfect session primitive — the cookie. Cookies get `HttpOnly` (kills XSS token theft), `Secure`, and `SameSite`. A JWT in `localStorage` throws all of that away to solve a stateless-scaling problem a single admin app does not have. Partners aren't browsers, have no cookie jar, and need revocable long-lived credentials — that's a bearer key, not a session.

## 2. Staff authentication

- **Password login** with a slow hash: `argon2id` (or `bcrypt` cost ≥ 12 if argon2 unavailable). Never store or log plaintext.
- **MFA (TOTP)** required for `admin`, optional-but-encouraged for others. Admin app = high blast radius.
- **Session on success:** random 256-bit opaque session ID, stored server-side keyed to `{user_id, tenant_id, roles, csrf_token, created_at, expires_at}`. The cookie holds only the ID — no user data, no roles, nothing to tamper with.
- **Cookie flags:** `HttpOnly; Secure; SameSite=Lax; Path=/`. `Lax` allows normal top-level navigation while blocking cross-site POST/`fetch`.
- **Rotate session ID on privilege change** (login, MFA step-up) to prevent session fixation.
- **Idle timeout** 30 min, absolute timeout 12 h. Server-side store means logout/revoke is instant — a real advantage over stateless JWTs.

Prefer an existing IdP (SSO / OIDC via the org's Google/Okta) over hand-rolling passwords if one is available — one line of "use the IdP" beats a password subsystem you have to secure forever. `ponytail: password path documented above is the fallback when there is no IdP.`

## 3. Partner API authentication

- **Issue** an API key per partner integration: `key_id` (public, sent as identifier) + `secret` (shown once at creation). Store only `hash(secret)` (SHA-256 is fine — the secret is already high-entropy, so a slow hash buys nothing).
- **Present** as `Authorization: Bearer <key_id>.<secret>`.
- **Scope** each key to one tenant and a fixed permission set — the key *is* a machine principal with its own role.
- **Rotation & revocation:** support 2 active keys per partner so they can rotate without downtime; revoke = delete the hash row.
- **Rate-limit** per `key_id`.
- Upgrade path: `ponytail: static keys cover partners now. Move to OAuth2 client-credentials (short-lived access tokens) only if a partner requires standard OAuth or you need per-request expiry.`

## 4. Authorization — RBAC + mandatory tenant scoping

Two independent checks. **Both** must pass on every request. This is the core of the design.

**(a) Role → permission (RBAC).** Roles are fixed sets of permissions, not scattered `if role == "admin"` checks.

```
viewer  : read
manager : read, write
admin   : read, write, manage_users, manage_keys
```

**(b) Tenant isolation — the IDOR defense.** RBAC says *what* actions; tenant scoping says *which rows*. A `manager` in tenant A having `write` must NEVER touch tenant B's data even though they hold the same role. Enforce by:

1. `tenant_id` comes from the **session/API key, never from the request** (no `?tenant_id=` trust).
2. **Every** data query is filtered `WHERE tenant_id = :session_tenant`. Enforce in a shared data-access layer (or Postgres Row-Level Security), not per-handler — one guard all callers route through, so no endpoint can forget it.
3. Object references in URLs (`/invoices/812`) are looked up *within* the tenant scope; a miss returns 404, not 403 (don't leak existence across tenants).

IDOR is the #1 multi-tenant bug and it lives entirely in check (b). RBAC alone does not stop it.

## 5. Defenses against the named attacks

| Attack | Defense |
|---|---|
| **XSS** | `HttpOnly` cookie (script can't read session); framework auto-escaping on output; strict `Content-Security-Policy` (no inline scripts); never `dangerouslySetInnerHTML`/`v-html` with user data. |
| **CSRF** | `SameSite=Lax` cookie + synchronizer token: server issues a per-session CSRF token, client echoes it in an `X-CSRF-Token` header on state-changing requests, server compares. Partner API is bearer-auth (not cookie) so it's CSRF-immune — no token needed there. |
| **Session theft** | `Secure` (TLS only) + `HttpOnly`; short idle timeout; server-side revocation; rotate ID on login; bind nothing sensitive into the cookie. |
| **IDOR** | Section 4(b): tenant from session, mandatory scoped queries, 404-on-cross-tenant. |
| **Credential stuffing / brute force** | argon2id + per-account and per-IP login rate limiting + MFA for admin. |

## 6. Secret & credential handling

- **No secrets in code or git.** App secrets (DB creds, signing keys, hash pepper) from environment / a secrets manager (Vault, AWS Secrets Manager, or at minimum env vars injected at deploy).
- **Passwords:** argon2id hash only. **API keys:** SHA-256 hash only. Neither reversible.
- **TLS everywhere**, HSTS on. No auth over plaintext HTTP.
- **Rotation:** secrets manager handles rotation for infra creds; API keys rotate via the 2-key window (§3).
- **Audit log** every auth event and every `manage_users`/`manage_keys` action with `{who, tenant, action, ts}` — append-only.

## 7. What I deliberately did NOT build

- No JWT/stateless tokens for staff — cookies + server sessions are simpler and give free revocation. Add JWT only if you shard across many services that can't share a session store.
- No custom crypto — argon2/bcrypt/TLS libraries only.
- No per-tenant subdomains/DBs yet — a `tenant_id` column + enforced scoping is enough until scale demands physical isolation.
- No ABAC/policy engine — fixed RBAC covers three roles. Add OPA/Cedar only when permissions stop being expressible as role sets.

`add when: JWT → multi-service sharding; physical tenant isolation → compliance/scale; ABAC → per-resource conditional rules appear.`

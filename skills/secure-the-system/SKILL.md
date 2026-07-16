---
name: secure-the-system
description: 'Use when a user is securing a system or designing authentication / authorization and needs a decision — not just a concept explained. Triggers on: "design login/auth for X", choosing session vs JWT vs OAuth2 vs SSO, HTTPS/TLS setup, encryption choice, permission/RBAC/ABAC model, secret management, or API security hardening. Fires even for one decision (e.g. "session or JWT for this?", "which OAuth flow?", "how should I store passwords?"). Do NOT use for explaining a security concept in the abstract (use security), or scanning existing code for vulnerabilities.'
---
# Secure the System

## When to use / when not to
- **Use** when adding auth to a system, picking a session/token scheme, wiring OAuth2/SSO, terminating TLS, choosing an encryption or permission model, storing passwords/secrets, or hardening an API before launch.
- **Not** for pure concept lookup ("what is a JWT?", "how does the TLS handshake work?") — read `../knowledge/security.md` directly.
- **Not** for network-plumbing decisions (VPN/firewall/OSI-layer threat maps) beyond app auth — those live in the reference (§20–23).

## Inputs to gather first
- **Clients**: browser only, mobile/native, or machine-to-machine? (drives session-vs-token, §3–4, and OAuth flow, §9)
- **Trust boundaries**: is the verifier the same service that mints tokens, or independent services? (drives symmetric-vs-asymmetric signing, §5)
- **Revocation needs**: must you kill a session instantly, or is short-expiry acceptable? (session vs JWT, §4)
- **Third parties**: does another app need delegated access to user data? (OAuth, §8)
- **Sensitive data**: PII / cards / health / credentials in scope? which compliance regime (GDPR/HIPAA/PCI-DSS)? (§16, §24)
- **Scale/topology**: single server vs distributed (shared session store cost, §3–4).

## Decision procedure

1. **Pick the simplest identity scheme that meets the need** (§1). Server-side control of the login lifecycle → session-cookie. Mobile/cross-device → token/JWT. Delegated third-party access → OAuth. One login across owned properties → SSO. Do NOT reach for OAuth when you only need first-party login.

2. **Choose the authentication mechanism** for each access path — the doc's Top 4 (§10):
   - **SSH keys** → machine/admin access to servers.
   - **OAuth tokens** → delegated third-party access to user data.
   - **SSL certificates** → transport identity (server↔client).
   - **Credentials (user/pass)** → interactive human login only, ideally behind 2FA (step 12).
   - Load-bearing rule: **never commit keys/secrets to a repo**; use a vault and rotate.

3. **Session-based vs JWT — the stateful/stateless axis** (§4):
   - **Session**: server stores state, cookie carries only the session ID. Per-request store lookup (a network hop), but **instant revocation** (delete the session) and small tokens. Pick when revocation and server-side control outweigh the shared-store scaling cost.
   - **JWT**: self-contained, signed, no store lookup, horizontally scalable. But revocation-before-expiry is hard and tokens are larger. Pick for scale/statelessness; then plan **short expiry + refresh tokens** — do not assume JWTs are revocable like sessions.
   - Deliver JWT as an **HttpOnly + SameSite + Secure cookie** to get XSS/CSRF mitigation (§2), or in the response body.
   - The payload is **signed, not encrypted** — readable by any holder. Never put secrets in it. Pin the expected algorithm (algorithm-confusion is an attack surface). Consider **PASETO** if you want the stateless model without JWT's configurable-algorithm foot-guns (§6).

4. **JWT signing key type** (§5): **symmetric** (one shared secret signs+verifies) only when signer and verifier are the **same trust boundary**. **Asymmetric** (private key signs, public key verifies) when **independent services must verify but must not be able to mint** — distribute only the public key.

5. **OAuth2 — when and which flow** (§8–9). Use OAuth for *delegated authorization* ("let App B access my data on Service A" without sharing the password), not as a generic login unless you specifically want SSO-style token login. Scope tokens to the minimum data needed (least privilege).
   - **Authorization Code** (default for user-facing apps, add PKCE): client gets a code, swaps it server-side for access + refresh tokens. Keeps the token exchange off the browser.
   - **Client Credentials** → backend/service-to-service, **no end user** (Client ID + Secret → token). NOTE: the doc flags that its source prose mislabels this flow as "single-page applications," which contradicts the diagram and standard usage — the diagram's **machine-to-machine / server-only** depiction is authoritative.
   - **Implicit** and **Resource Owner Password** → avoid for new designs (token exposed to browser / raw credentials handled by client).

6. **SSO** (§7) across a suite of related/owned properties. A **global session** at the SSO server (CAS) is the load-bearing element; each new service becomes a token-validate + register handshake, not a fresh prompt. Harden and make the SSO server highly available — it is a single point of failure and a high-value target.

7. **Transport security — always TLS** (§18). Terminate with a valid CA-issued cert; the client's **certificate-validation** step binds the public key to the hostname. TLS uses asymmetric encryption to exchange a **session key** during the handshake, then switches to **symmetric** for bulk data (asymmetric is one-way and too heavy for long sessions). Automate cert renewal — expired certs break the trust chain. Beware trusted-MITM proxies (§19): the padlock does not guarantee end-to-end secrecy if a rogue root CA is in the client's trust store — use **certificate pinning** for high-value clients.

8. **Encryption choice — symmetric vs asymmetric** (§15):
   - **Symmetric** → bulk data, data-at-rest, high-throughput (e.g. mass PII). Faster; challenge is key management.
   - **Asymmetric** → key exchange, signatures, identity. Slower; private key never shared.
   - Standard **hybrid**: asymmetric to bootstrap trust / exchange a symmetric key, then symmetric for bulk (exactly what TLS does). Do NOT use asymmetric for large payloads.
   - Distinguish encryption from **encoding** (reversible, no key, NOT security — never treat Base64 as protection) and **tokenization** (swap sensitive data for placeholder tokens backed by a secure vault; use to pull card data out of PCI-DSS scope) (§16).

9. **Password storage — salt + hash, never plaintext** (§13). Store `hash(password + salt)` with a **unique per-user salt** (salt need not be secret; store it plaintext). This defeats rainbow tables and makes identical passwords hash differently. Use a slow, memory-hard function (bcrypt/scrypt/Argon2). Never store plaintext or bare unsalted hashes. Validate by fetching the user's salt, re-hashing the entry, and comparing. Consider **passkeys** (§12) to eliminate the password database entirely — the server stores only public keys, so a breach yields nothing usable.

10. **Authorization / permission model** (§24 "Designing a Permission System"):
    - **RBAC** (permissions by role) → the pragmatic **default** for most apps; the recurring backbone across the doc.
    - **ABAC** (permissions from attributes of subject/action/resource/environment, e.g. `dept='Tech' AND time='16:00'`) → when you need fine-grained, context-aware rules and can afford the complexity.
    - **ACL/DAC** → small or owner-driven systems (e.g. Linux file perms); **MAC** → strict classification labels (military/gov).
    - Anchor on **least privilege** whichever you pick.

11. **Sensitive-data management** (§24): encrypt in transit (TLS) and at rest; **split key custody across roles** (applicant / manager / auditor — separation of duties) so no one person holds the whole key; **desensitize/anonymize** data shared externally; grant **least-privilege** access (RBAC) and **revoke dev access once the product is live** (data-lifecycle hygiene).

12. **2FA / TOTP** (§11) for accounts that warrant a second factor. Enroll by generating a per-user **secret key**, deliver via QR (`otpauth://totp/...`) to an authenticator app. At login both sides compute a 6-digit code from `secret + timestamp` (30s window) and compare. The **shared secret is the whole model** — transmit over HTTPS, **encrypt it at rest** on both client and DB, and rate-limit verification attempts (a plaintext secret DB breach forges every code).

13. **Run the 12-domain secure-design checklist** (§24, "How to Design a Secure System") as a pre-launch gate — see Checklist below.

## Checklist
The doc's 12 secure-design domains (§24) — most breaches trace to a skipped one:
1. **Authentication** — strong password policy, MFA.
2. **Authorization** — least privilege, RBAC, regular review.
3. **Encryption** — TLS in transit, encrypt sensitive data at rest, key management.
4. **Vulnerability** — proactive patching, regular scans, continuous monitoring.
5. **Audit & Compliance** — audits, GDPR/HIPAA, comprehensive logging.
6. **Network Security** — firewalls/segregation, intrusion detection, secure DNS.
7. **Terminal Security** — antivirus, device management, disk encryption.
8. **Emergency Response** — incident plan, SOC, drills.
9. **Container Security** — trusted base images, scanning, runtime security.
10. **API Security** — OAuth2, API-key management, rate limiting, **input validation**.
11. **3rd-Party Management** — vendor risk assessment, secure data sharing, monitor access.
12. **Disaster Recovery** — DR plan, backups, redundancy.

API-security quick tips (domain 10): OAuth2 for delegated access, rotate/manage API keys, rate-limit, validate all input at the trust boundary.

## Common pitfalls
- Reaching for OAuth when first-party session login suffices (§1).
- Treating JWTs as instantly revocable like sessions — plan short expiry + refresh (§4).
- Putting secrets in a JWT payload (signed ≠ encrypted) or leaving the header algorithm unpinned (§5).
- Committing keys/secrets to a repo instead of a vault (§10).
- Treating Base64/encoding as security (§16).
- Storing passwords plaintext or as bare unsalted hashes (§13); a single global salt reintroduces rainbow tables.
- Assuming the TLS padlock guarantees secrecy against a trusted-MITM proxy (§19).
- Over-broad permissions / skipping least privilege / not revoking stale dev access (§24).
- Plaintext TOTP secrets in the DB — every code becomes forgeable (§11).

## Deeper reference
Concept-level detail in `../knowledge/security.md`:
- **Auth schemes**: §1 identity evolution, §2 cookies, §3 cookies-vs-sessions, §4 session-vs-JWT, §5 JWT internals/signing, §6 PASETO, §10 Top 4 mechanisms, §11 TOTP, §12 passkeys.
- **OAuth/SSO**: §7 SSO, §8 OAuth concept, §9 OAuth flows (with the flow-diagram mislabel note).
- **TLS/transport**: §18 HTTPS/TLS handshake, §19 MITM interception, §17 digital signatures.
- **Encryption**: §13 password salt+hash, §14 password-manager zero-knowledge model, §15 symmetric-vs-asymmetric, §16 encoding-vs-encryption-vs-tokenization.
- **Permissions/secure-system**: §24 secure-design cheat sheet, sensitive-data management, permission systems (RBAC/ABAC/ACL/DAC/MAC), cybersecurity 101, DevSecOps.

## Make it concrete — don't stop at prose

A design is only as strong as what enforces it. For every guarantee you claim, name the actual mechanism, not just the pattern:

- **Enforcement, not vocabulary.** Don't write "make it idempotent" or "add a lock" — name the enforcer: the exact DB `UNIQUE(...)` constraint, row lock, conditional `UPDATE ... WHERE`, or stored key→result record that makes the bad state impossible.
- **State machines.** For any entity with a lifecycle, list its states and the allowed transitions explicitly.
- **Invariants.** State the property that must always hold and where it is checked (constraint, assertion, reconciliation) — e.g. money in integer minor units (cents/paise, never floats) with ledger debits == credits.
- **Exact shapes.** Give concrete request/response schemas, status codes, and config values — never "return an appropriate error" or "tune as needed".

Prose that names a pattern without its enforcer is where designs silently fail — it's the difference between a decision record and a spec someone can build.

## Output
When applying this skill, produce:
- Chosen **identity scheme + auth mechanism** per access path, with the driving criterion (client type, revocation, trust boundary).
- **Token/session config**: signing key type, expiry/refresh strategy, cookie flags (HttpOnly/SameSite/Secure).
- **OAuth flow** (if any) and named grant.
- **Encryption plan**: what's symmetric vs asymmetric, at-rest vs in-transit, key management/custody.
- **Permission model** (RBAC/ABAC/…) and least-privilege scoping.
- **Password/secret handling**: hash function + salting, 2FA, vault usage.
- A completed pass over the **12-domain checklist** with gaps flagged.

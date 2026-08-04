# Security

Deep-dive knowledge for the Security domain, distilled from 35 ByteByteGo system-design-101 guides. Scope: authentication and session management, cryptography, network/data protection, secure-system design, and security operations — written for a developer making architecture decisions.

## Concept index

24 concepts, consolidated from 35 source files (overlapping auth/HTTPS guides merged):

1. Identity management evolution: cookies, sessions, tokens, JWT, SSO, OAuth (merges 8 files)
2. HTTP cookies
3. Cookies vs sessions
4. Session-based auth vs JWT
5. JWT internals and signing
6. Cookies vs Sessions vs JWT vs PASETO
7. SSO (Single Sign-On)
8. OAuth 2.0 concept
9. OAuth 2.0 flows
10. Top 4 authentication mechanisms
11. Two-factor authentication / TOTP (Google Authenticator)
12. Passkeys (passwordless)
13. Password storage (salting + hashing)
14. Password managers (1Password/LastPass model)
15. Symmetric vs asymmetric encryption
16. Encoding vs encryption vs tokenization
17. Digital signatures
18. HTTPS / TLS handshake
19. Is HTTPS safe? (MITM interception)
20. SSH
21. VPNs (how they work + types)
22. Firewalls (types + use cases)
23. Network security by OSI layer
24. Secure-system design, sensitive-data management, permission systems, cybersecurity 101, DevSecOps

---

## 1. Identity management evolution: cookies → sessions → tokens → JWT → SSO → OAuth

**What it is**
The progression of web identity-management schemes, from simplest to most complex. Identity management covers three steps: identification ("who you are"), authentication ("verify who you are"), and authorization ("what you're allowed to do"). Each scheme below solves a limitation of the previous one.

**How it works**
- **WWW-Authenticate** — the most basic method. The browser prompts for username and password. It offers no control over the login life cycle, so it is seldom used today.
- **Session-Cookie** — the server maintains session storage and hands the browser a session ID cookie. Gives finer control over the login life cycle. A cookie usually only works with browsers and is not mobile-app friendly.
- **Token** — addresses the cookie compatibility issue. The client sends a token to the server, and the server validates it (via a token validation service). No cross-device/mobile limitation. Downside: tokens need encryption/decryption, which may be time-consuming.
- **JWT** — a standard way of representing tokens. Digitally signed, so it can be verified and trusted without server-side session storage. Reduces token-validation cost versus opaque tokens (per the summary diagram).
- **SSO** — allows a single login across multiple sites, using a Central Authentication Service (CAS) to maintain cross-site information. Enables cross-site login.
- **OAuth 2.0** — lets you authorize one website to access your information on another website, without sharing passwords (third-party access).
- **QR Code** — encodes a random token into a QR code for mobile login; scanning logs you in without typing a password.

**Architecture guidance**
- Decision cue: pick the simplest scheme that meets the requirement. Server-side control over sessions → session-cookie. Mobile/cross-device clients → tokens/JWT. Delegated third-party access → OAuth. One login across many owned properties → SSO.
- Tradeoff spine: stateful (server stores identity, easy revocation, scaling cost) vs stateless (client holds identity, scales freely, revocation is hard).
- Pitfall: cookies alone don't work well across devices/mobile apps; don't reach for OAuth when you only need first-party session login.

Diagram: https://assets.bytebytego.com/diagrams/0331-session-cookie-jwt.jpg
Diagram: https://assets.bytebytego.com/diagrams/0152-cookies-session-jwt.png
Diagram: https://assets.bytebytego.com/diagrams/0330-session-square.png

## 2. HTTP cookies

**What it is**
A small piece of data the server issues and stores on the client, used to add state to the stateless HTTP protocol. Analogy from the source: a coffee-shop "preference card" — the server records your identity/preferences once, and on your next request presents the cookie so the server knows you immediately without hitting the database.

**How it works**
HTTP is stateless (forgets you instantly). The server issues a cookie with a small amount of data; the browser stores it and sends it with each subsequent request. Browsers scope cookies so they aren't sent to the wrong website. Key cookie attributes named in the source: **SameSite, Name, Value, Secure, Domain, HttpOnly**.

**Architecture guidance**
- Use `Secure` (HTTPS-only), `HttpOnly` (blocks JS access, mitigates XSS token theft), and `SameSite` (mitigates CSRF) on any auth cookie.
- Scope with `Domain` deliberately; the browser enforces same-origin cookie delivery.
- Pitfall: cookies are browser-oriented and not mobile-app friendly (see tokens for the fix).

Diagram: https://assets.bytebytego.com/diagrams/0153-cookies.png
Diagram: https://assets.bytebytego.com/diagrams/0043-what-is-a-cookie.png

## 3. Cookies vs sessions

**What it is**
Two complementary mechanisms for carrying user information (login status, permissions) across HTTP requests.

**How it works**
- **Cookies** — stored on the user's device, with a size limit of ~4KB. Sent with each subsequent request. Users can ban cookies in their browser.
- **Sessions** — created and stored on the server side. The server generates a unique session ID tied to a user session and returns that ID to the client in a cookie. Sessions can hold larger amounts of data. Because the client never sees the session data directly, sessions offer more security.

**Architecture guidance**
- The two work together: the cookie carries the session ID; the session holds the sensitive payload server-side.
- Use sessions when you need strict server-side control and larger/private state; accept the scaling cost of shared session storage in distributed systems.
- Pitfall: putting sensitive data directly in a cookie exposes it client-side — keep it in the server session and reference it by ID.

Diagram: https://assets.bytebytego.com/diagrams/0154-cookies-vs-session.png

## 4. Session-based authentication vs JWT

**What it is**
The core stateful-vs-stateless authentication decision. Source analogy: a session ID is like a passenger holding only a **Ticket ID** while all details sit in the airline's database; a JWT is like holding the **full ticket** with all details on it, but encoded.

**How it works**
- **Session-based**: user logs in → backend creates a session using a secret key and stores data in a session store → server returns a cookie with the unique session ID → subsequent requests carry the session ID → server authenticates by looking up the session.
- **JWT-based**: user logs in → server verifies credentials and issues a JWT signed with a private key (no session storage) → JWT passed to client as a cookie or in the response body → subsequent requests carry the JWT → server verifies the JWT signature and extracts user info directly from the token.

**Architecture guidance**
- Session store = a lookup and network hop per request, but instant revocation (delete the session) and small tokens.
- JWT = no per-request store lookup and horizontal scalability, but revocation before expiry is hard and tokens are larger.
- The source notes JWT can be delivered as a cookie (their chosen approach) or in the response body; both have tradeoffs — cookie delivery lets you apply `HttpOnly`/`SameSite`.
- Pitfall: treating JWTs as revocable like sessions — plan for short expiry + refresh tokens instead.

Diagram: https://assets.bytebytego.com/diagrams/0333-what-s-the-difference-between-session-based-authentication-and-jwts.png

## 5. JWT internals and signing

**What it is**
JSON Web Token — an open standard for securely transmitting information between two parties, widely used for authentication and authorization. Kid analogy from source: a box with a label (header), a message (payload), and a tamper-evident seal (signature).

**How it works**
Three components:
1. **Header** — JSON specifying the signing algorithm and token type.
2. **Payload** — JSON claims and user data; claim types are **registered, public, and private**.
3. **Signature** — created from the encoded header, encoded payload, secret key, and algorithm. The signature makes the JWT tamper-evident: nobody can alter the contents without the holder of the secret knowing.

Signing methods:
- **Symmetric signatures** — a single secret key both signs and verifies; the same key must be shared between signer and verifier.
- **Asymmetric signatures** — a private key signs (kept secure on the server), a public key verifies (distributable to anyone who needs to validate).

**Architecture guidance**
- Use asymmetric signing when multiple independent services must verify tokens but must not be able to mint them — distribute only the public key.
- Use symmetric signing only when signer and verifier are the same trust boundary.
- Pitfall: the payload is signed, not encrypted — it is readable by anyone holding the token. Never put secrets in the payload.
- Pitfall (leads into PASETO, §6): algorithm flexibility in the header is an attack surface (e.g., algorithm-confusion). Pin the expected algorithm.

Diagram: https://assets.bytebytego.com/diagrams/0244-jwt-101-key-to-stateless-authentication.png
Diagram: https://assets.bytebytego.com/diagrams/0107-explaining-json-web-token-jwt-to-a-10-year-old-kid.png

## 6. Cookies vs Sessions vs JWT vs PASETO

**What it is**
A survey of the modern authentication landscape, situating PASETO as a hardened alternative to JWT. Authentication answers "Who are you?" and ensures only authorized users reach application resources.

**How it works**
- **Cookies and sessions** — session data stored on the server, referenced via a client-side cookie. Ideal when you need strict server-side control over user data; may face scalability challenges in distributed systems.
- **JWT** — stateless, self-contained; stores all user data in the token. Highly scalable but requires careful handling to mitigate token theft and manage expiration.
- **PASETO** (Platform-Agnostic Security Tokens) — improves on JWT by enforcing stronger cryptographic defaults and eliminating algorithmic vulnerabilities. Simplifies implementation by avoiding the risks of misconfiguration.

**Architecture guidance**
- Choose PASETO over JWT when you want the stateless-token model but want to remove the foot-guns of JWT's configurable algorithms (the misconfiguration risk called out in §5).
- Choose sessions when server-side control and easy revocation outweigh scaling cost; choose JWT/PASETO when scalability and statelessness dominate.

Diagram: https://assets.bytebytego.com/diagrams/0155-cookies-vs-sessions-vs-jwt-vs-paseto.png

## 7. SSO (Single Sign-On)

**What it is**
An authentication scheme that lets a user log in to multiple different systems using a single ID and one login. It removes the friction of remembering many passwords across daily-use sites.

**How it works** (diagram-sourced, Gmail → YouTube example across two domains)
1. User visits Gmail (Domain 1); Gmail finds them not logged in and redirects to the SSO authentication server, which also finds them not logged in and shows the SSO login page. User enters credentials.
2–3. The SSO server validates the credentials, **creates a global session** for the user, and **creates a token**.
4–6. Gmail authenticates with the token against the SSO server; the SSO server **registers the Gmail system** and returns "token validated."
7. Gmail returns the protected resource to the user.
8. User navigates from Gmail to YouTube (Domain 2).
9–10. YouTube finds the user not logged in and requests authentication; the SSO server finds the user **already logged in** (global session) and returns the token.
11–14. YouTube authenticates with the token, the SSO server registers the YouTube system and returns "valid," and YouTube returns the protected resource.

The relies on a Central Authentication Service (CAS) maintaining cross-site information.

**Architecture guidance**
- The load-bearing element is the **global session** at the SSO server; once it exists, each new service is a token-validate + system-register handshake, not a fresh credential prompt.
- Use SSO across a suite of related properties (same org, or federated identity) to centralize authentication and revocation.
- Pitfall: the SSO server is a single point of failure and a high-value target — its compromise or downtime breaks login everywhere. Harden and make it highly available.

Diagram: https://assets.bytebytego.com/diagrams/0342-how-does-sso-work.jpeg

## 8. OAuth 2.0 concept

**What it is**
A framework that lets different applications interact on behalf of users **without sharing sensitive credentials** (passwords). Entities: the **User**, the **Server**, and the **Identity Provider (IDP)**.

**How it works**
You receive an OAuth token representing your identity and permissions. That token can:
- **Single Sign-On (SSO)** — log into multiple services/apps with one login.
- **Authorization across systems** — share your access rights across systems without logging in separately everywhere.
- **Access user profile** — apps can access only the parts of your profile you allow, not everything.

**Architecture guidance**
- Use OAuth for delegated authorization: "let App B access my data on Service A" without handing App B your Service A password.
- Scope tokens to the minimum profile/data the app needs (least privilege — see §24 permission systems).
- Distinction: OAuth 2.0 is fundamentally an authorization framework; SSO-style login is one thing its token enables, not its definition.

Diagram: https://assets.bytebytego.com/diagrams/0111-what-is-oauth.png

## 9. OAuth 2.0 flows

**What it is**
Four grant flows for obtaining an access token, each suited to a different client type. (Diagram-sourced: each is a distinct client↔server↔IDP sequence.)

**How it works**
- **Authorization Code Flow** — the most common flow. After user authentication, the client receives an authorization **code** and exchanges it for an **access token and refresh token**. (Diagram: browser + server context — the code is issued to the browser, then swapped server-side.)
- **Client Credentials Flow** — the access token is returned directly to the client. (Diagram-sourced: this is the **machine-to-machine / "server only"** case — the client authenticates with **Client ID + Client Secret**, the IDP validates and issues a token; no end user is involved. Note: the source prose labels this "single-page applications," which conflicts with the diagram and standard usage; the diagram's server-only depiction is authoritative here.)
- **Implicit Code Flow** — designed for single-page applications; the access token is returned directly to the client without an intermediate authorization code.
- **Resource Owner Password Grant Flow** — the user provides username and password directly to the client, which exchanges them for an access token.

**Architecture guidance**
- Default to **Authorization Code** (with PKCE in modern practice) for user-facing apps — it keeps the token exchange server-side and yields a refresh token.
- Use **Client Credentials** for backend/service-to-service auth (no user context).
- Avoid **Implicit** and **Resource Owner Password** for new designs: Implicit exposes the token to the browser directly, and Password grant requires the client to handle raw credentials — both are discouraged in current OAuth guidance. (The source lists them without deprecation notes; this is standard connective context.)

Diagram: https://assets.bytebytego.com/diagrams/0112-oauth-flows.png

## 10. Top 4 authentication mechanisms

**What it is**
Four common mechanisms for authenticating access to systems and services.

**How it works**
1. **SSH Keys** — cryptographic keys for securely accessing remote systems and servers.
2. **OAuth Tokens** — tokens providing limited access to user data on third-party applications.
3. **SSL Certificates** — digital certificates ensuring secure, encrypted communication between servers and clients.
4. **Credentials** — user authentication information (e.g., username/password) used to verify and grant access.

**Architecture guidance**
- Key-management hygiene is the load-bearing concern the source raises directly: do **not** commit security keys to a GitHub repository. Use a secrets manager / vault (see §24) and rotate.
- Match mechanism to context: SSH keys for machine/admin access, OAuth tokens for delegated third-party access, SSL certs for transport identity, credentials only where interactive human login is required (ideally behind MFA — §11).

Diagram: https://assets.bytebytego.com/diagrams/0078-authentication-mechanisms.png

## 11. Two-factor authentication / TOTP (Google Authenticator)

**What it is**
A software-based authenticator implementing two-step verification via Time-based One-Time Passwords (TOTP). Adds a second factor on top of the password.

**How it works** (two stages)
- **Stage 1 — Enrollment:** User opens the page to enable two-step verification. The frontend requests a secret key; the authentication service generates the **secret key** and stores it in the database. The service returns a **URI** composed of key issuer, username, and secret key, rendered as a QR code. (Diagram-sourced URI format: `otpauth://totp/MyWebsite:Bob?secret=X5CTBOMEYE3TXIIS` — the parts are Issuer, User, Secret Key.) The user scans the QR code with Google Authenticator, which stores the secret key on the client.
- **Stage 2 — Login:** Every 30 seconds Google Authenticator generates a **6-digit password using the TOTP algorithm** (diagram: `Secret Key + Timestamp = 6-digit password`). User enters it; the frontend sends it to the backend; the authentication service reads the secret key from the DB and computes the 6-digit code with the same TOTP algorithm; it compares client and server codes and allows login only if they match.

**Architecture guidance**
- The **shared secret** is the whole security model — transmit it over HTTPS and encrypt it at rest in both the client and the database.
- Brute-force resistance (source's own math): 6 digits = 1,000,000 combinations, rotating every 30 seconds → an attacker would need ~30,000 guesses/second to brute-force within a window. Still, rate-limit verification attempts.
- Pitfall: if the DB storing secret keys is breached and secrets are plaintext, all TOTP codes are forgeable.

Diagram: https://assets.bytebytego.com/diagrams/0079-authenticator.jpg

## 12. Passkeys (passwordless)

**What it is**
A public-key-based, passwordless credential positioned as a safer replacement for passwords, backed by Google, Apple, and Microsoft, working across Android, Chrome, Windows, macOS, iOS, and ChromeOS with a uniform UX.

**How it works**
- **Create passkeys:** The user confirms account info and presents a biometric/device credential (Face ID, Touch ID, etc.). A **private key is generated based on the public key provided by the website**, and the private key is stored on the device.
- **Sign in:** The user selects the account and presents the credential (biometric) to unlock the private key, which is used to sign in.
- Because no passwords are stored in the website's database, there is no password-leakage risk.

**Architecture guidance**
- Adopt passkeys to eliminate password databases entirely — the server stores only public keys, so a server breach yields nothing usable.
- Built on industry standards (WebAuthn/FIDO2 in practice) → cross-platform portability.
- Pitfall to plan for: device loss / account recovery, since the private key lives on the device (source emphasizes cross-platform uniformity but recovery is the operational gap).

Diagram: https://assets.bytebytego.com/diagrams/0296-is-passkey-shaping-a-passwordless-future.png

## 13. Password storage (salting + hashing)

**What it is**
The correct way to store user passwords so a database breach doesn't expose them.

**How it works**
Things NOT to do:
- Store passwords in plain text — anyone with internal access can read them.
- Store bare password hashes — vulnerable to precomputation attacks (rainbow tables).

The fix — **salting**: per OWASP, "a salt is a unique, randomly generated string added to each password as part of the hashing process."
- A salt need not be secret; store it in plain text in the DB. Its job is to make each hash unique per password.
- Store the password as `hash(password + salt)`.

Validation flow:
1. Client enters the password.
2. System fetches the corresponding salt from the DB.
3. System appends the salt to the entered password and hashes it → H1.
4. Compare H1 to H2 (the stored hash). If equal, the password is valid.

**Architecture guidance**
- Unique per-user salt defeats rainbow tables and ensures identical passwords produce different hashes.
- Use a slow, memory-hard password hashing function (bcrypt/scrypt/Argon2) — standard practice; the source's mechanism is salt + hash.
- Pitfall: a single global salt (or no salt) reintroduces precomputation attacks.

Diagram: https://assets.bytebytego.com/diagrams/0321-salt.png

## 14. Password managers (1Password/LastPass model)

**What it is**
A tool that generates and stores passwords, usable via application, browser extension, or CLI, for individuals and for teams/enterprises. The design goal: the provider's server can **never** know your passwords.

**How it works** (diagram-sourced key-derivation chain)
- **Inputs (2SKD process):** three fields — **email address** (provided by user), **account password** (used to unlock the app, **NOT stored on disk**), and a **secret key** (auto-generated, **stored locally**, never sent to the server). Combined with a **Password Salt** and **SRP Salt** via the **2SKD (two-secret key derivation)** algorithm to produce:
  - **MUK (Master Unlock Key)** — unlocks/decrypts the vaults.
  - **SRP-X** — used for authentication (SRP protocol).
- **Keysets (encrypted, stored server-side):** The MUK encrypts the **MP key** of the primary keyset. The primary keyset holds an **RSA private/public** pair; the MP key/private key generates **AES keys** in other keysets (Keyset 2, Keyset 3). The private key also generates the **vault key**.
- **Vaults:** The vault key encrypts the items (passwords, notes) in the vault. Diagram shows vault types: **Private Vault, Read-Only Team Vault, Read-Write Team Vault, Shared Vault** — and vaults **can only be decrypted at the client using the MUK**.

**Architecture guidance**
- This is a **zero-knowledge** design: because the secret key is local-only and the account password is never stored, the server holds only encrypted material it can't decrypt. Model your own secret-handling systems on this separation when the provider must not be able to read user data.
- The user's single burden is remembering one account password; everything else is derived.
- Pitfall: losing the local secret key (device loss) means vaults can't be decrypted — recovery must be designed in (e.g., emergency kit).

Diagram: https://assets.bytebytego.com/diagrams/0297-password-manager.png

## 15. Symmetric vs asymmetric encryption

**What it is**
Two cryptographic techniques that differ in how keys are used for encryption and decryption.

**How it works**
- **Symmetric** — a single key both encrypts and decrypts. Faster; suitable for bulk data (e.g., encrypting massive amounts of PII). Challenge: key management, since sender and receiver share the same key.
- **Asymmetric** — a key pair: a freely distributed **public key** encrypts, a secret **private key** decrypts. More secure because the private key is never shared. Slower due to complex key generation and math. Example: HTTPS uses asymmetric encryption to exchange session keys during the TLS handshake, then switches to symmetric encryption for subsequent communication.

**Architecture guidance**
- Standard hybrid pattern: use asymmetric to bootstrap trust / exchange a symmetric key, then symmetric for bulk data (exactly what TLS does — §18).
- Symmetric for data-at-rest and high-throughput encryption (bulk PII); asymmetric for key exchange, signatures, and identity.
- Pitfall: using asymmetric for large payloads — the math overhead makes it unsuitable for long sessions.

Diagram: https://assets.bytebytego.com/diagrams/0349-symmetric-encryption-vs-asymmetric-encryption.png

## 16. Encoding vs encryption vs tokenization

**What it is**
Three distinct data-handling processes, easily confused. Only two of them provide security.

**How it works**
- **Encoding** — converts data to a different format with an easily reversible scheme (e.g., Base64: binary → ASCII for safe transmission over text media). **Not for security** — anyone can decode it with the same scheme, no key needed.
- **Encryption** — uses algorithms and keys to transform plaintext into unreadable ciphertext; only the correct key decrypts it. Can be symmetric or asymmetric. Protects **confidentiality**.
- **Tokenization** — substitutes sensitive data with non-sensitive placeholder **tokens**; the original↔token mapping is stored in a secure **token vault**. Tokens carry no part of the original data, so they can't be reverse-engineered. Widely used for credit card numbers, PINs, and PCI-DSS compliance.

**Architecture guidance**
- Never treat encoding as protection — the most common mistake this guide exists to prevent.
- Choose **encryption** when you need to recover the plaintext with a key (confidential storage/transit).
- Choose **tokenization** when you want to remove sensitive data from your systems entirely for compliance scope reduction (PCI DSS) — downstream systems handle tokens and never touch real card numbers.

Diagram: https://assets.bytebytego.com/diagrams/0033-encoding-vs-encryption-vs-tokenization.png

## 17. Digital signatures

**What it is**
An electronic signature that proves the identity of the signer and that a document hasn't been tampered with — unique to each person like a physical signature.

**How it works** (Alice signs, John verifies)
1. Alice generates a key pair (private + public); private stays confidential, public is shared openly.
2. Alice hashes the document with a hash function → a fixed-length hash representing the contents.
3. Alice encrypts the hash with her **private key** → this is the **digital signature**.
4. The signature is attached to the document and transmitted to John.
5. John extracts the signature and the (original) hash from the document.
6. John decrypts the signature with **Alice's public key** → recovers the hash Alice encrypted.
7. John independently recomputes the document's hash with the same algorithm.
8. If the recomputed hash equals the decrypted hash, the signature is valid and the document is untampered. (Diagram: "If hashes are identical, the signature is valid.")

**Architecture guidance**
- Signatures give **integrity + authenticity + non-repudiation**, not confidentiality — the document itself isn't hidden, only proven.
- This is the inverse of encryption's key usage: you sign with the private key and verify with the public key (encrypt with public, decrypt with private). This same construction underlies JWT asymmetric signing (§5) and TLS certificates (§18).
- Pitfall: a signature only proves the key holder signed it — protect the private key, and bind the public key to a real identity (that's what certificates/CAs do).

Diagram: https://assets.bytebytego.com/diagrams/0219-how-digital-signatures-work.png

## 18. HTTPS / TLS handshake

**What it is**
HTTPS is HTTP over Transport Layer Security (TLS). It transmits encrypted data; if hijacked in transit, an attacker gets only binary code. It combines asymmetric and symmetric encryption.

**How it works** (diagram-sourced four phases)
1. **TCP Handshake** — client and server establish a TCP connection (SYN, SYN+ACK, ACK; "connection established").
2. **Certificate Check** — client sends **Client Hello** (its supported cipher suites and latest TLS version); server replies **Server Hello** (agreeing on algorithms/version) and sends its **SSL certificate** (public key, hostname, expiry dates). The client **validates the certificate**. (Diagram: "Server Hello Done.")
3. **Key Exchange** — after validating the cert, the client generates a **session key**, encrypts it with the server's **public key** (asymmetric), and sends it (**Client Key Exchange**); the server decrypts it with its **private key**. Both sides now hold the same session key (**Change Cipher Spec**, **Finished** on both sides).
4. **Data Transmission** — both sides use the shared session key (**symmetric encryption**) for a secure bidirectional channel.

**Why switch to symmetric after handshake** (two reasons from source):
- **Security** — asymmetric encryption "goes only one way": if the server encrypted responses with the public key, anyone with that public key could decrypt them. Symmetric session key avoids this.
- **Server resources** — asymmetric adds heavy mathematical overhead, unsuitable for long sessions.

**Architecture guidance**
- Always terminate TLS with a valid, CA-issued certificate; the client's certificate validation step is what binds the public key to the hostname.
- The session key is the crown jewel — it's exchanged under asymmetric protection precisely so it never travels in the clear.
- Pitfall: expired/invalid certs break the trust chain; automate renewal.

Diagram: https://assets.bytebytego.com/diagrams/0220-how-does-https-work.png
Diagram: https://assets.bytebytego.com/diagrams/0409-https-ssl-handshake-and-data-encryption-explained-to-kids.png

## 19. Is HTTPS safe? (MITM interception)

**What it is**
An analysis of how tools like Fiddler capture HTTPS traffic — i.e., how a man-in-the-middle can decrypt HTTPS **when its root certificate is in the client's trust store**. This is the crucial prerequisite: without a trusted MITM root cert, the attack fails.

**How it works** (diagram-sourced, intermediate server between client and real server)
- **Step 1** — the client's request to establish a TCP connection is maliciously routed to an **intermediate server** instead of the real backend; a TCP connection forms between client and intermediate.
- **Step 2** — the intermediate establishes its own TCP connection to the actual server.
- **Step 3** — the intermediate sends **its** SSL certificate to the client (public key, hostname, expiry). The client validates it — and it passes **because the intermediate's root cert is in the trust store**.
- **Step 4** — the legitimate server sends its certificate to the intermediate, which validates it.
- **Step 5** — the client generates a session key and encrypts it with the **intermediate's** public key; the intermediate decrypts it with its private key (so the intermediate now has the client-side session key).
- **Step 6** — the intermediate encrypts the session key with the **actual server's** public key and forwards it; the real server decrypts it.
- **Steps 7–8** — client and server communicate with the session key (symmetric); the **intermediate can always decrypt** the data because it sits in the middle of both encrypted channels.

**Architecture guidance**
- HTTPS is safe only as far as the **trust store** is trustworthy. The attack requires a rogue/proxy root CA already trusted by the client (corporate proxies, debugging tools, or a compromised device install it).
- Defenses: **certificate pinning** (reject certs not matching a known public key even if CA-valid), monitor for unexpected root CAs, and control what your clients trust.
- Pitfall: assuming the padlock icon guarantees end-to-end secrecy — a trusted MITM proxy sees everything in plaintext.

Diagram: https://assets.bytebytego.com/diagrams/0238-is-https-reliable.png

## 20. SSH (Secure Shell)

**What it is**
A network protocol for securely connecting to remote machines over an unsecured network. It encrypts the connection and provides authentication and data-transfer mechanisms. Two versions exist: SSH-1 and SSH-2 (SSH-2 was standardized by the IETF).

**How it works** (three layers)
- **Transport Layer** — provides encryption, integrity, and data protection for secure client↔server communication.
- **Authentication Layer** — verifies the client's identity so only authorized users access the server.
- **Connection Layer** — multiplexes the encrypted, authenticated communication into multiple logical channels.

**Architecture guidance**
- Prefer **key-based** authentication (SSH keys, §10) over passwords for server access; guard private keys and keep them out of repos.
- The layered design means one authenticated, encrypted session can carry many channels (shell, port forwarding, file transfer) — use that instead of opening multiple connections.
- Use SSH-2; SSH-1 is legacy.

Diagram: https://assets.bytebytego.com/diagrams/0224-how-does-ssh-work.png

## 21. VPNs (how they work + types)

**What it is**
A Virtual Private Network creates a secure, encrypted connection (a "tunnel") over a less-secure network such as the public internet, providing privacy and security for data and communications. External parties cannot see the data transferring through the tunnel.

**How it works** (four steps)
1. Establish a secure tunnel between your device and the VPN server.
2. Encrypt the transmitted data.
3. Mask your IP address so your activity appears to originate from the VPN server.
4. Route your internet traffic through the VPN server.

Advantages: privacy, anonymity, security, encryption, IP masking.
Disadvantages: VPN blocking, slower connections, and required **trust in the VPN provider** (your traffic exits through them).

Types of VPNs: the dedicated "Types of VPNs" guide is diagram-only (its image URL is no longer available), so specific type breakdowns beyond the tunnel model above are not represented in the source text.

**Architecture guidance**
- Use a VPN to secure traffic over untrusted networks and to present a controlled egress IP; accept the latency cost.
- The provider is a trust boundary — they can see your exit traffic (parallels the MITM lesson in §19). Choose accordingly; self-host for full control.

Diagram: https://assets.bytebytego.com/diagrams/0052-how-a-vpn-works.png
Diagram: https://assets.bytebytego.com/diagrams/0404-vpns.png

## 22. Firewalls (types + use cases)

**What it is**
A network security system that controls and filters network traffic — a watchman between a private network and the public internet. Two broad categories: **software-based** (installed on individual devices) and **hardware-based** (stand-alone devices protecting an entire network).

**How it works** (types, roughly increasing sophistication)
- **Packet Filtering** — accepts/rejects packets based on source, destination, or protocol.
- **Circuit-level Gateways** — monitor the TCP handshake between packets to determine session legitimacy.
- **Application-level Gateways (Proxy Firewalls)** — filter traffic between your network and the source, shielding against untrusted networks.
- **Stateful Inspection** — track active connections and allow packets only in the context of an established connection/data stream.
- **Next-Generation Firewalls (NGFWs)** — combine traditional methods with intrusion prevention, deep packet inspection, and application awareness.

Common use cases (rule types):
- **Port-based** (e.g., allow only 80/HTTP and 443/HTTPS).
- **IP address filtering** (whitelist trusted, blacklist malicious IPs).
- **Protocol-based** (allow/block TCP, UDP, ICMP; e.g., TCP on port 22/SSH).
- **Time-based** (different rules by schedule, e.g., business vs after hours).
- **Stateful inspection** (allow only traffic matching an established connection).
- **Application-based** (allow/block specific apps like Skype, BitTorrent).

**Architecture guidance**
- Layer firewall types: coarse packet/port filtering at the perimeter, stateful inspection for connection tracking, NGFW/application awareness where you need deep inspection.
- Default-deny is implied by the use cases (allow only known-good ports/protocols/IPs).
- Pitfall: stateless packet filtering alone can't distinguish legitimate return traffic from spoofed packets — use stateful inspection for that.

Diagram: https://assets.bytebytego.com/diagrams/0191-firewall.jpeg
Diagram: https://assets.bytebytego.com/diagrams/0047-top-6-firewall-use-cases.png

## 23. Network security by OSI layer

**What it is**
A cheat sheet of attacks mapped to the 7 OSI model layers — useful for threat modeling where each layer has distinct exposures.

**How it works** (attacks per layer)
- **Application** — phishing (source: "pushing"), malware injection, DDoS.
- **Presentation** — encoding/decoding vulnerabilities, format string attacks, malicious code injection.
- **Session** — session hijacking, session fixation, brute force.
- **Transport** — man-in-the-middle, SYN/ACK flood.
- **Network** — IP spoofing, route table manipulation, DDoS.
- **Data Link** — MAC address spoofing, ARP spoofing, VLAN hopping.
- **Physical** — wiretapping, physical tampering, electromagnetic interference.

**Architecture guidance**
- Defense-in-depth: no single control covers all layers. Map each layer to a mitigation (TLS for transport MITM, session management/`SameSite` for session attacks, firewalls/rate-limiting for DDoS, port security for data-link, physical access control for L1).
- Use this as a checklist during threat modeling (ties into DevSecOps threat modeling, §24).

Diagram: https://assets.bytebytego.com/diagrams/0049-top-network-security-cheatsheet.png

## 24. Secure-system design, sensitive-data management, permission systems, cybersecurity 101, DevSecOps

This section consolidates the higher-level "how to build secure systems" guides.

### Secure-system design cheat sheet

**What it is / How it works**
Design security in by default. The cheat sheet (diagram-sourced) covers 12 domains, each with "scenarios to protect" and "design points":
1. **Authentication** (user logins, employee access) — strong password policy, MFA.
2. **Authorization** (data access, user roles) — least-privilege principle, role-based access control, regular review.
3. **Encryption** (sensitive data, secure comms) — TLS for data in transit, sensitive-data encryption at rest, key management.
4. **Vulnerability** (patch mgmt, vuln assessment) — proactive security patches, regular scans, continuous monitoring.
5. **Audit & Compliance** (patient records, financial systems) — regular audits, GDPR/HIPAA compliance, comprehensive logging.
6. **Network Security** (cloud + corporate) — firewalls/network segregation, intrusion detection, secure DNS.
7. **Terminal Security** (employee laptops, POS) — antivirus, device management, encrypt hard drives.
8. **Emergency Responses** (DDoS, data breach) — incident response plan, security operations center, regular drills.
9. **Container Security** (microservices, k8s clusters) — trusted base images, container scanning, runtime security.
10. **API Security** (public + internal APIs) — OAuth 2.0, API key management, rate limiting, input validation.
11. **3rd-Party Management** (vendor risk) — vendor risk assessment, secure data sharing, monitor 3rd-party access.
12. **Disaster Recovery** (random attack, data center outage) — DR plan, data backup, system redundancy.

### Sensitive-data management

Sensitive data = PII, health info, intellectual property, financial info, education/legal records — often legally protected (e.g., GDPR; non-compliance risks fines/legal action). Design points:
- **Encryption & key management** — encrypt transmission with SSL; never store passwords in plain text. For key storage, split the key across **three roles** (password applicant, password manager, auditor) — all three pieces are needed to "open the lock" (separation of duties).
- **Data desensitization** (anonymization/sanitization) — remove/modify personal info so individuals can't be identified; used when sharing data externally or limiting internal access. Algorithms like **GCM** store cipher data and keys separately so a breach of one doesn't expose user data.
- **Minimal data permissions** — grant least privilege, typically via **RBAC**.
- **Data lifecycle management** — grant developers access during development, then **revoke** it once the data product is online.

### Permission systems (diagram-sourced with pros/cons)

Five common models:
1. **ACL (Access Control List)** — rules of which users are granted/denied access to a resource. Pros: easy to understand. Cons: error-prone, high maintenance.
2. **DAC (Discretionary Access Control)** — based on ACL; the object's owner group sets the access policy (e.g., Linux file system). Pros: easy, flexible. Cons: scattered permission control, too much power for the owner group.
3. **MAC (Mandatory Access Control)** — both owners and resources carry classification labels; labels grant permissions. Pros: strict, straightforward. Cons: not flexible. (Diagram: employees see "regular" docs, management sees "classified" docs.)
4. **ABAC (Attribute-Based Access Control)** — evaluates permissions from attributes of resource owner, action, resource, and environment (diagram example: `subject.department='Tech'`, `action='edit'`, `resource.type='doc'`, `environment.time='16:00'`). Pros: flexible. Cons: complicated rules, hard to implement, not commonly used.
5. **RBAC (Role-Based Access Control)** — evaluates permissions by role (diagram: Bob = Employee/Finance, Alice = Admin/Tech). Pros: flexible role assignment. The most widely used mechanism (referenced across the secure-design and sensitive-data guides).

**Decision cue:** ACL/DAC for small or owner-driven systems; MAC for strict classification (military/gov); RBAC as the pragmatic default for most applications; ABAC when you need fine-grained, context-aware rules and can afford the complexity.

### Cybersecurity 101

Fundamentals: the **CIA Triad** (Confidentiality, Integrity, Availability), common threats, and basic defense mechanisms — **firewalls** (monitor/control traffic), **antivirus** (detect/remove malware), and **encryption** (convert info to code to prevent unauthorized access) — plus cybersecurity frameworks. (Source guide is largely a section outline; substance above is what the prose provides.)

### DevSecOps

The convergence of Development, Security, and Operations — integrating security **throughout** the SDLC rather than bolting it on. Key concepts: automated security checks, continuous monitoring, CI/CD automation, Infrastructure as Code (IaC), container security, secret management, threat modeling, QA integration, collaboration/communication, and vulnerability management.

**Architecture guidance (whole section)**
- Treat the secure-design cheat sheet as a pre-launch checklist; most breaches trace to a skipped domain (missing MFA, no patch cadence, unencrypted data at rest, over-broad permissions).
- **Least privilege + RBAC** is the recurring backbone across sensitive-data, permission-system, and secure-design guides — make it the default authorization model.
- **Shift security left** (DevSecOps): automate checks in CI/CD and manage secrets/vulnerabilities continuously rather than auditing after release.
- Separation of duties (the split-key model) and revoke-when-done data lifecycle prevent insider and stale-access risks.

Diagram: https://assets.bytebytego.com/diagrams/0138-cheat-sheet-for-designing-secure-systems.png
Diagram: https://assets.bytebytego.com/diagrams/0058-cheatsheet-for-managing-sensitive-data.png
Diagram: https://assets.bytebytego.com/diagrams/0300-permission-systems.png
Diagram: https://assets.bytebytego.com/diagrams/0156-cybersecurity-101-in-one-picture.png
Diagram: https://assets.bytebytego.com/diagrams/0060-what-is-devsecops.png

---

## Sources

35 source files (full list count):

1. cookies-vs-sessions-vs-jwt-vs-paseto.md
2. cybersecurity-101-in-one-picture.md
3. encoding-vs-encryption-vs-tokenization.md
4. explaining-json-web-token-jwt-to-a-10-year-old-kid.md
5. explaining-sessions-tokens-jwt-sso-and-oauth-in-one-diagram.md
6. firewall-explained-to-kids-and-adults.md
7. how-digital-signatures-work.md
8. how-do-we-design-a-permission-system.md
9. how-do-we-design-a-secure-system.md
10. how-do-we-manage-sensitive-data-in-a-system.md
11. how-does-a-password-manager-such-as-1password-or-lastpass-work.md
12. how-does-a-vpn-work.md
13. how-does-google-authenticator-or-other-types-of-2-factor-authenticators-work.md
14. how-does-https-work.md
15. how-does-ssh-work.md
16. how-to-store-passwords-in-the-database.md
17. http-cookies-explained-with-a-simple-diagram.md
18. https-ssl-handshake-and-data-encryption-explained-to-kids.md
19. is-https-safe.md
20. is-passkey-shaping-a-passwordless-future.md
21. jwt-101-key-to-stateless-authentication.md
22. oauth-2-explained-with-siple-terms.md
23. oauth-20-flows.md
24. session-cookie-jwt-token-sso-and-oauth-2.md
25. symmetric-encryption-vs-asymmetric-encryption.md
26. token-cookie-session.md
27. top-4-forms-of-authentication-mechanisms.md
28. top-6-firewall-use-cases.md
29. top-network-security-cheatsheet.md
30. types-of-vpns.md
31. v1what-is-sso-single-sign-on.md
32. what-are-the-differences-between-cookies-and-sessions.md
33. what-is-a-cookie.md
34. what-is-devsecops.md
35. what's-the-difference-between-session-based-authentication-and-jwts.md

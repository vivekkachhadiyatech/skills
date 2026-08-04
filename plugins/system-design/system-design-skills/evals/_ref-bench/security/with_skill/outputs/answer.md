# OAuth 2.0 Flows

OAuth 2.0 is an authorization framework that lets one application act on behalf of a user to access their data on another service **without sharing passwords**. The core entities are the **User**, the **Server (client app)**, and the **Identity Provider (IDP)**. Instead of a password, the client receives an **access token** scoped to only the data/permissions the user allowed.

There are four grant flows for obtaining an access token, each suited to a different client type.

## Which flow to use when

| Flow | Client type | How the token is obtained | Use it when |
|------|-------------|---------------------------|-------------|
| **Authorization Code** | Server-backed, user-facing apps (web apps) | User authenticates → client gets an authorization **code** → exchanges it server-side for an **access token + refresh token** | Default choice for user-facing apps. Use with **PKCE** in modern practice. Keeps the token exchange server-side and yields a refresh token. |
| **Client Credentials** | Machine-to-machine / "server only" (no end user) | Client authenticates with **Client ID + Client Secret**; IDP validates and issues a token directly | Backend / service-to-service auth where there is no user context. |
| **Implicit** | Single-page applications (SPAs) | Access token returned directly to the client, no intermediate code | Discouraged for new designs — exposes the token to the browser directly. |
| **Resource Owner Password** | Trusted first-party clients | User gives username + password directly to the client, which exchanges them for a token | Discouraged for new designs — the client must handle raw credentials. |

**Decision summary:**
- **Default to Authorization Code (with PKCE)** for anything user-facing. It's the most common flow and the only one that keeps the token exchange off the browser and hands you a refresh token.
- **Use Client Credentials** for backend/service-to-service auth (no user involved).
- **Avoid Implicit and Resource Owner Password** for new designs — Implicit leaks the token to the browser, and Password grant forces the client to touch raw credentials. Both are discouraged in current OAuth guidance.

## How the Authorization Code flow works, step by step

This is the most common flow. The key idea: the short-lived **code** is issued to the browser, then swapped for the actual **token** server-side, so the token itself never rides through the browser.

1. **User authentication** — The user is redirected to the Identity Provider and logs in / consents to the requested scopes.
2. **Code issued to the browser** — After authentication, the IDP redirects back to the client and delivers a one-time **authorization code** to the browser.
3. **Server-side exchange** — The client's server takes that code and exchanges it (server-to-server with the IDP) for an **access token** and a **refresh token**.
4. **Access** — The client uses the access token to call the resource server on the user's behalf, scoped to only what the user allowed. The refresh token is used to obtain new access tokens when the current one expires, without re-prompting the user.

The token exchange happening server-side (step 3) is what makes this flow safer than Implicit, and it's why it yields a refresh token. In modern practice **PKCE** is added to protect the code-exchange step, especially for public clients.

*Source diagram: https://assets.bytebytego.com/diagrams/0112-oauth-flows.png*

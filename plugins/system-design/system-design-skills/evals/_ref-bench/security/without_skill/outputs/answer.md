# OAuth 2.0 Flows

OAuth 2.0 is an **authorization framework**: it lets one app act on behalf of a user to access their data on another service **without sharing passwords**. Entities involved: the **User** (resource owner), the **Client** (the app requesting access), the **Server** (resource server holding the data), and the **Identity Provider / Authorization Server (IDP)** that issues tokens.

There are four grant flows. Each obtains an access token, but each suits a different client type.

## The four flows and when to use each

| Flow | Client type | How the token is obtained | Use it when |
|------|-------------|---------------------------|-------------|
| **Authorization Code** | Web apps, mobile, any user-facing app with a backend | User authenticates → client gets an authorization **code** → exchanges it server-side for an **access token + refresh token** | **Default choice.** User is present and you have somewhere to keep a secret. Add **PKCE** in modern practice. |
| **Client Credentials** | Machine-to-machine / "server only" | Client authenticates with its own **Client ID + Client Secret**; IDP validates and returns a token directly. No end user involved. | Backend/service-to-service auth with no user context. |
| **Implicit** | Single-page apps (legacy) | Access token returned directly to the browser, no intermediate code. | **Avoid for new designs** — exposes the token in the browser. Modern SPAs use Authorization Code + PKCE instead. |
| **Resource Owner Password** | Trusted first-party clients (legacy) | User hands username + password directly to the client, which swaps them for a token. | **Avoid for new designs** — the client handles raw credentials. |

### Quick decision guide
- **User-facing app (web/mobile/SPA)?** → Authorization Code (with PKCE).
- **No user, just service-to-service?** → Client Credentials.
- **Implicit / Password grant?** → Only for legacy compatibility; not for new work.

Scope every token to the minimum data the app needs (least privilege).

## Authorization Code flow, step by step

This is the most common flow. The key idea: a short-lived **code** is issued to the browser, then swapped for the actual token **server-side**, so the token never rides in the browser URL.

1. **User initiates.** The user clicks "Log in with X" / "Connect X" in the client app.
2. **Redirect to the IDP.** The client redirects the user's browser to the Authorization Server's `/authorize` endpoint, passing its `client_id`, requested `scope`, a `redirect_uri`, and a `state` value (and, in modern practice, a PKCE `code_challenge`).
3. **User authenticates and consents.** The IDP authenticates the user (login) and shows a consent screen for the requested scopes. The user approves.
4. **Authorization code returned.** The IDP redirects the browser back to the client's `redirect_uri` with a short-lived **authorization code** (and the `state` echoed back for CSRF protection).
5. **Code exchanged for tokens (server-side).** The client's backend calls the IDP's `/token` endpoint, sending the authorization code, its `client_id` + `client_secret` (and the PKCE `code_verifier` if used). This happens server-to-server, not in the browser.
6. **Tokens issued.** The IDP validates the code and returns an **access token** and a **refresh token**.
7. **Access the resource.** The client uses the access token to call the resource server's APIs on the user's behalf.
8. **Refresh as needed.** When the access token expires, the client uses the refresh token to obtain a new one without re-prompting the user.

**Why the extra code step?** Splitting into a browser-delivered code plus a server-side exchange keeps the long-lived access/refresh tokens off the browser and out of URLs and logs — the main security advantage over the Implicit flow.

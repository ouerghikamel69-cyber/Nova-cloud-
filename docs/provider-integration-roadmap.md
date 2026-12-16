# NOVA provider integration roadmap

NOVA uses one Firebase UID as the account owner. Every external provider connection must be initiated by the user, authorized on that provider's own domain, verified by the NOVA backend, and stored against that UID. The client must never collect provider passwords or provider client secrets.

## Provider matrix

| Provider | Authorization approach | Current NOVA status | Important limitation |
|---|---|---|---|
| Steam | Steam OpenID 2.0 | Server-side prototype implemented | OpenID proves identity; it does not automatically expose every owned title or grant game access. |
| Epic Games | Epic Account Services / approved OAuth authorization-code flow | Not connected | Requires an Epic developer organization/project, configured redirect URI, client credentials and approved scopes. |
| Riot Games | Riot Sign On (RSO), where approved | Not connected | RSO access is controlled by Riot and requires approval; ordinary public API keys are not a substitute for sign-in consent. |
| PlayStation Network | Sony-approved PlayStation developer identity/API program | Not connected | Consumer account/library access is restricted; no password collection or private-page scraping. |
| Xbox / Microsoft | Microsoft identity platform plus eligible Xbox services scopes | Not connected | Xbox profile, achievements and owned-game access depend on supported services and permissions. |
| EA app | EA-approved identity / partner integration | Not connected | Public game APIs do not imply consumer account-link permission. |
| Ubisoft Connect | Ubisoft-approved partner authorization | Not connected | Requires approved integration and permitted account/library scopes. |
| Battle.net | Blizzard OAuth authorization-code flow where permitted | Not connected | Developer client registration and approved scopes are required; game entitlement access is separate. |
| GOG | Official GOG-supported authorization/API capability, if available to the project | Not connected | Do not assume a public consumer library API exists. |
| Rockstar Games | Official Rockstar-approved integration, if offered | Not connected | No supported private-account scraping or password-based linking. |
| Amazon Games | Official Amazon Games / Login with Amazon capability only where it grants the required gaming scopes | Not connected | Login identity does not automatically grant game-library access. |
| Google Play | Android platform/store capabilities only | Not connected | There is no general API for importing a user's complete Play Store purchase/library history into NOVA. |

## Required backend contract

Implement a separate provider adapter for each approved provider:
- `POST /api/v1/auth/:provider/start`: requires a verified Firebase ID token; creates a cryptographically random, short-lived, one-time state and PKCE verifier where the provider supports PKCE.
- `GET /api/v1/auth/:provider/callback`: validates state, exact redirect URI, issuer, audience, nonce and provider token/signature. Exchange authorization codes only on the backend.
- `GET /api/v1/auth/:provider/status`: returns only the current NOVA user's verified connection metadata.
- `POST /api/v1/auth/:provider/unlink`: revokes provider grants where supported, removes the identity claim transactionally and records a security audit event.
- `POST /api/v1/library/:provider/sync`: fetches only scopes/data explicitly allowed by the provider and records sync time and source.

## Security and data rules

- Keep OAuth client secrets, refresh tokens and provider credentials in the server secret manager. Encrypt refresh tokens at rest with a managed KMS key; never send them to Flutter.
- Use PKCE (S256) for authorization-code clients where supported, state for CSRF protection, and OIDC nonce where the provider uses OpenID Connect.
- Bind each provider's immutable subject/account ID to exactly one NOVA UID using a transaction. Never identify an account by display name.
- Request minimum scopes. Do not request friends, chat, social graph or unrelated permissions.
- Support token expiry, refresh, revocation, unlink, re-consent and account deletion workflows.
- Do not scrape private account pages, bypass DRM, evade regional restrictions or copy paid game files.
- Treat game-library import, purchase entitlement and cloud-streaming rights as separate capabilities. A successful login is not proof of ownership and does not make paid games free.

## Current implementation truth

Steam has a backend OpenID flow and Flutter link panel in this repository, but production linking remains dependent on deploying the HTTPS API, Firebase Admin credentials, and testing the callback against the live Firebase project. All other providers are shown in NOVA's account hub as **not connected**. Adding their names or official website links is not an integration.

## Delivery sequence

1. Complete and test Steam end-to-end in a deployed environment.
2. Obtain Epic developer registration and approved OAuth configuration; implement and test its backend adapter.
3. Apply for Riot RSO and the Sony / Xbox / EA / Ubisoft / Blizzard partner access needed for the intended scopes.
4. Add each provider only after credentials, redirect URIs, policy review and a successful security test are available.
5. Add library sync separately for each provider only when an official permitted API returns the data.

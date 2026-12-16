# NOVA security baseline

This document defines the minimum production security gate for NOVA CLOUD GAMING. It is a defense-in-depth baseline, not a claim of perfect or independently certified security.

## Implemented in the API source
- Firebase ID tokens are verified server-side, including token revocation checks; provider linking requires a verified NOVA email.
- Steam identity is checked against Steam's OpenID endpoint, the callback origin and return URL are validated, and the 64-character state is one-time and expires.
- Steam identity ownership is claimed transactionally to prevent linking one Steam account to multiple NOVA accounts.
- The API rejects browser requests from origins other than the configured exact CORS origin, emits basic browser security headers, and applies a per-process request limit.
- Provider credentials are not requested in the Flutter UI. Firebase Admin credentials remain server-side.

## Required before public production use
1. Deploy only behind HTTPS. Set `NOVA_PUBLIC_URL` to the exact HTTPS API origin and `CORS_ORIGIN` to the exact web app origin. Do not use wildcard CORS.
2. Set `FIREBASE_SERVICE_ACCOUNT_JSON` as a hosting secret. Use a dedicated Firebase service account with the smallest practical IAM permissions. Never commit service-account JSON or print it in logs.
3. Use a managed WAF / distributed rate limiter (for example, the hosting edge or a trusted gateway). The in-process limiter is only a basic per-instance guard; it is not sufficient against distributed abuse and resets on restart.
4. Keep `NOVA_ADMIN_TOKEN` in the hosting secret store. Rotate it if exposed. Prefer identity-aware admin access rather than a shared bearer token before enabling operational admin endpoints.
5. Add monitoring and alerts for repeated authentication failures, 429 responses, unexpected provider callbacks, permission errors and unusual traffic. Do not log bearer tokens, passwords, OAuth codes, full callback URLs or service-account data.
6. Enable Firebase App Check for supported client platforms and enforce it on Firebase resources where supported. App Check complements authentication; it does not replace authorization.
7. Publish the Firestore rules from the repository only after reviewing them in Firebase Rules Playground. Client rules must never grant access to `oauthStates` or `platformIdentities`; the Admin SDK bypasses Firestore rules and must be protected by IAM.
8. Enable GitHub secret scanning, push protection, Dependabot alerts and dependency review. Review dependency updates and pin production dependencies to tested versions.
9. Require verified email, strong unique passwords, recovery protections and session revocation on suspicious activity. Do not add third-party passwords to NOVA.
10. Back up Firestore data and test restoration. Define a retention policy for expired OAuth state documents and account-link audit events.

## Important limitations
- The API's in-memory rate limiter is not distributed. Use an edge/WAF rate limit for production.
- Expired `oauthStates` documents need scheduled cleanup; expiration is checked during callback but Firestore TTL must be configured separately.
- A verified Steam identity is not proof of ownership of every game in a library and does not grant game entitlements.
- Epic Games and PlayStation are not linked until their official provider authorization and server-side verification are implemented and approved.
- No security audit, penetration test, production deployment or Firebase rules deployment is implied by these source changes.

## Release checklist
- [ ] HTTPS endpoint and exact allowed web origin configured.
- [ ] Firebase service account installed as a secret with least privilege.
- [ ] Firebase App Check and Firestore rules reviewed and deployed.
- [ ] Distributed rate limiting / WAF enabled.
- [ ] Secrets scanned and rotated; no credentials in Git history.
- [ ] Security alerts and backups configured.
- [ ] Android APK is release-signed; Windows installer is code-signed if distributed publicly.
- [ ] Build and integration tests pass on the actual deployed endpoint.


## Queue data access
The queue API requires a verified Firebase user, writes requests to the server-managed `queueRequests` collection, caps each user at three waiting requests, and enforces UID ownership on status reads. Client Firestore rules deny access to `queueRequests`, `oauthStates`, and `platformIdentities`. The API queue remains a tracking prototype with no GPU worker. Deploy the updated rules and configure Firestore TTL for `expiresAt` before relying on automatic cleanup.

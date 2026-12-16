# WERGHI DEVELOLOPPER — NOVA CLOUD API

NOVA Cloud API includes a server-verified Steam OpenID linking flow. It is not yet deployed or configured for production.

## Routes
- `GET /health` — health check.
- `POST /api/v1/auth/steam/start` — requires a verified Firebase ID token; creates one-time state and returns the official Steam OpenID URL.
- `GET /api/v1/auth/steam/callback` — validates the OpenID response directly with Steam, checks one-time state, prevents duplicate Steam ownership, and stores the link against the NOVA Firebase UID.
- `GET /api/v1/auth/steam/status` — authenticated link status.
- `POST /api/v1/auth/steam/unlink` — authenticated unlink.
- Existing cloud queue endpoints are not included in this auth-focused server revision.

## Required server environment
Set these values in the hosting provider's secret/environment settings; never commit them:
- `FIREBASE_SERVICE_ACCOUNT_JSON`: the Firebase service-account JSON for project `nova-super-app-39f7f`. Use a dedicated least-privilege service account where possible.
- `NOVA_PUBLIC_URL`: exact public HTTPS origin of this API, e.g. `https://your-service.example` (no trailing slash).
- `CORS_ORIGIN`: exact web app origin if browser builds call this API. Native Android/Windows clients do not need browser CORS.
- `NOVA_API_BASE_URL` is a Flutter build-time define, not a server secret. Build with `--dart-define=NOVA_API_BASE_URL=https://your-service.example`.

After the API is deployed, copy its HTTPS origin into `NOVA_PUBLIC_URL`, save the environment settings, and redeploy. The callback URL is `/api/v1/auth/steam/callback`. No Steam client secret is needed for Steam OpenID.

## Firebase
The server uses Firebase Admin SDK to verify NOVA ID tokens and write provider-link records. The client cannot write `platformConnections` or `platformIdentities` through Firestore rules; Admin SDK writes bypass client rules. Keep service-account credentials server-side only.

## Important limits
- This confirms Steam account identity only. It does not import the full Steam library or grant game entitlements. A separate permitted Steam Web API integration and Steam API key would be needed for public library metadata.
- Epic Games and PlayStation Network are not implemented here. They require their own approved OAuth/API credentials and provider-specific policy review.
- Never collect provider passwords in NOVA.
- The existing Render blueprint uses a paid Starter service. Review billing and obtain owner approval before deploying. This repository change does not deploy or start a paid service.

## Local run
From `server/` run `npm install` then `npm start`. A valid Firebase service-account JSON and HTTPS public callback are required for the linking flow; local HTTP is not accepted for the public callback.

# Steam OpenID deployment checklist

The repository now contains a server-side Steam OpenID flow and a Flutter Account Hub panel. The integration is **not live** until the API is deployed, Firebase server credentials are configured securely, and the client is rebuilt with the API URL.

1. Deploy the `nova-cloud-api` service only after the repository owner reviews the Render Starter plan and any charges.
2. In the hosting provider's private environment settings, add `FIREBASE_SERVICE_ACCOUNT_JSON` using the service account JSON for Firebase project `nova-super-app-39f7f`. Never put this JSON in GitHub source, Flutter assets, or this chat.
3. Set `NOVA_PUBLIC_URL` to the service's exact HTTPS origin without a trailing slash. Save and redeploy.
4. If a browser/web client will call the API, set `CORS_ORIGIN` to the exact trusted web origin. Do not use a wildcard in production.
5. Build Flutter with `--dart-define=NOVA_API_BASE_URL=https://YOUR-API-HOST`. The client deliberately refuses non-HTTPS API URLs.
6. Ensure Firebase Email/Password is enabled and the user's NOVA email is verified.
7. Test link, status, duplicate-link rejection, and unlink with a test Steam account.

Steam's OpenID callback validates the response with Steam and binds the verified SteamID to the authenticated Firebase UID. State is one-time and expires after ten minutes.

This does not import Steam's full library. Library metadata requires a separate permitted API call and Steam Web API key stored only on the server. Epic and PlayStation are not enabled by this implementation; do not represent them as connected until their own provider-approved OAuth/API integrations are implemented.

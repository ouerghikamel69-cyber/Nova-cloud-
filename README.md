# NOVA GAMES — Multi-platform

NOVA GAMES uses one Flutter codebase and targets the six primary Flutter platforms:

- Android — APK
- iOS — unsigned CI build output; App Store distribution requires Apple signing
- Windows — desktop release bundle
- macOS — desktop release bundle; distribution requires Apple signing/notarization
- Linux — desktop release bundle
- Web — browser application

## Build pipeline

Every push to `main` and manual workflow dispatch runs the multi-platform GitHub Actions pipeline in `.github/workflows/build-release.yml`. Build artifacts are published separately for each platform when its job succeeds.

## Shared NOVA account and wallet

The intended account integration is a shared Firebase Authentication identity and a server-authoritative wallet ledger shared with NOVA APP. This repository does not yet contain a registered Firebase app configuration for the NOVA GAMES application or the NOVA APP source/schema needed to verify its wallet document model. Do not create a second wallet balance or copy balances between clients. Complete Firebase app registration for each platform and agree on the canonical wallet schema/security rules before enabling account or wallet writes.

Never store passwords, card numbers, CVV values, private keys, or Firebase service-account credentials in the client app or repository.

## Platform-specific capabilities

The NOVA Smart Engine's native Android device inspection and display policy remain Android-only. Other platforms use safe cross-platform app behavior. Game compatibility, rendering controls, frame generation, and ray tracing depend on the actual game runtime and hardware; the app does not claim universal support.

Official storefronts open in the device's default browser so the same navigation is available across platforms.


## NOVA Cloud Gaming application
- Android application ID: `com.nova.cloud`.
- Firebase project: `nova-super-app-39f7f` (client configuration only; Firebase Auth and Firestore still require explicit setup and security rules).
- Android, Windows, web, Linux, macOS and iOS build jobs are defined in `.github/workflows/build-release.yml`.
- Steam identity linking now has a server-verified OpenID flow in source code; it is not live until the API is deployed and its Firebase server environment is configured. Epic and PlayStation still require separate approved provider integrations.
- The cloud API remains a control-plane prototype. It does not provide GPU game streaming or a live game catalog.


## Firebase account setup
The Android app initializes Firebase using the registered `com.nova.cloud` app. NOVA email/password authentication and a per-user Firestore profile are implemented in the client.

Before sign-in can work in production, in Firebase Console for project `nova-super-app-39f7f`:
1. Enable **Authentication → Sign-in method → Email/Password**.
2. Create/enable the **Cloud Firestore** database.
3. Deploy the repository rules with `firebase deploy --only firestore:rules --project nova-super-app-39f7f` from a trusted Firebase CLI session.

The Firestore rules restrict each profile to its authenticated owner. Do not make the database public. The same Firebase project can provide shared NOVA identities, but NOVA APP must also initialize this project and use the same Auth tenant/profile schema. Windows and web need their own registered Firebase app configuration before Firebase sign-in is enabled there.

Steam OpenID linking is implemented in source, including verified Firebase user binding, one-time state, duplicate-link protection, status and unlink routes. It is not deployed/configured yet. Steam library import is not implemented; Epic and PlayStation require separate approved integrations. Cloud game streaming is still a prototype and needs licensed game rights, GPU hosts, a session orchestrator and low-latency media transport.


## Controller hub and game library
- The Android Controller Hub requests Bluetooth Connect permission, lists paired Bluetooth devices and Android-recognized connected gamepad input devices, and provides an animated status panel.
- Controller mapping labels, stick sensitivity, dead zone, and axis inversion can be configured and stored locally on the device. These are NOVA-side preferences; they are not injected into third-party games until a compatible game/stream input runtime consumes them.
- The library includes Play actions. On Android, supported catalog entries attempt to launch their installed official app package; if it is not installed or is unavailable, NOVA opens the official publisher/store page. PC and console entries open their official platform pages.
- This build does not yet include cloud game streaming. Real remote play requires GPU hosts, a licensed game/session service, and a low-latency video/audio/input transport. A Play button is not evidence of a cloud session.


## Windows desktop parity
- The shared Flutter screens, game catalog, store links, account UI, and locally saved NOVA controller preferences are included in the Windows build.
- The Controller Hub avoids calling the Android-only method channel on Windows. It can open Windows Bluetooth settings and keeps mapping/sensitivity/dead-zone preferences locally. Direct Windows controller enumeration and a native input bridge are not implemented yet; key capture depends on events exposed by Windows/Flutter.
- Windows Firebase Authentication remains disabled until a Windows app is registered in Firebase project `nova-super-app-39f7f` and its generated Windows options are added. Android Firebase options must not be reused as Windows app credentials.
- Android-only device inspection, thermal readings, display-mode selection, and Android package launching are not applied to Windows. Windows games continue through their official PC launchers/store pages.



## Security hardening

NOVA includes a security baseline for server-verified account linking, Firebase authorization, origin restrictions, security headers and basic API rate limiting. Production deployment still requires HTTPS, least-privilege Firebase Admin credentials, a distributed WAF/rate limiter, App Check, monitoring, backups and a reviewed Firestore rules deployment. See [docs/security-hardening.md](docs/security-hardening.md). Source-level safeguards do not constitute a penetration test or security certification.

## Unified gaming platform integrations
- The Account Hub lists official entry points for Steam, Epic, PlayStation Network, Xbox, EA app, Ubisoft Connect, Battle.net, Riot Games, and Google Play.
- These are currently official-site links, not verified account connections or imported libraries. The UI explicitly keeps them in a pending state.
- The secure backend/OAuth design, provider restrictions, and release gates are documented in `docs/platform-integrations.md`.


## Release signing and Windows installer
- Android CI creates a release APK. Without signing secrets it is explicitly labeled unsigned and is for testing only.
- To publish a signed Android APK, add these GitHub Actions repository secrets: `NOVA_ANDROID_KEYSTORE_BASE64`, `NOVA_ANDROID_KEYSTORE_PASSWORD`, `NOVA_ANDROID_KEY_ALIAS`, and `NOVA_ANDROID_KEY_PASSWORD`. Keep the keystore and passwords private; never commit them.
- Windows CI packages the full Flutter runtime as a portable ZIP and creates a Windows installer named `NOVA-CLOUD-GAMING-Setup.exe`. The installer is not Authenticode-signed unless a trusted code-signing certificate is separately configured.
- Firestore profile reads and writes require a verified Firebase email. Deploy updated rules to the Firebase project before relying on this enforcement.
- The current Firebase client registration is Android-only. Windows Firebase sign-in remains disabled until the Windows app is registered and its generated options are configured.


## Steam identity linking
- The Account Hub includes a Steam OpenID connect/status/unlink panel.
- The backend verifies the NOVA Firebase ID token, verifies the OpenID assertion with Steam, and binds the SteamID to the NOVA UID.
- Configure the server using the checklist in [docs/steam-openid-deployment.md](docs/steam-openid-deployment.md).
- Build clients with `--dart-define=NOVA_API_BASE_URL=https://YOUR-API-HOST`.
- The Render blueprint uses a Starter service; review billing and approve deployment before creating a hosted service.
- Steam identity linking does not import the user's game library or grant game access.


## Authenticated cloud queue prototype
- Queue requests now require a verified NOVA Firebase ID token and are stored in Firestore, scoped to the requesting NOVA UID.
- A user may have at most three waiting prototype requests; status lookup only returns that user's own request.
- Firestore client rules explicitly deny direct access to queue requests, OAuth states and platform identity claims. The trusted API uses Firebase Admin SDK.
- This queue is request tracking only. It does not start a game, allocate a GPU, provide streaming, or guarantee a session. No GPU workers are attached.
- Deploy the updated `firestore.rules` before production use. Configure a Firestore TTL policy for `queueRequests.expiresAt` if automatic cleanup is desired.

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
- Account Hub currently opens official Steam, Epic and PlayStation sign-in pages; it does not yet perform OAuth linking or import libraries.
- The cloud API remains a control-plane prototype. It does not provide GPU game streaming or a live game catalog.

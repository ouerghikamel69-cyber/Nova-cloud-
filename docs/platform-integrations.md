# NOVA unified gaming account integrations

## Product goal
A single NOVA identity should present the user's game libraries from supported stores and platforms in one catalog across Android and Windows.

## Current client behavior
The Account Hub lists official entry points for Steam, Epic Games, PlayStation Network, Xbox, EA app, Ubisoft Connect, Battle.net, Riot Games, and Google Play. Opening one of these pages is **not** account linking. The UI must continue to show integrations as unlinked until a trusted server verifies the provider callback.

## Required architecture
1. Keep Firebase Authentication as the NOVA identity provider.
2. Add a trusted HTTPS backend for OAuth/OpenID callbacks. Never collect third-party passwords in NOVA and never put provider client secrets or refresh tokens in Flutter.
3. Use provider-specific, documented authorization flows. Steam can use its supported OpenID sign-in flow; other providers require their currently approved OAuth/API programs and scopes. PlayStation, Xbox, Epic, EA, Ubisoft, Battle.net, and Riot access is subject to each provider's developer approval and terms.
4. Validate state, nonce, redirect URI, issuer/audience, and callback signatures/tokens on the backend. Store encrypted provider tokens server-side only.
5. Associate each verified provider identity with the Firebase UID. Prevent duplicate account ownership and support unlink/revoke.
6. Import only library metadata the provider API permits. Normalize entries into a NOVA catalog with provider, external game ID, title, platform, ownership/access status, and last-synced time.
7. Keep store purchase, subscription, cloud streaming, and game entitlement checks with the provider or licensed streaming service. A linked account does not grant free access to paid games.
8. Expose authenticated endpoints for linking, status, unlinking, and library sync. Enforce per-user authorization and audit security-sensitive actions.

## Platform limitations
- Google Play is an Android storefront; it does not provide a general consumer API that lets NOVA import every user's complete Play library.
- Console libraries may have limited or unavailable public APIs. Do not scrape private account pages or request passwords.
- Windows and Android can share the same Flutter UI and backend identity, but each platform still uses its own native launch/runtime capabilities.
- Cloud play requires separate licensed GPU/session infrastructure and low-latency media/input transport; library linking alone does not implement streaming.

## Release gate
Do not label a provider as connected until the backend has verified the provider identity and persisted the connection. Do not claim full library import until a permitted API has returned the data successfully.


## NOVA storefront directory

The NOVA ALL-GAMES HUB exposes official web entry points for:
- PC storefronts and publisher launchers: Steam, Epic Games Store, Rockstar Games, EA app, Ubisoft Connect, Battle.net, Riot Games, GOG, Xbox/PC Game Pass, Microsoft Store, Amazon Games, itch.io, Humble Store, Fanatical, Green Man Gaming, IndieGala, Game Jolt, Minecraft and Roblox.
- Console/mobile storefronts: PlayStation Store, Nintendo eShop, Google Play and Google Play Games for PC.

These are official-site shortcuts opened through the platform browser. They do not install a desktop launcher, embed a third-party account session, or prove account linking. The Account Hub must display a provider as unlinked until a documented provider authorization flow has been verified by the NOVA backend. Store purchases and downloads remain with each provider.

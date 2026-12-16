# WERGHI DEVELOLOPPER — NOVA CLOUD API

This repository contains the first control-plane API scaffold for NOVA CLOUD.

## Current scope
- `GET /health` — health check.
- `GET /api/v1/config` — brand, region, unlimited-session policy, 1080p and 45 FPS target.
- `GET /api/v1/catalog` — intentionally empty until NOVA has licensed exclusive titles.
- `POST /api/v1/queue` — prototype queue entry.
- `GET /api/v1/queue/:id` — prototype queue status.
- `GET /api/v1/admin/overview` — protected overview using `NOVA_ADMIN_TOKEN`.

## Run locally
From `server/`:

```sh
npm start
```

The API listens on port 8080 by default.

## Important production requirements
This is a control-plane prototype, not a live game-streaming server. The queue and session state are in memory and reset when the process restarts. Before public launch, implement:
1. PostgreSQL for accounts, entitlements, catalog and durable session records.
2. Redis or an equivalent queue for concurrency and waiting-room state.
3. Secure authentication, parental/age-appropriate account controls, rate limiting, audit logs and secret rotation.
4. A GPU worker fleet and session orchestrator, plus a licensed game installation/launch pipeline.
5. Low-latency video/audio streaming and input relay (for example WebRTC with TURN where required).
6. Monitoring, abuse controls, backups, regional capacity and an incident process.

A regular web host can run the API but cannot replace GPU game-hosting machines. The NOVA target is 1920x1080 at up to 45 FPS; actual output depends on the game, encoder, network and GPU capacity. Unlimited session duration means no fixed timer cutoff, not guaranteed capacity: a fair waiting queue is required during peak demand.

Only add games for which WERGHI DEVELOLOPPER has the required distribution and streaming rights. Do not package third-party game files in this server.

## Deployment
`render.yaml` is an optional deployment blueprint for the API control plane. It does not provision GPU workers or a game-streaming fleet. Deploying any hosted service may incur charges; review the provider's plan and billing before enabling it.

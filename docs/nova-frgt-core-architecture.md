# NOVA FRGT Core Architecture

NOVA FRGT is the central graphics and performance engine for NOVA. All
NOVA-owned rendering features should enter through
`lib/engine/nova_frgt_core.dart`, rather than calling individual algorithms
from unrelated UI components.

## Core modules

- **FRGT Core:** central entry point, capability reporting and backend routing.
- **Frame Generation:** current CPU block-matching midpoint reference algorithm.
- **Ray Tracing:** planned renderer module; not implemented yet.
- **Graphics Quality:** planned NOVA renderer quality pipeline; not implemented yet.
- **Performance & Metrics:** native, generated and actually displayed frame
  counters remain independent. The renderer must report real presentation events.
- **Device Intelligence:** future platform capability detection and safe backend
  selection; no unsupported capability is assumed.
- **Security Core:** validates frame dimensions and buffer lengths, defaults
  external capture to disabled, and prohibits injection, anti-cheat interference,
  privilege escalation and credential collection.

## Integration contract

1. NOVA-owned renderers submit two consecutive RGBA frames to
   `NovaFrgtCore.generateFrame`.
2. The core validates dimensions and buffer sizes before processing.
3. The current backend is explicitly reported as
   `NOVA_CPU_BLOCK_MATCHING_REFERENCE`.
4. A platform backend may be advertised only after implementation, tests and
   device validation.
5. External-game capture requires a documented OS permission path and must
   respect each game's terms and anti-cheat rules. No injection or bypass is
   permitted.
6. Disabling FRGT stops further processing through the core.

## Capability status

| Capability | Status |
| --- | --- |
| CPU frame interpolation prototype | Implemented |
| Central FRGT facade and safe input validation | Implemented |
| Independent FPS metrics primitive | Implemented |
| Windows GPU backend | Not implemented |
| Android GPU backend | Not implemented |
| NOVA ray tracing renderer | Not implemented |
| Graphics quality renderer pipeline | Not implemented |
| Third-party game capture/integration | Not implemented |

## Next milestones

1. Add golden-image and motion/occlusion quality tests.
2. Define a renderer/backend interface and capability negotiation.
3. Implement a Windows GPU compute backend, then validate it on supported
   hardware.
4. Implement an Android Vulkan backend with device/driver capability checks.
5. Build ray tracing and graphics-quality features inside the NOVA-owned
   renderer.
6. Add permission-based telemetry and resource/thermal safeguards.

Never claim a feature is active merely because its UI control exists. Native,
generated and displayed FPS must never be conflated.

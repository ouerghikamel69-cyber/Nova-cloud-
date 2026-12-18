# NOVA FRGT game integration pack

## Goal

Integrate NOVA FRGT into games through explicit, engine-owned render hooks. This is a local rendering technology: frame data stays on the player's device and is processed by the local graphics runtime. It is not cloud gaming, a global driver override, or a promise of universal compatibility.

## Current implementation status

The native SDK contract exists, but its runtime currently reports **zero supported processing features**. `process_frame` returns `NOVA_FRGT_ERROR_UNSUPPORTED_FEATURE`. Vulkan resource contracts and shader validation pass CI, but the complete GPU frame graph, presentation hand-off, D3D12 backend, and engine adapters are not implemented. Therefore this integration pack is an adapter specification and starter documentation, not a claim that games can enable FRGT today.

## Integration tiers

| Tier | Integration | What it means |
|---|---|---|
| A | Official engine plugin | Game developer includes the NOVA plugin and calls it from the render graph. |
| B | Direct SDK integration | A custom engine calls the versioned C ABI with engine-owned resources. |
| C | Launch-only compatibility | NOVA launches an installed game but does not alter its rendering. |

A game is FRGT-enabled only after its runtime reports the specific feature in `supported_features`, all required resources are supplied, and the feature passes a real-device validation suite. Launch-only compatibility must never be displayed as FRGT-enabled.

## Planned adapter targets

- Unreal Engine: renderer module / Render Dependency Graph integration.
- Unity: native rendering plugin scheduled by supported render-pipeline events.
- Custom engines: direct Vulkan or Direct3D 12 integration.
- Other engines: evaluate their documented native rendering extension points individually.

## Render integration contract

1. Query `nova_frgt_get_api(NOVA_FRGT_SDK_VERSION)`.
2. Initialize with a graphics device owned by the game.
3. Query capabilities and enable only the returned feature bits.
4. Obtain color, depth, motion-vector and output resources from the engine's documented render graph.
5. Validate format, extent, usage, layout/state, queue ownership and lifetime.
6. Record work only into the engine-authorized command context.
7. Apply explicit barriers and synchronization; retain engine ownership of resources.
8. Hand the output back to the game's renderer before presentation.
9. Measure native, generated and displayed frame rates separately.
10. Disable cleanly and return to the game's native renderer on any unsupported state or error.

## Safety and compatibility boundaries

- No process injection, DLL hijacking, memory patching, anti-cheat bypass, protected-process access, or replacement of graphics drivers.
- Do not intercept or modify a game unless its developer or the platform explicitly permits the integration.
- Anti-cheat compatibility is never assumed; the game publisher must approve the integration.
- Never advertise a feature based solely on the presence of a Vulkan/D3D12 device or a shader file.
- Unsupported devices and games continue using their original renderer.

## Release gates

A plugin is not production-ready until it has: a real adapter build against a supported engine version, automated resource-contract tests, GPU execution tests, synchronization/presentation validation, visual-quality comparisons, performance telemetry, device-loss recovery, and publisher/anti-cheat approval where applicable.

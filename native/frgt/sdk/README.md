# NOVA FRGT Game Integration SDK (Contract v1)

This folder defines the first versioned game-integration ABI for supported game engines.

## Important status

**This is an SDK contract/header, not a shipped runtime or a working in-game plugin.**
The repository does not yet export `nova_frgt_get_api`, implement the callbacks, or provide a complete Vulkan/D3D12 frame-processing backend. Do not link a game against this header until the matching runtime binary and resource-state contract are delivered and tested.

## Intended integration model

A game or engine plugin explicitly:
1. Loads the official NOVA FRGT runtime supplied with the game or installed through an authorized integration.
2. Requests the API version using `nova_frgt_get_api(NOVA_FRGT_SDK_VERSION)`.
3. Passes the engine-owned graphics device and supported native resources.
4. Queries hardware/runtime capabilities before enabling a feature.
5. Supplies current/previous color, depth and motion-vector resources at the documented point in the render graph.
6. Lets NOVA FRGT record work only into the engine-authorized command context.
7. Performs the documented barriers, queue ownership transfers and lifetime management before consuming output.

The engine retains ownership of all device and texture handles. NOVA FRGT must never destroy engine-owned handles. The runtime must reject unsupported API/format/state combinations rather than silently corrupt rendering.

## Engine support

- **Unreal Engine:** implement a Render Dependency Graph (RDG) plugin/module that obtains textures and command context from the renderer and invokes the SDK at an explicit render pass.
- **Unity:** implement a native rendering plugin and schedule work through supported render-pipeline/plugin events. Use graphics fences and supported native texture interop.
- **Custom Vulkan/D3D12 engines:** integrate directly at a render-graph pass with explicit resource transitions and synchronization.

These adapters are not included yet. No arbitrary third-party game process hooking, DLL injection, anti-cheat bypass, or driver replacement is part of this design.

## Feature prerequisites

- Frame Generation: consecutive color frames, reliable motion vectors, frame timing, depth where available, and engine-controlled presentation.
- Super Resolution: low-resolution color input, output target, correct color-space metadata, trained model artifact and a validated backend.
- AI Anti-Aliasing: temporal history and motion/depth inputs; the feature must be separately implemented and quality-tested.
- Ray Reconstruction: actual ray-tracing data and a compatible ray-tracing backend; a capability probe alone is insufficient.

## Compatibility policy

A feature is enabled only when the runtime reports it in `supported_features` and all resource requirements are met. Unsupported devices fall back to the game's native renderer. The game must be able to disable NOVA FRGT cleanly.

## ABI rules

- All structs carry `struct_size` for forward-compatible validation.
- Enum values are stable and append-only.
- Native handles are opaque and owned by the engine.
- The runtime must validate every pointer, extent, format, state, and device capability.
- The runtime must not assume that a feature is supported merely because the graphics API is Vulkan or D3D12.

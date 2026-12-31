# NOVA external-game integration and editor foundation

## Scope and safety boundary

NOVA supports external games only when the game developer or engine exposes an approved integration point: an embedded NOVA SDK, an authorized Unreal/Unity/native plugin, or a capture-only workflow. The launcher does not inject code into arbitrary processes, patch protected executables, bypass DRM, or interfere with anti-cheat.

## External-game render path

1. The game opts in and creates a `NovaExternalGameAdapter`.
2. The game supplies its own RGBA frame, dimensions, stride, and timestamp.
3. NOVA validates the buffer and requested feature flags.
4. The adapter reports only capabilities it has actually implemented and tested.
5. The game remains responsible for GPU resources, command queues, synchronization, and presentation.
6. NOVA returns a result and timing; unsupported features fail closed rather than being advertised as active.

The Dart contract is in `lib/engine/nova_external_game_sdk.dart`. It is an SDK contract and registry, not a native Vulkan/DX12 implementation. Native adapters still need to be written and validated separately for each supported engine/platform combination.

## NOVA Editor

The first editor foundation is a versioned, renderer-independent scene document in `lib/editor/nova_game_editor_core.dart`. It supports:
- scene objects and asset references;
- position, rotation, and scale transforms;
- visibility changes and immutable object updates;
- JSON serialization/deserialization;
- validation of IDs, asset references, finite transform values, and project version.

This is not yet a Blender replacement or a full 3D viewport. Next implementation stages are: native file import/export, glTF 2.0 interchange with Blender, material/PBR editing, hierarchy/outliner, viewport renderer, undo/redo, and platform-specific GPU preview.

## Platform targets

- Android: Vulkan native adapter and Android lifecycle/surface integration.
- Windows: Vulkan and Direct3D 12 adapters.
- Linux: Vulkan adapter.
- Other platforms: disabled until a backend is implemented and tested.

## Readiness policy

A feature is marked ready only after its adapter is built for the target platform, passes contract tests, and is validated on real hardware. A capability declaration alone is not proof of performance or compatibility with every game.

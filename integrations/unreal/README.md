# NOVA FRGT for Unreal Engine

## Adapter target

Implement a native Unreal Engine plugin that inserts NOVA FRGT passes into the renderer's Render Dependency Graph (RDG). The game developer must add the plugin to the project and explicitly enable the integration. Do not attach to arbitrary Unreal processes.

## Planned module layout

```
NOVAFrgt/
  NOVAFrgt.uplugin
  Source/
    NOVAFrgt/
      NOVAFrgt.Build.cs
      Public/
        NOVAFrgtModule.h
        NOVAFrgtSettings.h
      Private/
        NOVAFrgtModule.cpp
        NOVAFrgtRdgPass.cpp
        NOVAFrgtRuntimeLoader.cpp
```

## Required implementation sequence

1. Confirm the exact Unreal Engine versions and RHI backends to support.
2. Load the NOVA runtime from an application-controlled, signed plugin location.
3. Query the SDK version and runtime capabilities; current runtime advertises zero features, so the adapter must remain inactive.
4. Obtain RDG texture references and render-graph execution context only through supported Unreal renderer APIs.
5. Translate supported texture metadata into the NOVA frame-resource contract without taking ownership of RHI resources.
6. Insert a pass at a documented point in the RDG graph, with correct resource access declarations and transitions.
7. Keep all command recording on the render/RHI thread as required by the engine version.
8. Return output through an RDG-managed texture before the game's normal post-processing/presentation stages.
9. Add graceful fallback, device-loss handling and per-feature telemetry.

## Feature requirements

- Frame generation: previous/current color, motion vectors, frame timing and presentation integration.
- Super resolution: input/output textures, trained model artifact and validated GPU backend.
- AI anti-aliasing: temporal history, motion vectors and depth.
- Ray reconstruction: compatible ray-tracing data and a complete ray-tracing backend.

## Validation matrix

Build and test each supported Unreal version separately across DX12 and Vulkan where supported. Verify editor and packaged builds, GPU vendors, resize/minimize, device loss, HDR/color-space handling, dynamic resolution, and clean disable/uninstall.

## Current status

Specification only. No Unreal plugin module or RDG pass is currently shipped. The SDK runtime is not yet capable of processing frames; do not enable FRGT in a game until runtime capability bits and hardware tests prove support.

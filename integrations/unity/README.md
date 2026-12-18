# NOVA FRGT for Unity

## Adapter target

Implement a Unity native rendering plugin and managed package. The game developer explicitly installs the package and schedules rendering work through supported Unity render-pipeline/plugin events. Do not attach to arbitrary Unity processes.

## Planned package layout

```
com.nova.frgt/
  package.json
  Runtime/
    NOVAFrgt.asmdef
    NOVAFrgtSettings.cs
    NOVAFrgtNative.cs
  Plugins/
    Windows/
    Android/
  Documentation~/
    Integration.md
```

## Required implementation sequence

1. Select and publish exact supported Unity editor versions and render pipelines (URP, HDRP, Built-in).
2. Implement a versioned managed wrapper for the NOVA C ABI with explicit library-load errors.
3. Query runtime capabilities; current runtime advertises zero processing features, so managed settings must show features as unavailable.
4. Obtain native texture handles only through documented Unity APIs and supported plugin events.
5. Schedule native work at an explicit render-pipeline point; do not assume a texture handle is valid outside its documented lifetime.
6. Use graphics fences and the pipeline's supported synchronization mechanisms before reading or presenting output.
7. Keep texture ownership with Unity; never release or destroy engine-owned native handles.
8. Add a clean no-op/fallback path when the runtime, API, device, render pipeline or feature is unsupported.

## Platform notes

- Windows support requires a separately implemented and tested graphics backend (D3D12 and/or Vulkan); the current SDK runtime only accepts Vulkan.
- Android support requires an approved native rendering integration and device/API validation. Android app sandboxing does not allow NOVA to modify unrelated apps' render pipelines.
- Validate each Unity render pipeline and graphics API independently; package availability does not imply feature availability.

## Current status

Specification only. No Unity package, native plugin binary, or working frame-processing adapter is currently shipped. The SDK runtime does not yet process frames. Do not present the package as a working DLSS-equivalent until GPU execution, synchronization, presentation and visual-quality tests pass on real devices.

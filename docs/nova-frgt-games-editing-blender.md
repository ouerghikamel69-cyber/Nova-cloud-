# NOVA FRGT for Games, Editing and Blender

## Current integration scope

NOVA FRGT now has a vehicle graphics profile preview in the Flutter Booster screen. Its animated preview is a UI showcase. Saved settings are local profile data; they do not yet drive a real-time 3D renderer, alter third-party game rendering, or provide hardware ray tracing.

The Blender integration in `integrations/blender/nova_frgt_blender_addon.py` is an early scene-profile bridge. It exports scene metadata, selected render intent and Principled BSDF material values to JSON. It does not replace Blender Cycles/Eevee, install a render engine, or compile NOVA GPU shaders.

## Blender add-on installation

1. Open Blender and choose **Edit → Preferences → Add-ons → Install from Disk**.
2. Select `integrations/blender/nova_frgt_blender_addon.py`.
3. Enable **NOVA FRGT Scene Bridge**.
4. In the 3D Viewport, open the sidebar with **N** and choose the **NOVA FRGT** tab.
5. Set the profile and rendering intent, then choose **Export NOVA FRGT Scene Profile**.
6. Save the resulting JSON file with the Blender project.

## Game and editing workflow target

- Game runtime: per-game profiles, frame pacing, upscaling, temporal reconstruction and GPU effects only through supported engine/plugin/render APIs.
- Editing: export/import scene profiles, material metadata and consistent look presets.
- Blender: scene/material metadata bridge first; a future renderer integration needs a real Vulkan/DX12 backend, shader validation, resource lifetime/synchronization and render-quality tests.

## Profiles

- Performance: prioritize frame time and lower-cost effects.
- Cinematic: balanced material, bloom, fog and grading intent.
- Ultra: request high-quality effects; actual ray tracing is only possible on a supported renderer and GPU.

## Validation status

The add-on source is committed but has not yet been run inside Blender. Flutter analyze, automated tests, Android APK and Windows builds have not been run for these changes. Do not describe these features as production-ready until those validations and real GPU tests pass.

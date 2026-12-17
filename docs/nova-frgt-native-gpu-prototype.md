# NOVA FRGT Native GPU Prototype — Milestone 1

This milestone starts the native GPU implementation with Vulkan shader sources.
It is a prototype foundation, not yet a production GPU backend and not yet
connected to Flutter's live rendering pipeline.

## GPU frame generation shader

native/frgt/shaders/frame_generation.comp is a Vulkan compute shader that
generates a midpoint frame from two RGBA8 input images and a per-pixel motion
field. Motion vectors are expressed in pixel units. Each output pixel samples
the previous and current images at half-motion offsets and blends the samples.

Important current limitation: the shader expects a motion field supplied by
the caller. The existing Dart block-matching implementation is still the only
working motion estimator. Native GPU motion estimation, resource upload,
descriptor/pipeline creation, synchronization, and readback/presentation are
not wired yet. Therefore this source file alone does not enable GPU frame
generation in the shipped app.

## Vulkan ray tracing shader prototype

- raygen.rgen: launches camera rays against a Vulkan acceleration structure.
- miss.rmiss: supplies a background color.
- closesthit.rchit: basic hit shading.

These shaders require Vulkan ray tracing support and a valid top-level
acceleration structure (TLAS). The native acceleration-structure builder,
shader binding table, ray-tracing pipeline, materials, and renderer integration
are not implemented yet. The shaders do not activate ray tracing in games or
in the current NOVA UI.

## Next engineering steps

1. Add native Vulkan device/extension capability probing for Android and
   Windows, without guessing from GPU model names.
2. Build and validate SPIR-V in CI using glslangValidator.
3. Implement native Vulkan resource management, compute pipeline and command
   submission for frame generation.
4. Implement motion estimation on GPU and validate image quality/latency.
5. Build the DXR path for supported Windows devices.
6. Implement acceleration structures, shader binding tables and a controlled
   NOVA-owned renderer path for ray tracing.
7. Register a native backend only after runtime tests pass. Until then, the CPU
   reference backend remains selected and capability flags stay false for GPU
   acceleration and ray tracing.

## Safety and scope

The implementation processes NOVA-owned frame buffers. It does not inject
into third-party processes, bypass anti-cheat, or silently capture other apps.
External-game support requires explicit supported APIs and OS permissions.
Shader compilation validation proves shader syntax/SPIR-V generation only; it
does not prove runtime execution or performance.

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


## Frame-generation quality pass

The CPU reference path now performs block matching in both temporal directions.
Each block exposes a normalized confidence score derived from forward/backward
motion consistency and the photometric matching error. Ambiguous or occluded
blocks fall back to an unwarped temporal blend instead of applying a low-quality
motion vector. Equal-cost matches prefer the smallest displacement to avoid
drifting on flat or repeated image regions.

The Vulkan compute shader now accepts a per-pixel `vec4` motion field:
`xy` is pixel displacement, `z` is confidence in the 0..1 range, and `w`
is reserved. Pixels below the confidence threshold use a temporal blend.
The native upload path must expand the CPU block confidence field into the
per-pixel GPU buffer (or provide an equivalent GPU confidence estimator).

The NOVA FRGT Lab reports average motion confidence and the number of blocks
that used the conservative fallback. These diagnostics describe only the
supplied NOVA-owned test frames; they are not external-game FPS or capture data.

Validation remains pending in GitHub Actions for the latest commits. A passing
Dart test suite and shader compilation check still do not establish real-time
GPU performance. Native Vulkan/D3D12 resource management, synchronization,
motion estimation, presentation, and hardware testing remain outstanding.


## NOVA FRGT UHD super-resolution foundation

`native/frgt/shaders/ai_uhd_upscale.comp` adds a 2x residual-CNN inference
kernel for Vulkan compute. It uses a 3x3 feature neighborhood, 16 hidden
channels, ReLU activation, and a bounded RGB residual over a bilinear baseline.
Its weight layout is specified in
`native/frgt/models/uhd_sr_model_contract.json`.

Important: this repository does NOT yet contain trained weights. The shader is
an inference kernel contract, not a trained AI model and not an enabled feature.
The runtime must reject missing, malformed, untrusted, or incompatible weights.
A model must be trained/licensed, evaluated against a held-out image set, and
benchmarked on target GPUs before the AI capability can be enabled. The
2x output path can turn 1920x1080 into 3840x2160 when the source and device
budget permit; this is not a promise of real-time 4K performance.

`lib/engine/nova_uhd_reconstruction.dart` provides a deterministic CPU 2x
bilinear fallback for NOVA-owned RGBA buffers. It is explicitly marked
`isAi=false` and must not be presented as AI upscaling.

## Ray tracing shading pass

The closest-hit shader now includes a prototype diffuse, specular, and rim
lighting response. Its current normal is derived from barycentric hit
coordinates as a visual placeholder, not from real mesh vertex normals.
Production-quality ray tracing still requires real geometry/material buffers,
BLAS/TLAS construction, shader binding table management, a Vulkan ray-tracing
pipeline, synchronization, and a NOVA-owned scene renderer. The shader does
not enable RT in third-party games.

## Validation gates

CI compiles the UHD compute shader to SPIR-V alongside the frame-generation
and ray-tracing shader stages. Shader compilation is a syntax/build gate only.
It does not prove trained-model quality, GPU dispatch, hardware ray tracing,
frame pacing, or 4K throughput. GPU and AI capabilities remain false until
native runtime integration and hardware tests pass.

# NOVA FRGT v0.4 — audit and cloud integration record

## Source reviewed

This audit is based on the uploaded `NOVA_FRGT_v0.4.zip` (25 archive entries).
The archive identifies itself as an experimental CPU reference plus draft Vulkan
compute shaders. It explicitly states that it is not a shipping graphics
technology and is not integrated with NOVA CLOUD.

## Verification performed

Command: `python3 -m unittest discover -s tests -v`

Result in the available Python environment: **36 tests passed, 0 failed**.

The test suite covers:
- block motion estimation and midpoint synthesis;
- separate native, generated and displayed frame accounting;
- CPU utilization sampling and optional GPU/thermal probe contracts;
- bilinear scaling, sharpening and mip-chain operations;
- analytic ray/sphere and ground-plane rendering, shadows and one reflection;
- deterministic output and PNG writing.

This validates the tested CPU reference behavior only. It does not validate GPU
shaders, target hardware, real-game image quality, or real-time performance.

## v0.4 module inventory

| Module | Implemented reference behavior | Important boundary |
|---|---|---|
| `frgt_cpu/frame_gen.py` | SAD block matching, midpoint synthesis, separate FPS counters | Integer-pixel motion; no occlusion, temporal history or real-time GPU path |
| `frgt_cpu/raytrace.py` | CPU ray tracer with spheres, ground, hard shadows, Lambert shading and one reflection bounce | Analytic primitives only; no meshes/BVH or hardware ray tracing |
| `frgt_cpu/graphics_quality.py` | Bilinear upscale, box blur/unsharp sharpening, mip chain and mip selection | No learned/bicubic/Lanczos upscale, texture compression or anisotropic filtering |
| `frgt_cpu/monitor.py` | Process CPU utilization, Linux thermal-zone reading, NVIDIA/AMD GPU probes | GPU probes are unverified on target hardware; thermal zone is not necessarily CPU temperature |
| `gpu/shaders/*.comp` | Draft Vulkan GLSL motion and midpoint compute kernels | Not compiled, no Vulkan host/runtime, no GPU execution evidence |

## Measured CPU reference timings stated by v0.4

These are the archive's development-sandbox measurements, not NOVA target-device
benchmarks:
- Frame generation 128x128: about 211 ms per generated frame.
- Frame generation 256x256: about 841 ms per generated frame.
- 1920x1080 frame generation: about 27 seconds, estimated rather than measured.
- CPU ray tracing: about 62 ms at 320x240 and 289 ms at 640x480.
- Bilinear 2x upscale plus sharpening to 640x480: about 66 ms.

Consequently, v0.4 is not a real-time game frame-generation implementation.
No 4K/30, 4K/60 or 4K/120 claim is supported by these measurements.

## NOVA CLOUD integration boundary

The Flutter repository currently contains a separate Dart CPU reference in
`lib/engine/nova_frgt_engine.dart` and a FRGT Lab test panel. That Dart
implementation accepts two RGBA frames and returns a generated midpoint,
motion vectors, processing duration and a CPU-reference backend label.

The uploaded Python package is not a drop-in Flutter runtime dependency.
Its NumPy modules, Python tests, binary golden fixtures and PNG samples have
not been silently copied into the Flutter app. The web deployment cannot run
this Python CPU prototype as a native in-process GPU backend.

The cloud-hosted NOVA CLOUD web application is a distribution/UI surface; it
does not provide access to a visitor's local GPU. GPU execution must occur in
the local Windows/Android application or in a separately designed remote
rendering service with explicit hardware, cost, latency and privacy controls.

## Next engineering milestones

1. Keep the Python CPU package as a reference oracle and preserve its tests.
2. Establish a stable frame format, color-space contract, stride/alignment,
   motion-vector convention and capability reporting shared by Dart/native code.
3. Compile and validate Vulkan GLSL with a real shader compiler; add a host
   backend that owns images, buffers, descriptors, synchronization and dispatch.
4. Add Android Vulkan capability detection and device/thermal fallback.
5. Add a Windows backend (Vulkan first for shared shader parity; D3D12 later
   where a supported host implementation and test machine are available).
6. Feed motion vectors and depth from a NOVA-owned renderer when available;
   pixel-only block matching remains a fallback.
7. Add scene-cut, disocclusion and confidence handling before attempting
   higher-quality frame interpolation.
8. Develop GPU ray tracing only on supported APIs/devices, with CPU rendering
   retained as a reference test path.
9. Benchmark native FPS, generated FPS, displayed FPS, frame-time percentiles,
   generation latency, GPU utilization, power and temperature separately.
10. Run device-specific visual and performance validation before advertising
    support.

## Release rule

A backend is labelled **experimental** until its shaders compile, automated
reference comparisons pass, and it runs on named target hardware. A platform
is labelled **supported** only after repeatable device tests. Never label a
draft shader or synthetic demo as a working external-game feature.

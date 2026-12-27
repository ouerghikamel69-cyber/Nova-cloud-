# NOVA FRGT SUPER ENGINE 1.0
## Engineering release specification

Status: **engineering target / not yet a production release**  
Product targets: **Android and Windows**. Linux, iOS and macOS are not release targets.

## 1. Product definition

NOVA FRGT (Frame Generation, Ray Tracing, Graphics Technology) is a local graphics-processing engine. The Flutter application is its control surface; graphics work must execute in a native runtime on the user's device. A hosted web page cannot access a visitor's local GPU.

The engine must never report a feature as enabled merely because a setting exists. Capability flags are runtime-derived and must remain false until the relevant backend, device and validation suite are available.

## 2. Runtime architecture

- Flutter/Dart control plane: settings, per-game profiles, diagnostics, capability display and safe fallback.
- Native C/C++ runtime: frame/resource contracts, backend selection, command submission, synchronization, telemetry and error handling.
- Android backend: Vulkan through Android NDK; device capability and thermal-aware scheduling.
- Windows backend: Vulkan first for shared shader parity; Direct3D 12 as a separately validated backend.
- CPU reference backend: deterministic correctness oracle and fallback, not advertised as real-time GPU acceleration.

## 3. Feature modules and acceptance gates

| Module | Required implementation | Release gate |
|---|---|---|
| Frame generation | Motion vectors, forward/backward consistency, occlusion/disocclusion, scene-cut detection, confidence and temporal validation | Native GPU execution plus visual artifact and latency tests on named devices |
| AI UHD / super resolution | Versioned model manifest, tensor layout/color-space contract, trained weights, GPU inference path, 2x and 4x quality evaluation | Model checksum/shape validation and reproducible image-quality benchmarks |
| Ray tracing | Supported hardware/API query, acceleration-structure lifecycle, dispatch, barriers, denoising and fallback | Hardware execution test and reference-image comparison |
| AI anti-aliasing | Temporal history, edge reconstruction, motion/depth inputs and history rejection | Image-quality comparison across motion and scene cuts |
| Hybrid scheduler | CPU/GPU workload measurements, frame-time budget, thermal/power state, hysteresis and fallback | Repeatable device tests under sustained load |
| Game integration | Explicit supported integration interfaces, owned renderers, documented plugin/SDK or user-authorized capture path | Per-game compatibility and anti-cheat-safe validation; no process injection or anti-cheat interference |

## 4. Mandatory shared contracts

Every frame and tensor contract must define:
- dimensions, pixel format, row stride, alignment and color space;
- timestamps, frame sequence, motion-vector units and coordinate convention;
- resource ownership, lifetime, queue/fence state and synchronization;
- finite-value and overflow checks, upper memory limits and explicit error codes;
- deterministic fallback behavior when a capability or allocation is unavailable.

Invalid inputs, unsupported formats, device loss, out-of-memory, shader failure and thermal throttling must produce explicit status codes and safe fallback. No silent success.

## 5. Performance and quality telemetry

Report separately:
- native/source FPS, generated FPS and displayed FPS;
- p50/p95/p99 frame time and generation latency;
- CPU and GPU utilization, memory use, temperature/thermal state and power where available;
- dropped frames, interpolation confidence, scene cuts and fallback reason.

Never infer FPS uplift from generated-frame counters alone. Compare image quality and latency against a baseline at identical settings.

## 6. Security and compatibility

- Do not inject code into third-party game processes, bypass anti-cheat, escalate privileges or collect credentials.
- External game support must use documented APIs, approved overlays/capture interfaces or explicit integrations that comply with each game's rules.
- Use least-privilege permissions and keep frame data local by default.
- Unsupported devices fall back to the CPU/reference path or disable the feature with a clear explanation.

## 7. Release checklist

A release candidate is not 1.0 until all applicable gates are evidenced:
1. Dart contract and unit tests pass.
2. Native CPU reference tests pass.
3. Vulkan shaders compile for the declared target environment.
4. Native Vulkan runtime builds and runtime tests pass on CI.
5. Android Vulkan execution is verified on physical Android devices.
6. Windows Vulkan execution is verified on physical Windows GPUs.
7. D3D12 backend has its own implementation and hardware test before being advertised.
8. AI UHD weights are trained, versioned, checksum-verified and quality-tested at 2x/4x.
9. Frame generation is evaluated for occlusion, disocclusion, scene cuts, fast motion and latency.
10. Ray tracing is executed on supported hardware and compared with reference output.
11. Thermal/low-memory fallback is tested on low-end devices.
12. Per-game integrations are individually verified and do not interfere with anti-cheat.
13. Release artifacts are reproducible and signed through protected CI secrets.

## 8. Current verified baseline (repository evidence)

The current CI run validates Vulkan shader compilation, native Vulkan runtime compilation/tests, UHD model contract validation, and CPU-only scheduler/telemetry tests. These are useful engineering checks, but they do **not** prove GPU execution on a physical device, trained AI model quality, production frame generation, hardware ray tracing, D3D12 support, or universal third-party game compatibility.

Therefore this document defines the 1.0 target and honest release gates; it does not claim that the engine is already complete.

# NOVA FRGT — proprietary graphics technology

NOVA FRGT means **Frame Generation, Ray Tracing and Graphics Quality**. The
implementation in this repository is NOVA-authored code. Ownership of the
repository code does not imply patent exclusivity over the underlying ideas.

## First implementation milestone

`lib/engine/nova_frgt_engine.dart` contains a CPU reference implementation:
- accepts two RGBA frames from a NOVA-owned rendering pipeline;
- estimates block motion using sum-of-absolute-differences search;
- detects hard scene changes using a sampled normalized luminance difference;
- avoids misleading motion vectors across hard cuts and uses a temporal crossfade;
- warps and blends the two frames to synthesize a midpoint;
- returns the generated frame, motion vectors and processing duration.

This is a real frame interpolation prototype, not yet a real-time game feature.
It is not connected to third-party game capture, desktop overlays, Android
surface capture, or a GPU compute backend. CPU block matching is intentionally
a correctness/reference path and is not expected to reach 4K/120 FPS.

## Platform roadmap

1. Validate image quality, motion-vector correctness, scene cuts and occlusion.
2. Add a GPU compute backend for Windows (Direct3D 12 initially, Vulkan as an
   alternative) and Android (Vulkan where supported).
3. Integrate with a NOVA-owned renderer so the engine receives consecutive
   frames and motion/depth data directly.
4. Add optional, permission-based desktop capture integration on Windows.
   External-game support must be tested per graphics API and anti-cheat policy;
   no injection or anti-cheat bypass is part of this project.
5. Develop NOVA-owned ray tracing and graphics-quality modules. Hardware
   acceleration is available only where the GPU/API supports it; software
   fallback is a separate, slower mode.
6. Measure base FPS, generated FPS, displayed FPS, latency, GPU load and
   thermal behavior independently. Never present generated frames as native
   rendered frames.

## Current status

- CPU midpoint interpolation: implemented as a reference prototype.
- Hard scene-cut detection and safe crossfade fallback: implemented and covered by a Dart unit test.
- Windows GPU real-time backend: not implemented.
- Android GPU real-time backend: not implemented.
- Third-party game integration: not implemented.
- Ray tracing renderer: not implemented.
- 4K/120 FPS capability: not claimed; depends on hardware and measured results.


## v0.4 source audit

The uploaded CPU reference package was reviewed and its 36 Python unit tests passed in the available environment. See [NOVA FRGT v0.4 audit](nova-frgt-v0.4-audit.md) for the verified module inventory, stated CPU timings, integration boundaries and next milestones. The Python package remains a reference implementation; it is not represented as a GPU backend or as an integrated external-game feature.


## Independent FPS metrics API

`NovaFrgtMetrics` provides separate counters for native frames, generated frames and frames actually submitted for display. The renderer must call each recording method for its corresponding event; displayed FPS is not inferred by adding native and generated FPS. Generation processing time is recorded separately. Automated Dart tests cover the independent rates, monotonic timestamps and reset behavior. This is a metrics primitive, not yet a live game telemetry feed.

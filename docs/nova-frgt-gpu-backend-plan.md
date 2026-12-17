# NOVA FRGT GPU Backend Preparation

## Goal

This milestone prepares a stable backend boundary for the NOVA FRGT engine.
It does not claim that native GPU acceleration is already implemented.

## Backend contract

`lib/engine/nova_frgt_backend.dart` defines:
- `NovaFrgtBackend`: execution contract and truthful capability reporting;
- `NovaFrgtCpuReferenceBackend`: current CPU reference implementation;
- `NovaFrgtBackendRegistry`: platform-aware selection of available backends;
- `NovaFrgtBackendCapabilities`: feature flags supplied by the selected backend.

The central `NovaFrgtCore` validates user-owned frame buffers and routes work
through the selected backend. Unavailable backends are never selected, even if
they advertise a higher priority.

## Platform implementation plan

### Windows
A future native backend can implement Direct3D 12 compute or Vulkan compute.
Before registration it must pass hardware/driver checks, resource lifetime and
synchronization tests, device-loss recovery, image-quality tests, and latency
benchmarks. No game-process injection is required or permitted.

### Android
A future native backend can use Vulkan compute only after checking API level,
Vulkan version/extensions, queue availability, image formats, memory limits and
thermal constraints. Unsupported devices retain the CPU reference path or
disable frame generation when the workload is too expensive.

## Safety requirements

- Do not elevate privileges.
- Do not inject into third-party game processes.
- Do not bypass anti-cheat or DRM.
- Do not capture external content without explicit OS permission and user action.
- Bound image dimensions and validate buffer lengths before native allocation.
- Handle backend failure by disabling the feature or using a tested fallback.
- Expose only measured capabilities; never infer GPU support from device model
  names alone.

## Current truth

The CPU block-matching reference backend is the only registered backend.
Windows Direct3D 12, Windows Vulkan, Android Vulkan, ray tracing and third-party
game capture are not implemented by this milestone.

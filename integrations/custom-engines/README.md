# NOVA FRGT for custom game engines

Custom engines may integrate directly through `native/frgt/sdk/nova_frgt_sdk.h`, provided the game developer controls the renderer and explicitly authorizes the integration.

## Current API limitation

The versioned C ABI is present, but the current runtime accepts Vulkan initialization only, reports zero supported features, rejects enabled processing features, and returns `NOVA_FRGT_ERROR_UNSUPPORTED_FEATURE` from `process_frame`. The current frame-resource ABI is not yet a complete cross-API resource contract. Do not call it a production processing backend.

## Vulkan integration requirements

- Supply engine-owned VkDevice, VkPhysicalDevice and queue context.
- Extend the resource ABI to carry image views, formats, extents, layouts, usage flags, sample counts and queue-family ownership.
- Validate physical-device format/usage support and image-view compatibility.
- Allocate and manage NOVA-owned descriptor pools/sets and intermediate resources.
- Record image transitions and compute dispatches in an engine-authorized command buffer.
- Synchronize with explicit barriers, semaphores/fences and queue ownership transfers.
- Hand output back to the engine before its normal presentation path.

The existing Vulkan frame contract validates metadata only; it cannot prove opaque handles are live or synchronization is correct.

## Direct3D 12 integration requirements

A D3D12 backend is not implemented. It must be designed separately around engine-owned ID3D12Device/command queue/resource handles, descriptor heaps, resource states, command lists, fences and explicit output hand-off. Do not reinterpret Vulkan handles or states as D3D12 equivalents.

## Required acceptance tests

- API/version mismatch and unsupported-feature rejection.
- Invalid/null/stale resource handles and mismatched extents/formats.
- Resource-state/layout and queue ownership validation.
- GPU execution and synchronization under frame overlap.
- Device removal/loss and runtime shutdown/reinitialization.
- Visual comparisons and performance counters on multiple GPU vendors.
- Native, generated and displayed FPS reported separately.

The game must retain a complete native-renderer fallback at every stage.

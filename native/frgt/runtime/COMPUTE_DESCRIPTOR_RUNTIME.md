# Vulkan compute descriptor runtime

This module adds the descriptor allocation stage between pipeline creation and command dispatch.

## Implemented

- Computes exact descriptor pool budgets for the current motion-estimation, frame-generation and AI-UHD shader layouts.
- Creates a Vulkan descriptor pool sized for a known pipeline set.
- Allocates descriptor sets against caller-owned pipeline descriptor-set layouts.
- Writes storage-image descriptors using the required `VK_IMAGE_LAYOUT_GENERAL`.
- Writes storage-buffer descriptors with explicit offset and range.
- Tracks remaining set capacity and rejects invalid handles/empty budgets.
- Destroys only the descriptor pool it owns; pipeline layouts and engine-owned resources remain caller-owned.

## Required caller ordering

1. Create the logical device and compute pipelines.
2. Create one descriptor pool using the pipeline kinds to be instantiated.
3. Allocate one set for each pipeline's descriptor-set layout.
4. Bind storage images and storage buffers to the exact shader bindings.
5. Ensure image views, image layouts, buffer ranges, memory visibility and queue ownership are valid before dispatch.
6. Record dispatches and the required barriers in a valid command buffer.
7. Keep all referenced resources alive until GPU execution completes.

## Limits and validation status

This module does not allocate images/buffers, load model weights, record barriers, submit command buffers, synchronize presentation, or expose a complete `process_frame` implementation. Descriptor writes are host-side Vulkan API calls and do not prove that the supplied resources are compatible or resident. Real-device execution tests are still required. The SDK must continue to advertise zero processing features until the full frame graph is implemented and validated.

# NOVA FRGT Vulkan frame resource contract
This milestone adds strict metadata validation before a Vulkan frame graph is allowed to record work. It is a validation layer, not a claim that the frame graph or any image-processing feature is already executing.

## Resource requirements
- Every image requires a non-null VkImage and VkImageView.
- Formats and extents must be valid and match the declared render/output extents.
- Images are single-sampled in the current compute path.
- Inputs require sampled usage; output requires storage usage and VK_IMAGE_LAYOUT_GENERAL.
- Each resource declares its current queue-family owner. VK_QUEUE_FAMILY_IGNORED is rejected.
- Current and output images may not alias. Frame generation also requires distinct previous-color and motion-vector resources.
- Temporal AA and ray reconstruction require depth. Ray reconstruction additionally requires motion vectors.
- Frame delta must be finite and in (0, 0.25] seconds.

## Ownership and synchronization
The game engine retains ownership of all images, views, queues, and command buffers. This validator does not create, destroy, transition, or submit resources. The engine must transition resources into the declared layouts and ensure queue ownership and write/read synchronization before a future frame-graph recorder.

## Validation boundary
Metadata checks cannot prove that opaque Vulkan handles are live, that a view was created from the stated image, or that a physical device supports a format/usage combination. Runtime integration must additionally query Vulkan format support, validate image-view compatibility, record barriers, submit with explicit fences or semaphores, and test on actual hardware. The SDK must continue to report zero processing capabilities until those steps are implemented and verified.

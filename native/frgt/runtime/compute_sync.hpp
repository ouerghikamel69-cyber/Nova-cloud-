#pragma once

#include <vulkan/vulkan.h>

namespace nova::frgt {

// Records the dependency between two FRGT compute passes for resources that
// remain in VK_IMAGE_LAYOUT_GENERAL. Call after the producer dispatch and
// before the consumer dispatch in the same command buffer. The caller owns
// resource allocation, queue submission, and cross-queue synchronization.
void record_compute_write_to_read_barrier(
    VkCommandBuffer command_buffer,
    VkBuffer buffer,
    VkDeviceSize buffer_size,
    VkImage image);

}  // namespace nova::frgt

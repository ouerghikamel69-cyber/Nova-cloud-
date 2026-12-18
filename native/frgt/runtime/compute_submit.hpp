#pragma once

#include <vulkan/vulkan.h>

namespace nova::frgt {

// Owns a transient command pool for one caller-selected compute-capable queue
// family. The queue itself remains owned by the host application.
struct VulkanComputeQueue {
  VkDevice device = VK_NULL_HANDLE;
  VkQueue queue = VK_NULL_HANDLE;
  VkCommandPool command_pool = VK_NULL_HANDLE;
  uint32_t queue_family_index = 0;
};

// Creates a command pool for the supplied queue family. The caller must ensure
// that the family supports compute and that the queue belongs to that family.
VulkanComputeQueue create_compute_queue_context(
    VkDevice device, VkQueue queue, uint32_t queue_family_index);

// Records one command buffer, submits it, waits for completion, then releases
// its fence and command buffer. The callback must only record commands; it
// must not submit the queue or retain the command buffer after returning.
// The caller must externally synchronize concurrent access to VkQueue.
void submit_compute_commands(
    const VulkanComputeQueue& context,
    void (*record_commands)(VkCommandBuffer command_buffer, void* user_data),
    void* user_data);

void destroy_compute_queue_context(VulkanComputeQueue& context) noexcept;

}  // namespace nova::frgt

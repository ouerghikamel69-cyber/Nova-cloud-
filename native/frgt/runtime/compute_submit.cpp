#include "compute_submit.hpp"

#include <stdexcept>
#include <string>

namespace nova::frgt {
namespace {

void check(VkResult result, const char* operation) {
  if (result != VK_SUCCESS) {
    throw std::runtime_error(std::string("NOVA FRGT ") + operation +
                             " failed: " +
                             std::to_string(static_cast<int>(result)));
  }
}

}  // namespace

VulkanComputeQueue create_compute_queue_context(
    VkDevice device, VkQueue queue, uint32_t queue_family_index) {
  if (device == VK_NULL_HANDLE || queue == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT compute device and queue are required");
  }

  VkCommandPoolCreateInfo info{VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO};
  info.flags = VK_COMMAND_POOL_CREATE_TRANSIENT_BIT |
               VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT;
  info.queueFamilyIndex = queue_family_index;

  VulkanComputeQueue context{};
  context.device = device;
  context.queue = queue;
  context.queue_family_index = queue_family_index;
  check(vkCreateCommandPool(device, &info, nullptr, &context.command_pool),
        "vkCreateCommandPool");
  return context;
}

void submit_compute_commands(
    const VulkanComputeQueue& context,
    void (*record_commands)(VkCommandBuffer, void*),
    void* user_data) {
  if (context.device == VK_NULL_HANDLE || context.queue == VK_NULL_HANDLE ||
      context.command_pool == VK_NULL_HANDLE || record_commands == nullptr) {
    throw std::invalid_argument("NOVA FRGT compute submission context is invalid");
  }

  VkCommandBufferAllocateInfo allocation{
      VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO};
  allocation.commandPool = context.command_pool;
  allocation.level = VK_COMMAND_BUFFER_LEVEL_PRIMARY;
  allocation.commandBufferCount = 1;

  VkCommandBuffer command_buffer = VK_NULL_HANDLE;
  check(vkAllocateCommandBuffers(context.device, &allocation, &command_buffer),
        "vkAllocateCommandBuffers");

  VkFence fence = VK_NULL_HANDLE;
  bool submitted = false;
  try {
    VkCommandBufferBeginInfo begin{VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};
    begin.flags = VK_COMMAND_BUFFER_USAGE_ONE_TIME_SUBMIT_BIT;
    check(vkBeginCommandBuffer(command_buffer, &begin), "vkBeginCommandBuffer");

    // The callback is intentionally limited to command recording. Queue
    // submission and lifetime management stay centralized in this function.
    record_commands(command_buffer, user_data);
    check(vkEndCommandBuffer(command_buffer), "vkEndCommandBuffer");

    VkFenceCreateInfo fence_info{VK_STRUCTURE_TYPE_FENCE_CREATE_INFO};
    check(vkCreateFence(context.device, &fence_info, nullptr, &fence),
          "vkCreateFence");

    VkSubmitInfo submit{VK_STRUCTURE_TYPE_SUBMIT_INFO};
    submit.commandBufferCount = 1;
    submit.pCommandBuffers = &command_buffer;
    check(vkQueueSubmit(context.queue, 1, &submit, fence), "vkQueueSubmit");
    submitted = true;
    check(vkWaitForFences(context.device, 1, &fence, VK_TRUE, UINT64_MAX),
          "vkWaitForFences");
  } catch (...) {
    // A failed fence wait must not cause a command buffer still executing on
    // the queue to be freed. Drain the queue before releasing submitted work.
    if (submitted) (void)vkQueueWaitIdle(context.queue);
    if (fence != VK_NULL_HANDLE)
      vkDestroyFence(context.device, fence, nullptr);
    vkFreeCommandBuffers(context.device, context.command_pool, 1,
                         &command_buffer);
    throw;
  }

  vkDestroyFence(context.device, fence, nullptr);
  vkFreeCommandBuffers(context.device, context.command_pool, 1,
                       &command_buffer);
}

void destroy_compute_queue_context(VulkanComputeQueue& context) noexcept {
  if (context.device != VK_NULL_HANDLE &&
      context.command_pool != VK_NULL_HANDLE) {
    vkDestroyCommandPool(context.device, context.command_pool, nullptr);
  }
  context = {};
}

}  // namespace nova::frgt

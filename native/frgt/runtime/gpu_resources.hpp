#pragma once

#include <vulkan/vulkan.h>

namespace nova::frgt {

// Selects a compatible Vulkan memory type. Preferred flags are a preference,
// not a hard requirement; required flags must all be present.
uint32_t select_memory_type(
    uint32_t memory_type_bits,
    const VkPhysicalDeviceMemoryProperties& properties,
    VkMemoryPropertyFlags required,
    VkMemoryPropertyFlags preferred = 0);

struct VulkanBufferResource {
  VkDevice device = VK_NULL_HANDLE;
  VkBuffer buffer = VK_NULL_HANDLE;
  VkDeviceMemory memory = VK_NULL_HANDLE;
  VkDeviceSize allocation_size = 0;
  uint32_t memory_type_index = 0;
};

struct VulkanImageResource {
  VkDevice device = VK_NULL_HANDLE;
  VkImage image = VK_NULL_HANDLE;
  VkDeviceMemory memory = VK_NULL_HANDLE;
  VkDeviceSize allocation_size = 0;
  uint32_t memory_type_index = 0;
};

// Creates and binds a dedicated allocation. The caller chooses usage and
// memory policy; device-local memory is recommended for GPU working resources.
VulkanBufferResource create_buffer_resource(
    VkPhysicalDevice physical_device, VkDevice device, VkDeviceSize size,
    VkBufferUsageFlags usage, VkMemoryPropertyFlags required,
    VkMemoryPropertyFlags preferred = 0);

VulkanImageResource create_image_resource(
    VkPhysicalDevice physical_device, VkDevice device,
    const VkImageCreateInfo& image_info,
    VkMemoryPropertyFlags required,
    VkMemoryPropertyFlags preferred = 0);

void destroy_buffer_resource(VulkanBufferResource& resource) noexcept;
void destroy_image_resource(VulkanImageResource& resource) noexcept;

}  // namespace nova::frgt

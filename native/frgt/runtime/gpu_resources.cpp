#include "gpu_resources.hpp"

#include <stdexcept>

namespace nova::frgt {
namespace {

void require_handles(VkPhysicalDevice physical_device, VkDevice device) {
  if (physical_device == VK_NULL_HANDLE || device == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT resource creation requires valid Vulkan devices");
  }
}

VkDeviceMemory allocate_for(
    VkPhysicalDevice physical_device, VkDevice device,
    const VkMemoryRequirements& requirements,
    VkMemoryPropertyFlags required, VkMemoryPropertyFlags preferred,
    uint32_t& memory_type_index) {
  VkPhysicalDeviceMemoryProperties properties{};
  vkGetPhysicalDeviceMemoryProperties(physical_device, &properties);
  memory_type_index = select_memory_type(
      requirements.memoryTypeBits, properties, required, preferred);

  VkMemoryAllocateInfo allocation{VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO};
  allocation.allocationSize = requirements.size;
  allocation.memoryTypeIndex = memory_type_index;
  VkDeviceMemory memory = VK_NULL_HANDLE;
  const VkResult result = vkAllocateMemory(device, &allocation, nullptr, &memory);
  if (result != VK_SUCCESS) {
    throw std::runtime_error("NOVA FRGT vkAllocateMemory failed: " +
                             std::to_string(static_cast<int>(result)));
  }
  return memory;
}

}  // namespace

uint32_t select_memory_type(
    uint32_t memory_type_bits,
    const VkPhysicalDeviceMemoryProperties& properties,
    VkMemoryPropertyFlags required,
    VkMemoryPropertyFlags preferred) {
  if (memory_type_bits == 0 || properties.memoryTypeCount == 0 ||
      properties.memoryTypeCount > VK_MAX_MEMORY_TYPES) {
    throw std::invalid_argument("NOVA FRGT received an invalid Vulkan memory-type mask");
  }

  uint32_t best_index = VK_MAX_MEMORY_TYPES;
  unsigned best_score = 0;
  for (uint32_t i = 0; i < properties.memoryTypeCount; ++i) {
    if ((memory_type_bits & (uint32_t{1} << i)) == 0) continue;
    const VkMemoryPropertyFlags flags = properties.memoryTypes[i].propertyFlags;
    if ((flags & required) != required) continue;

    const VkMemoryPropertyFlags matched = flags & preferred;
    unsigned score = 0;
    for (VkMemoryPropertyFlags bits = matched; bits != 0; bits &= bits - 1) {
      ++score;
    }
    if (best_index == VK_MAX_MEMORY_TYPES || score > best_score) {
      best_index = i;
      best_score = score;
    }
  }

  if (best_index == VK_MAX_MEMORY_TYPES) {
    throw std::runtime_error("NOVA FRGT found no compatible Vulkan memory type");
  }
  return best_index;
}

VulkanBufferResource create_buffer_resource(
    VkPhysicalDevice physical_device, VkDevice device, VkDeviceSize size,
    VkBufferUsageFlags usage, VkMemoryPropertyFlags required,
    VkMemoryPropertyFlags preferred) {
  require_handles(physical_device, device);
  if (size == 0 || usage == 0) {
    throw std::invalid_argument("NOVA FRGT buffer size and usage must be non-zero");
  }

  VkBufferCreateInfo info{VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO};
  info.size = size;
  info.usage = usage;
  info.sharingMode = VK_SHARING_MODE_EXCLUSIVE;

  VulkanBufferResource resource{};
  resource.device = device;
  VkResult result = vkCreateBuffer(device, &info, nullptr, &resource.buffer);
  if (result != VK_SUCCESS) {
    throw std::runtime_error("NOVA FRGT vkCreateBuffer failed: " +
                             std::to_string(static_cast<int>(result)));
  }

  try {
    VkMemoryRequirements requirements{};
    vkGetBufferMemoryRequirements(device, resource.buffer, &requirements);
    resource.memory = allocate_for(physical_device, device, requirements,
                                   required, preferred, resource.memory_type_index);
    resource.allocation_size = requirements.size;
    result = vkBindBufferMemory(device, resource.buffer, resource.memory, 0);
    if (result != VK_SUCCESS) {
      throw std::runtime_error("NOVA FRGT vkBindBufferMemory failed: " +
                               std::to_string(static_cast<int>(result)));
    }
  } catch (...) {
    destroy_buffer_resource(resource);
    throw;
  }
  return resource;
}

VulkanImageResource create_image_resource(
    VkPhysicalDevice physical_device, VkDevice device,
    const VkImageCreateInfo& image_info,
    VkMemoryPropertyFlags required,
    VkMemoryPropertyFlags preferred) {
  require_handles(physical_device, device);
  if (image_info.sType != VK_STRUCTURE_TYPE_IMAGE_CREATE_INFO ||
      image_info.extent.width == 0 || image_info.extent.height == 0 ||
      image_info.extent.depth == 0 || image_info.mipLevels == 0 ||
      image_info.arrayLayers == 0 || image_info.usage == 0) {
    throw std::invalid_argument("NOVA FRGT image create info is incomplete");
  }

  VulkanImageResource resource{};
  resource.device = device;
  VkResult result = vkCreateImage(device, &image_info, nullptr, &resource.image);
  if (result != VK_SUCCESS) {
    throw std::runtime_error("NOVA FRGT vkCreateImage failed: " +
                             std::to_string(static_cast<int>(result)));
  }

  try {
    VkMemoryRequirements requirements{};
    vkGetImageMemoryRequirements(device, resource.image, &requirements);
    resource.memory = allocate_for(physical_device, device, requirements,
                                   required, preferred, resource.memory_type_index);
    resource.allocation_size = requirements.size;
    result = vkBindImageMemory(device, resource.image, resource.memory, 0);
    if (result != VK_SUCCESS) {
      throw std::runtime_error("NOVA FRGT vkBindImageMemory failed: " +
                               std::to_string(static_cast<int>(result)));
    }
  } catch (...) {
    destroy_image_resource(resource);
    throw;
  }
  return resource;
}

void destroy_buffer_resource(VulkanBufferResource& resource) noexcept {
  if (resource.device != VK_NULL_HANDLE) {
    if (resource.buffer != VK_NULL_HANDLE)
      vkDestroyBuffer(resource.device, resource.buffer, nullptr);
    if (resource.memory != VK_NULL_HANDLE)
      vkFreeMemory(resource.device, resource.memory, nullptr);
  }
  resource = {};
}

void destroy_image_resource(VulkanImageResource& resource) noexcept {
  if (resource.device != VK_NULL_HANDLE) {
    if (resource.image != VK_NULL_HANDLE)
      vkDestroyImage(resource.device, resource.image, nullptr);
    if (resource.memory != VK_NULL_HANDLE)
      vkFreeMemory(resource.device, resource.memory, nullptr);
  }
  resource = {};
}

}  // namespace nova::frgt

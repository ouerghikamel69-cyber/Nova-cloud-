#pragma once

#include "vulkan_capabilities.hpp"

#include <cstdint>
#include <vulkan/vulkan.h>

namespace nova::frgt {

// Owns only the logical device and its first graphics+compute queue.
// The caller remains responsible for resources, command pools, acceleration
// structures, pipelines, synchronization, and presentation.
struct VulkanRayTracingDevice {
  VkDevice device = VK_NULL_HANDLE;
  VkQueue queue = VK_NULL_HANDLE;
  uint32_t queue_family_index = UINT32_MAX;
};

VulkanRayTracingDevice create_ray_tracing_device(
    VkPhysicalDevice physical_device);
void destroy_ray_tracing_device(VulkanRayTracingDevice& runtime) noexcept;

}  // namespace nova::frgt

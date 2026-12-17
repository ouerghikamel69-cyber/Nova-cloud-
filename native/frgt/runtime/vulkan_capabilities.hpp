#pragma once

#include <vulkan/vulkan.h>
#include <string>
#include <vector>

namespace nova::frgt {

struct VulkanRayTracingCapabilities {
  bool vulkan_1_2_or_newer = false;
  bool extension_ray_tracing_pipeline = false;
  bool extension_acceleration_structure = false;
  bool extension_deferred_host_operations = false;
  bool extension_buffer_device_address = false;
  bool feature_ray_tracing_pipeline = false;
  bool feature_acceleration_structure = false;
  bool feature_buffer_device_address = false;

  bool supported() const {
    return vulkan_1_2_or_newer && extension_ray_tracing_pipeline &&
           extension_acceleration_structure &&
           extension_deferred_host_operations &&
           extension_buffer_device_address &&
           feature_ray_tracing_pipeline &&
           feature_acceleration_structure &&
           feature_buffer_device_address;
  }

  std::vector<std::string> missing_requirements() const;
};

// Queries one already-created physical device. This does not create a device,
// build acceleration structures, or enable a ray-tracing pipeline.
VulkanRayTracingCapabilities query_ray_tracing_capabilities(
    VkPhysicalDevice physical_device);

}  // namespace nova::frgt

#pragma once

#include <vulkan/vulkan.h>
#include <string>
#include <vector>

namespace nova::frgt {

struct VulkanRayTracingCapabilities {
  // Ray tracing can be exposed on Vulkan 1.1 devices through the KHR
  // extensions, so the runtime does not require Vulkan 1.2 unconditionally.
  bool vulkan_1_1_or_newer = false;
  bool vulkan_1_2_or_newer = false;
  bool extension_ray_tracing_pipeline = false;
  bool extension_acceleration_structure = false;
  bool extension_deferred_host_operations = false;
  bool extension_buffer_device_address = false;
  bool extension_spirv_1_4 = false;
  bool extension_shader_float_controls = false;
  bool feature_ray_tracing_pipeline = false;
  bool feature_acceleration_structure = false;
  bool feature_buffer_device_address = false;

  bool supported() const {
    const bool core_or_extension_bda =
        vulkan_1_2_or_newer || extension_buffer_device_address;
    const bool spirv_and_float_controls =
        vulkan_1_2_or_newer ||
        (extension_spirv_1_4 && extension_shader_float_controls);
    return vulkan_1_1_or_newer && extension_ray_tracing_pipeline &&
           extension_acceleration_structure &&
           extension_deferred_host_operations && core_or_extension_bda &&
           spirv_and_float_controls && feature_ray_tracing_pipeline &&
           feature_acceleration_structure && feature_buffer_device_address;
  }

  std::vector<std::string> missing_requirements() const;
};

// Queries one already-created physical device. This is a capability probe;
// it does not create/enable a logical device or build a BLAS, TLAS, SBT,
// ray-tracing pipeline, or renderer.
VulkanRayTracingCapabilities query_ray_tracing_capabilities(
    VkPhysicalDevice physical_device);

}  // namespace nova::frgt

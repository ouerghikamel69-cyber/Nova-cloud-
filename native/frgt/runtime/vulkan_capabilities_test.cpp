#include "vulkan_capabilities.hpp"

#include <algorithm>
#include <cassert>
#include <string>
#include <vector>

using nova::frgt::VulkanRayTracingCapabilities;

static VulkanRayTracingCapabilities complete_core_12() {
  VulkanRayTracingCapabilities caps;
  caps.vulkan_1_1_or_newer = true;
  caps.vulkan_1_2_or_newer = true;
  caps.extension_ray_tracing_pipeline = true;
  caps.extension_acceleration_structure = true;
  caps.extension_deferred_host_operations = true;
  caps.feature_ray_tracing_pipeline = true;
  caps.feature_acceleration_structure = true;
  caps.feature_buffer_device_address = true;
  return caps;
}

int main() {
  // Vulkan 1.2 promotes buffer device address, SPIR-V 1.4 and float controls.
  auto core12 = complete_core_12();
  assert(core12.supported());
  assert(core12.missing_requirements().empty());

  // Vulkan 1.1 must advertise the KHR extension path for all promoted pieces.
  auto ext11 = complete_core_12();
  ext11.vulkan_1_2_or_newer = false;
  ext11.extension_buffer_device_address = true;
  ext11.extension_spirv_1_4 = true;
  ext11.extension_shader_float_controls = true;
  assert(ext11.supported());

  // Missing a required extension must disable RT rather than optimistic enable.
  ext11.extension_acceleration_structure = false;
  assert(!ext11.supported());
  const auto missing = ext11.missing_requirements();
  assert(std::find(missing.begin(), missing.end(),
                   "VK_KHR_acceleration_structure") != missing.end());

  // Missing a required feature must also disable RT.
  auto no_feature = complete_core_12();
  no_feature.feature_ray_tracing_pipeline = false;
  assert(!no_feature.supported());
  return 0;
}

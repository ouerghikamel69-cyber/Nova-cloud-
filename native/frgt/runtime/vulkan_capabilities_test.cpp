#include "vulkan_capabilities.hpp"

#include <algorithm>
#include <iostream>
#include <string>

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

static bool require(bool condition, const char* message) {
  if (!condition) std::cerr << "FAILED: " << message << '\\n';
  return condition;
}

int main() {
  bool ok = true;

  auto core12 = complete_core_12();
  ok &= require(core12.supported(), "Vulkan 1.2 promoted-feature path");
  ok &= require(core12.missing_requirements().empty(),
                "Vulkan 1.2 has no missing requirements");

  auto ext11 = complete_core_12();
  ext11.vulkan_1_2_or_newer = false;
  ext11.extension_buffer_device_address = true;
  ext11.extension_spirv_1_4 = true;
  ext11.extension_shader_float_controls = true;
  ok &= require(ext11.supported(), "Vulkan 1.1 KHR extension path");

  ext11.extension_acceleration_structure = false;
  ok &= require(!ext11.supported(),
                "missing acceleration structure extension disables RT");
  const auto missing = ext11.missing_requirements();
  ok &= require(std::find(missing.begin(), missing.end(),
                          "VK_KHR_acceleration_structure") != missing.end(),
                "missing extension is reported");

  auto no_feature = complete_core_12();
  no_feature.feature_ray_tracing_pipeline = false;
  ok &= require(!no_feature.supported(),
                "missing ray tracing pipeline feature disables RT");
  return ok ? 0 : 1;
}

#include "vulkan_capabilities.hpp"

#include <algorithm>
#include <cstring>
#include <stdexcept>

namespace nova::frgt {
namespace {

bool has_extension(const std::vector<VkExtensionProperties>& extensions,
                   const char* name) {
  return std::any_of(extensions.begin(), extensions.end(),
                     [name](const VkExtensionProperties& extension) {
                       return std::strcmp(extension.extensionName, name) == 0;
                     });
}

}  // namespace

std::vector<std::string>
VulkanRayTracingCapabilities::missing_requirements() const {
  std::vector<std::string> missing;
  if (!vulkan_1_1_or_newer) missing.emplace_back("Vulkan 1.1 or newer");
  if (!extension_ray_tracing_pipeline) missing.emplace_back("VK_KHR_ray_tracing_pipeline");
  if (!extension_acceleration_structure) missing.emplace_back("VK_KHR_acceleration_structure");
  if (!extension_deferred_host_operations) missing.emplace_back("VK_KHR_deferred_host_operations");
  if (!vulkan_1_2_or_newer && !extension_buffer_device_address)
    missing.emplace_back("VK_KHR_buffer_device_address or Vulkan 1.2 core");
  if (!vulkan_1_2_or_newer && !extension_spirv_1_4)
    missing.emplace_back("VK_KHR_spirv_1_4 or Vulkan 1.2 core");
  if (!vulkan_1_2_or_newer && !extension_shader_float_controls)
    missing.emplace_back("VK_KHR_shader_float_controls or Vulkan 1.2 core");
  if (!feature_ray_tracing_pipeline) missing.emplace_back("rayTracingPipeline feature");
  if (!feature_acceleration_structure) missing.emplace_back("accelerationStructure feature");
  if (!feature_buffer_device_address) missing.emplace_back("bufferDeviceAddress feature");
  return missing;
}

VulkanRayTracingCapabilities query_ray_tracing_capabilities(
    VkPhysicalDevice physical_device) {
  if (physical_device == VK_NULL_HANDLE) {
    throw std::invalid_argument("physical_device must not be VK_NULL_HANDLE");
  }

  uint32_t count = 0;
  VkResult result = vkEnumerateDeviceExtensionProperties(
      physical_device, nullptr, &count, nullptr);
  if (result != VK_SUCCESS) {
    throw std::runtime_error("vkEnumerateDeviceExtensionProperties(count) failed");
  }

  std::vector<VkExtensionProperties> extensions(count);
  result = vkEnumerateDeviceExtensionProperties(
      physical_device, nullptr, &count, extensions.data());
  if (result != VK_SUCCESS) {
    throw std::runtime_error("vkEnumerateDeviceExtensionProperties(list) failed");
  }

  VulkanRayTracingCapabilities caps;
  VkPhysicalDeviceProperties properties{};
  vkGetPhysicalDeviceProperties(physical_device, &properties);
  const uint32_t major = VK_VERSION_MAJOR(properties.apiVersion);
  const uint32_t minor = VK_VERSION_MINOR(properties.apiVersion);
  caps.vulkan_1_1_or_newer =
      major > 1 || (major == 1 && minor >= 1);
  caps.vulkan_1_2_or_newer =
      major > 1 || (major == 1 && minor >= 2);
  caps.extension_ray_tracing_pipeline =
      has_extension(extensions, VK_KHR_RAY_TRACING_PIPELINE_EXTENSION_NAME);
  caps.extension_acceleration_structure =
      has_extension(extensions, VK_KHR_ACCELERATION_STRUCTURE_EXTENSION_NAME);
  caps.extension_deferred_host_operations =
      has_extension(extensions, VK_KHR_DEFERRED_HOST_OPERATIONS_EXTENSION_NAME);
  caps.extension_buffer_device_address =
      has_extension(extensions, VK_KHR_BUFFER_DEVICE_ADDRESS_EXTENSION_NAME);
  caps.extension_spirv_1_4 =
      has_extension(extensions, VK_KHR_SPIRV_1_4_EXTENSION_NAME);
  caps.extension_shader_float_controls =
      has_extension(extensions, VK_KHR_SHADER_FLOAT_CONTROLS_EXTENSION_NAME);

  // A Vulkan 1.1 device can expose bufferDeviceAddress through KHR. A 1.2+
  // device exposes the promoted feature in VkPhysicalDeviceVulkan12Features.
  const bool has_bda_path =
      caps.vulkan_1_2_or_newer || caps.extension_buffer_device_address;
  if (!caps.vulkan_1_1_or_newer ||
      !caps.extension_ray_tracing_pipeline ||
      !caps.extension_acceleration_structure ||
      !caps.extension_deferred_host_operations || !has_bda_path) {
    return caps;
  }

  VkPhysicalDeviceRayTracingPipelineFeaturesKHR ray_features{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_RAY_TRACING_PIPELINE_FEATURES_KHR};
  VkPhysicalDeviceAccelerationStructureFeaturesKHR accel_features{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ACCELERATION_STRUCTURE_FEATURES_KHR};
  VkPhysicalDeviceBufferDeviceAddressFeaturesKHR bda_features{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_BUFFER_DEVICE_ADDRESS_FEATURES_KHR};
  VkPhysicalDeviceVulkan12Features features12{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_FEATURES};
  VkPhysicalDeviceFeatures2 features{VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2};

  if (caps.vulkan_1_2_or_newer) {
    features12.pNext = &accel_features;
    accel_features.pNext = &ray_features;
    features.pNext = &features12;
  } else {
    accel_features.pNext = &bda_features;
    bda_features.pNext = &ray_features;
    features.pNext = &accel_features;
  }
  vkGetPhysicalDeviceFeatures2(physical_device, &features);

  caps.feature_ray_tracing_pipeline = ray_features.rayTracingPipeline == VK_TRUE;
  caps.feature_acceleration_structure =
      accel_features.accelerationStructure == VK_TRUE;
  caps.feature_buffer_device_address = caps.vulkan_1_2_or_newer
      ? features12.bufferDeviceAddress == VK_TRUE
      : bda_features.bufferDeviceAddress == VK_TRUE;
  return caps;
}

}  // namespace nova::frgt

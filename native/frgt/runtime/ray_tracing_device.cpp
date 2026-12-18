#include "ray_tracing_device.hpp"

#include <stdexcept>
#include <string>
#include <vector>

namespace nova::frgt {
namespace {

uint32_t select_queue_family(VkPhysicalDevice physical_device) {
  uint32_t count = 0;
  vkGetPhysicalDeviceQueueFamilyProperties(physical_device, &count, nullptr);
  if (count == 0) {
    throw std::runtime_error("NOVA FRGT found no Vulkan queue families");
  }
  std::vector<VkQueueFamilyProperties> families(count);
  vkGetPhysicalDeviceQueueFamilyProperties(physical_device, &count,
                                             families.data());
  const VkQueueFlags required = VK_QUEUE_GRAPHICS_BIT | VK_QUEUE_COMPUTE_BIT;
  for (uint32_t i = 0; i < count; ++i) {
    if (families[i].queueCount > 0 &&
        (families[i].queueFlags & required) == required) return i;
  }
  throw std::runtime_error(
      "NOVA FRGT requires a graphics+compute queue family");
}

}  // namespace

VulkanRayTracingDevice create_ray_tracing_device(
    VkPhysicalDevice physical_device) {
  if (physical_device == VK_NULL_HANDLE) {
    throw std::invalid_argument("physical_device must not be VK_NULL_HANDLE");
  }
  const auto caps = query_ray_tracing_capabilities(physical_device);
  if (!caps.supported()) {
    std::string message = "NOVA FRGT ray tracing requirements are missing:";
    for (const auto& requirement : caps.missing_requirements())
      message += " " + requirement + ";";
    throw std::runtime_error(message);
  }

  const uint32_t queue_family = select_queue_family(physical_device);
  const float priority = 1.0f;
  VkDeviceQueueCreateInfo queue_info{
      VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO};
  queue_info.queueFamilyIndex = queue_family;
  queue_info.queueCount = 1;
  queue_info.pQueuePriorities = &priority;

  std::vector<const char*> extensions{
      VK_KHR_RAY_TRACING_PIPELINE_EXTENSION_NAME,
      VK_KHR_ACCELERATION_STRUCTURE_EXTENSION_NAME,
      VK_KHR_DEFERRED_HOST_OPERATIONS_EXTENSION_NAME};
  if (!caps.vulkan_1_2_or_newer) {
    extensions.push_back(VK_KHR_BUFFER_DEVICE_ADDRESS_EXTENSION_NAME);
    extensions.push_back(VK_KHR_SPIRV_1_4_EXTENSION_NAME);
    extensions.push_back(VK_KHR_SHADER_FLOAT_CONTROLS_EXTENSION_NAME);
  }

  VkPhysicalDeviceRayTracingPipelineFeaturesKHR ray_features{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_RAY_TRACING_PIPELINE_FEATURES_KHR};
  ray_features.rayTracingPipeline = VK_TRUE;
  VkPhysicalDeviceAccelerationStructureFeaturesKHR accel_features{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ACCELERATION_STRUCTURE_FEATURES_KHR};
  accel_features.accelerationStructure = VK_TRUE;
  VkPhysicalDeviceFeatures2 enabled_features{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_FEATURES_2};
  VkPhysicalDeviceVulkan12Features features12{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_VULKAN_1_2_FEATURES};
  VkPhysicalDeviceBufferDeviceAddressFeaturesKHR bda_features{
      VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_BUFFER_DEVICE_ADDRESS_FEATURES_KHR};

  if (caps.vulkan_1_2_or_newer) {
    features12.bufferDeviceAddress = VK_TRUE;
    features12.pNext = &accel_features;
    accel_features.pNext = &ray_features;
    enabled_features.pNext = &features12;
  } else {
    bda_features.bufferDeviceAddress = VK_TRUE;
    accel_features.pNext = &bda_features;
    bda_features.pNext = &ray_features;
    enabled_features.pNext = &accel_features;
  }

  VkDeviceCreateInfo device_info{VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO};
  device_info.pNext = &enabled_features;
  device_info.queueCreateInfoCount = 1;
  device_info.pQueueCreateInfos = &queue_info;
  device_info.enabledExtensionCount = static_cast<uint32_t>(extensions.size());
  device_info.ppEnabledExtensionNames = extensions.data();

  VulkanRayTracingDevice runtime;
  runtime.queue_family_index = queue_family;
  const VkResult result =
      vkCreateDevice(physical_device, &device_info, nullptr, &runtime.device);
  if (result != VK_SUCCESS) {
    throw std::runtime_error("NOVA FRGT vkCreateDevice failed: " +
                             std::to_string(static_cast<int>(result)));
  }
  vkGetDeviceQueue(runtime.device, queue_family, 0, &runtime.queue);
  if (runtime.queue == VK_NULL_HANDLE) {
    vkDestroyDevice(runtime.device, nullptr);
    runtime.device = VK_NULL_HANDLE;
    throw std::runtime_error("NOVA FRGT could not retrieve its device queue");
  }
  return runtime;
}

void destroy_ray_tracing_device(VulkanRayTracingDevice& runtime) noexcept {
  if (runtime.device != VK_NULL_HANDLE) {
    vkDeviceWaitIdle(runtime.device);
    vkDestroyDevice(runtime.device, nullptr);
  }
  runtime.device = VK_NULL_HANDLE;
  runtime.queue = VK_NULL_HANDLE;
  runtime.queue_family_index = UINT32_MAX;
}

}  // namespace nova::frgt

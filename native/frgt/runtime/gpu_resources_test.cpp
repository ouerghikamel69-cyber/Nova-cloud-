#include "gpu_resources.hpp"

#include <cassert>
#include <stdexcept>

int main() {
  VkPhysicalDeviceMemoryProperties properties{};
  properties.memoryTypeCount = 3;
  properties.memoryTypes[0].propertyFlags = VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT;
  properties.memoryTypes[1].propertyFlags =
      VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT | VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT;
  properties.memoryTypes[2].propertyFlags = VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT;

  // Preferred flags select the device-local + host-visible type when available.
  assert(nova::frgt::select_memory_type(
      0b111, properties, VK_MEMORY_PROPERTY_HOST_VISIBLE_BIT,
      VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT) == 1);

  // With no preference, the first compatible type is selected deterministically.
  assert(nova::frgt::select_memory_type(
      0b110, properties, VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT) == 1);

  bool rejected_empty_mask = false;
  try {
    (void)nova::frgt::select_memory_type(0, properties, 0);
  } catch (const std::invalid_argument&) {
    rejected_empty_mask = true;
  }
  assert(rejected_empty_mask);

  bool rejected_missing_flags = false;
  try {
    (void)nova::frgt::select_memory_type(
        0b001, properties, VK_MEMORY_PROPERTY_DEVICE_LOCAL_BIT);
  } catch (const std::runtime_error&) {
    rejected_missing_flags = true;
  }
  assert(rejected_missing_flags);

  bool rejected_bad_count = false;
  properties.memoryTypeCount = VK_MAX_MEMORY_TYPES + 1;
  try {
    (void)nova::frgt::select_memory_type(0xffffffffu, properties, 0);
  } catch (const std::invalid_argument&) {
    rejected_bad_count = true;
  }
  assert(rejected_bad_count);
  return 0;
}

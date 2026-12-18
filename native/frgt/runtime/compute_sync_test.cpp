#include "compute_sync.hpp"

#include <cassert>
#include <stdexcept>

int main() {
  bool rejected_null_command = false;
  try {
    nova::frgt::record_compute_write_to_read_barrier(
        VK_NULL_HANDLE, reinterpret_cast<VkBuffer>(1), 16,
        reinterpret_cast<VkImage>(1));
  } catch (const std::invalid_argument&) {
    rejected_null_command = true;
  }
  assert(rejected_null_command);

  bool rejected_null_buffer = false;
  try {
    nova::frgt::record_compute_write_to_read_barrier(
        reinterpret_cast<VkCommandBuffer>(1), VK_NULL_HANDLE, 16,
        reinterpret_cast<VkImage>(1));
  } catch (const std::invalid_argument&) {
    rejected_null_buffer = true;
  }
  assert(rejected_null_buffer);

  bool rejected_zero_size = false;
  try {
    nova::frgt::record_compute_write_to_read_barrier(
        reinterpret_cast<VkCommandBuffer>(1), reinterpret_cast<VkBuffer>(1), 0,
        reinterpret_cast<VkImage>(1));
  } catch (const std::invalid_argument&) {
    rejected_zero_size = true;
  }
  assert(rejected_zero_size);
  return 0;
}

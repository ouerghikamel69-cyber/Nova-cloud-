#include "compute_sync.hpp"

#include <cassert>
#include <cstdint>
#include <stdexcept>
#include <type_traits>

template <typename Handle>
Handle fake_handle() {
  if constexpr (std::is_pointer_v<Handle>) {
    return reinterpret_cast<Handle>(static_cast<std::uintptr_t>(1));
  } else {
    return static_cast<Handle>(1);
  }
}

int main() {
  bool rejected_null_command = false;
  try {
    nova::frgt::record_compute_write_to_read_barrier(
        VK_NULL_HANDLE, fake_handle<VkBuffer>(), 16, fake_handle<VkImage>());
  } catch (const std::invalid_argument&) {
    rejected_null_command = true;
  }
  assert(rejected_null_command);

  bool rejected_null_buffer = false;
  try {
    nova::frgt::record_compute_write_to_read_barrier(
        fake_handle<VkCommandBuffer>(), VK_NULL_HANDLE, 16,
        fake_handle<VkImage>());
  } catch (const std::invalid_argument&) {
    rejected_null_buffer = true;
  }
  assert(rejected_null_buffer);

  bool rejected_zero_size = false;
  try {
    nova::frgt::record_compute_write_to_read_barrier(
        fake_handle<VkCommandBuffer>(), fake_handle<VkBuffer>(), 0,
        fake_handle<VkImage>());
  } catch (const std::invalid_argument&) {
    rejected_zero_size = true;
  }
  assert(rejected_zero_size);
  return 0;
}

#include "compute_submit.hpp"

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

template <typename Fn>
void expect_invalid_argument(Fn&& fn) {
  bool rejected = false;
  try {
    fn();
  } catch (const std::invalid_argument&) {
    rejected = true;
  }
  assert(rejected);
}

int main() {
  using nova::frgt::VulkanComputeQueue;
  using nova::frgt::create_compute_queue_context;
  using nova::frgt::submit_compute_commands;

  const auto queue = fake_handle<VkQueue>();
  const auto device = fake_handle<VkDevice>();

  expect_invalid_argument([&] {
    (void)create_compute_queue_context(VK_NULL_HANDLE, queue, 0);
  });
  expect_invalid_argument([&] {
    (void)create_compute_queue_context(device, VK_NULL_HANDLE, 0);
  });

  const VulkanComputeQueue empty{};
  expect_invalid_argument([&] {
    submit_compute_commands(empty, nullptr, nullptr);
  });

  VulkanComputeQueue context{};
  context.device = device;
  context.queue = queue;
  context.command_pool = fake_handle<VkCommandPool>();
  expect_invalid_argument([&] {
    submit_compute_commands(context, nullptr, nullptr);
  });

  return 0;
}

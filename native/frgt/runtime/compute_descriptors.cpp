#include "compute_descriptors.hpp"

#include <limits>
#include <stdexcept>
#include <string>

namespace nova::frgt {
namespace {

void check(VkResult result, const char* operation) {
  if (result != VK_SUCCESS) {
    throw std::runtime_error(std::string("NOVA FRGT ") + operation +
                             " failed: " +
                             std::to_string(static_cast<int>(result)));
  }
}

void add_checked(uint32_t& target, uint32_t value) {
  if (value > (std::numeric_limits<uint32_t>::max)() - target) {
    throw std::overflow_error("NOVA FRGT descriptor pool budget overflow");
  }
  target += value;
}

}  // namespace

DescriptorPoolPlan make_descriptor_pool_plan(
    const std::vector<ComputePipelineKind>& pipelines) {
  if (pipelines.empty()) {
    throw std::invalid_argument("NOVA FRGT descriptor pool needs a pipeline");
  }
  if (pipelines.size() > (std::numeric_limits<uint32_t>::max)()) {
    throw std::overflow_error("NOVA FRGT descriptor set count overflow");
  }

  DescriptorPoolPlan plan{};
  plan.max_sets = static_cast<uint32_t>(pipelines.size());
  for (const auto kind : pipelines) {
    switch (kind) {
      case ComputePipelineKind::motion_estimation:
        add_checked(plan.storage_images, 2);
        add_checked(plan.storage_buffers, 1);
        break;
      case ComputePipelineKind::frame_generation:
        add_checked(plan.storage_images, 3);
        add_checked(plan.storage_buffers, 1);
        break;
      case ComputePipelineKind::ai_uhd_upscale:
        add_checked(plan.storage_images, 2);
        add_checked(plan.storage_buffers, 1);
        break;
      default:
        throw std::invalid_argument("NOVA FRGT pipeline kind is invalid");
    }
  }
  return plan;
}

VulkanComputeDescriptorPool create_compute_descriptor_pool(
    VkDevice device, const std::vector<ComputePipelineKind>& pipelines) {
  if (device == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT logical device is required");
  }
  const auto plan = make_descriptor_pool_plan(pipelines);
  VkDescriptorPoolSize sizes[2]{};
  uint32_t size_count = 0;
  if (plan.storage_images != 0) {
    sizes[size_count].type = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE;
    sizes[size_count].descriptorCount = plan.storage_images;
    ++size_count;
  }
  if (plan.storage_buffers != 0) {
    sizes[size_count].type = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER;
    sizes[size_count].descriptorCount = plan.storage_buffers;
    ++size_count;
  }

  VulkanComputeDescriptorPool result{};
  result.device = device;
  result.remaining_sets = plan.max_sets;
  VkDescriptorPoolCreateInfo info{
      VK_STRUCTURE_TYPE_DESCRIPTOR_POOL_CREATE_INFO};
  info.maxSets = plan.max_sets;
  info.poolSizeCount = size_count;
  info.pPoolSizes = sizes;
  check(vkCreateDescriptorPool(device, &info, nullptr, &result.pool),
        "vkCreateDescriptorPool");
  return result;
}

VkDescriptorSet allocate_compute_descriptor_set(
    VulkanComputeDescriptorPool& pool, VkDescriptorSetLayout layout) {
  if (pool.device == VK_NULL_HANDLE || pool.pool == VK_NULL_HANDLE ||
      layout == VK_NULL_HANDLE || pool.remaining_sets == 0) {
    throw std::invalid_argument("NOVA FRGT descriptor pool/layout is invalid");
  }
  VkDescriptorSetAllocateInfo info{
      VK_STRUCTURE_TYPE_DESCRIPTOR_SET_ALLOCATE_INFO};
  info.descriptorPool = pool.pool;
  info.descriptorSetCount = 1;
  info.pSetLayouts = &layout;
  VkDescriptorSet set = VK_NULL_HANDLE;
  check(vkAllocateDescriptorSets(pool.device, &info, &set),
        "vkAllocateDescriptorSets");
  --pool.remaining_sets;
  return set;
}

void write_storage_image_descriptor(
    VkDevice device, VkDescriptorSet set, uint32_t binding,
    VkImageView image_view) {
  if (device == VK_NULL_HANDLE || set == VK_NULL_HANDLE ||
      image_view == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT storage image descriptor is invalid");
  }
  VkDescriptorImageInfo image_info{};
  image_info.imageView = image_view;
  image_info.imageLayout = VK_IMAGE_LAYOUT_GENERAL;
  VkWriteDescriptorSet write{VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET};
  write.dstSet = set;
  write.dstBinding = binding;
  write.descriptorCount = 1;
  write.descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_IMAGE;
  write.pImageInfo = &image_info;
  vkUpdateDescriptorSets(device, 1, &write, 0, nullptr);
}

void write_storage_buffer_descriptor(
    VkDevice device, VkDescriptorSet set, uint32_t binding,
    VkBuffer buffer, VkDeviceSize offset, VkDeviceSize range) {
  if (device == VK_NULL_HANDLE || set == VK_NULL_HANDLE ||
      buffer == VK_NULL_HANDLE || range == 0) {
    throw std::invalid_argument("NOVA FRGT storage buffer descriptor is invalid");
  }
  VkDescriptorBufferInfo buffer_info{};
  buffer_info.buffer = buffer;
  buffer_info.offset = offset;
  buffer_info.range = range;
  VkWriteDescriptorSet write{VK_STRUCTURE_TYPE_WRITE_DESCRIPTOR_SET};
  write.dstSet = set;
  write.dstBinding = binding;
  write.descriptorCount = 1;
  write.descriptorType = VK_DESCRIPTOR_TYPE_STORAGE_BUFFER;
  write.pBufferInfo = &buffer_info;
  vkUpdateDescriptorSets(device, 1, &write, 0, nullptr);
}

void destroy_compute_descriptor_pool(
    VulkanComputeDescriptorPool& pool) noexcept {
  if (pool.device != VK_NULL_HANDLE && pool.pool != VK_NULL_HANDLE) {
    vkDestroyDescriptorPool(pool.device, pool.pool, nullptr);
  }
  pool.pool = VK_NULL_HANDLE;
  pool.device = VK_NULL_HANDLE;
  pool.remaining_sets = 0;
}

}  // namespace nova::frgt

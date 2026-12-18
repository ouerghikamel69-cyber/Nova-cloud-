#pragma once

#include "compute_pipeline.hpp"

#include <vulkan/vulkan.h>
#include <cstdint>
#include <vector>

namespace nova::frgt {

struct DescriptorPoolPlan {
  uint32_t max_sets = 0;
  uint32_t storage_images = 0;
  uint32_t storage_buffers = 0;
};

// Produces the exact pool budget for a collection of FRGT compute pipelines.
// This is a pure function and can be validated without a Vulkan device.
DescriptorPoolPlan make_descriptor_pool_plan(
    const std::vector<ComputePipelineKind>& pipelines);

struct VulkanComputeDescriptorPool {
  VkDevice device = VK_NULL_HANDLE;
  VkDescriptorPool pool = VK_NULL_HANDLE;
  uint32_t remaining_sets = 0;
};

// Creates a pool sized for the requested pipeline layouts. Descriptor sets
// are allocated separately because each pipeline has a different layout.
VulkanComputeDescriptorPool create_compute_descriptor_pool(
    VkDevice device, const std::vector<ComputePipelineKind>& pipelines);

VkDescriptorSet allocate_compute_descriptor_set(
    VulkanComputeDescriptorPool& pool, VkDescriptorSetLayout layout);

// Storage images used by the current FRGT shaders must be in GENERAL layout.
void write_storage_image_descriptor(
    VkDevice device, VkDescriptorSet set, uint32_t binding,
    VkImageView image_view);

// Writes one storage-buffer descriptor. VK_WHOLE_SIZE is accepted.
void write_storage_buffer_descriptor(
    VkDevice device, VkDescriptorSet set, uint32_t binding,
    VkBuffer buffer, VkDeviceSize offset, VkDeviceSize range);

void destroy_compute_descriptor_pool(
    VulkanComputeDescriptorPool& pool) noexcept;

}  // namespace nova::frgt

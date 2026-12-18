#pragma once

#include <vulkan/vulkan.h>
#include <cstdint>
#include <vector>

namespace nova::frgt {

enum class ComputePipelineKind {
  motion_estimation,
  frame_generation,
  ai_uhd_upscale,
};

// Owns the descriptor-set layout, pipeline layout, and compute pipeline.
// Descriptor pools/sets and image/buffer allocations remain owned by the caller.
struct VulkanComputePipeline {
  VkDevice device = VK_NULL_HANDLE;
  VkDescriptorSetLayout descriptor_set_layout = VK_NULL_HANDLE;
  VkPipelineLayout pipeline_layout = VK_NULL_HANDLE;
  VkPipeline pipeline = VK_NULL_HANDLE;
};

// Creates the exact descriptor binding contract used by the selected NOVA
// FRGT shader and builds its Vulkan compute pipeline from validated SPIR-V.
// SPIR-V must be supplied as 32-bit words (not a byte buffer).
VulkanComputePipeline create_compute_pipeline(
    VkDevice device, ComputePipelineKind kind,
    const std::vector<uint32_t>& spirv_words);

void destroy_compute_pipeline(VulkanComputePipeline& runtime) noexcept;

}  // namespace nova::frgt

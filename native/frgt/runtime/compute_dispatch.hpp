#pragma once

#include <vulkan/vulkan.h>
#include <cstdint>

namespace nova::frgt {

struct ComputeDispatch {
  VkCommandBuffer command_buffer = VK_NULL_HANDLE;
  VkPipeline pipeline = VK_NULL_HANDLE;
  VkPipelineLayout pipeline_layout = VK_NULL_HANDLE;
  VkDescriptorSet descriptor_set = VK_NULL_HANDLE;
  uint32_t width = 0;
  uint32_t height = 0;
};

// Records a GPU midpoint-frame interpolation dispatch. The caller owns and
// must populate the four shader bindings, including a valid motion field.
void record_frame_generation(const ComputeDispatch& dispatch);

// Records a 2x UHD reconstruction dispatch. The caller must bind a validated
// trained model; the shader's safe fallback is not a trained AI model.
void record_uhd_upscale(const ComputeDispatch& dispatch);

}  // namespace nova::frgt

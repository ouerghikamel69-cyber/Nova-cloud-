#pragma once

#include <vulkan/vulkan.h>
#include <cstdint>

namespace nova::frgt {

struct ComputeDispatch {
  VkPhysicalDevice physical_device = VK_NULL_HANDLE;
  VkCommandBuffer command_buffer = VK_NULL_HANDLE;
  VkPipeline pipeline = VK_NULL_HANDLE;
  VkPipelineLayout pipeline_layout = VK_NULL_HANDLE;
  VkDescriptorSet descriptor_set = VK_NULL_HANDLE;
  // Source image extent. UHD dispatch expands this to a 2x output extent.
  uint32_t width = 0;
  uint32_t height = 0;
};

// The physical device is required so dispatch dimensions can be checked
// against maxComputeWorkGroupCount before commands are recorded.
// Records an 8x8 GPU midpoint-frame interpolation dispatch. The caller owns
// and must populate the shader bindings, including a motion/confidence field.
// A short motion buffer is handled by the shader's temporal fallback.
void record_frame_generation(const ComputeDispatch& dispatch);

// Records a 2x UHD reconstruction dispatch over the full doubled output size.
// The caller must bind validated trained weights; the shader's safe fallback
// is not a trained AI model.
void record_uhd_upscale(const ComputeDispatch& dispatch);

}  // namespace nova::frgt

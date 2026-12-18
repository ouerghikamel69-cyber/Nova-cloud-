#pragma once
#include <vulkan/vulkan.h>
#include <cstdint>
namespace nova::frgt {
enum class FrameContractError { kSuccess=0, kNullResource, kInvalidExtent, kInvalidFormat, kInvalidLayout, kMissingUsage, kInvalidAspect, kUnsupportedSampleCount, kExtentMismatch, kInvalidDelta, kMissingRequiredResource, kAliasedImages };
struct VulkanImageContract {
 VkImage image=VK_NULL_HANDLE; VkImageView view=VK_NULL_HANDLE; VkFormat format=VK_FORMAT_UNDEFINED;
 VkExtent2D extent{0,0}; VkImageLayout layout=VK_IMAGE_LAYOUT_UNDEFINED; VkImageUsageFlags usage=0;
 VkImageAspectFlags aspect=0; VkSampleCountFlagBits samples=VK_SAMPLE_COUNT_1_BIT;
 uint32_t queue_family_index=VK_QUEUE_FAMILY_IGNORED;
};
enum FrameFeature : uint32_t { kFrameGeneration=1u<<0, kAiSuperResolution=1u<<1, kAiAntiAliasing=1u<<2, kRayReconstruction=1u<<3 };
struct VulkanFrameContract {
 VulkanImageContract current_color, previous_color, depth, motion_vectors, output_color;
 VkExtent2D render_extent{0,0}, output_extent{0,0}; uint32_t enabled_features=0; float delta_seconds=0.0f;
};
FrameContractError validate_image_contract(const VulkanImageContract&, VkImageUsageFlags, VkImageAspectFlags, VkExtent2D);
FrameContractError validate_frame_contract(const VulkanFrameContract&);
const char* frame_contract_error_string(FrameContractError);
} // namespace nova::frgt

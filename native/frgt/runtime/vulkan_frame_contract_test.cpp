#include "vulkan_frame_contract.hpp"
#include <cassert>
#include <cstdint>
#include <limits>
#include <type_traits>
using namespace nova::frgt;
template<class H> H fake(uintptr_t n){if constexpr(std::is_pointer_v<H>)return reinterpret_cast<H>(n);else return static_cast<H>(n);}
VulkanImageContract img(uintptr_t id,VkExtent2D e,VkImageUsageFlags u,VkImageAspectFlags a,VkImageLayout l=VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL){
 VulkanImageContract x{};x.image=fake<VkImage>(id);x.view=fake<VkImageView>(id+100);x.format=VK_FORMAT_R8G8B8A8_UNORM;x.extent=e;x.layout=l;x.usage=u;x.aspect=a;x.samples=VK_SAMPLE_COUNT_1_BIT;x.queue_family_index=0;return x;
}
int main(){
 VulkanFrameContract f{};f.render_extent={1280,720};f.output_extent={1920,1080};f.delta_seconds=1.0f/60.0f;
 f.current_color=img(1,f.render_extent,VK_IMAGE_USAGE_SAMPLED_BIT,VK_IMAGE_ASPECT_COLOR_BIT);
 f.output_color=img(2,f.output_extent,VK_IMAGE_USAGE_STORAGE_BIT,VK_IMAGE_ASPECT_COLOR_BIT,VK_IMAGE_LAYOUT_GENERAL);
 assert(validate_frame_contract(f)==FrameContractError::kSuccess);
 f.output_color.layout=VK_IMAGE_LAYOUT_SHADER_READ_ONLY_OPTIMAL;assert(validate_frame_contract(f)==FrameContractError::kInvalidLayout);f.output_color.layout=VK_IMAGE_LAYOUT_GENERAL;
 f.enabled_features=kFrameGeneration;assert(validate_frame_contract(f)==FrameContractError::kMissingRequiredResource);
 f.previous_color=img(3,f.render_extent,VK_IMAGE_USAGE_SAMPLED_BIT,VK_IMAGE_ASPECT_COLOR_BIT);f.motion_vectors=img(4,f.render_extent,VK_IMAGE_USAGE_SAMPLED_BIT,VK_IMAGE_ASPECT_COLOR_BIT);
 assert(validate_frame_contract(f)==FrameContractError::kSuccess);
 f.depth=img(5,f.render_extent,VK_IMAGE_USAGE_SAMPLED_BIT,VK_IMAGE_ASPECT_DEPTH_BIT);f.enabled_features=kAiAntiAliasing;assert(validate_frame_contract(f)==FrameContractError::kSuccess);
 f.depth.extent.width=640;assert(validate_frame_contract(f)==FrameContractError::kExtentMismatch);f.depth.extent=f.render_extent;
 f.enabled_features=0;f.output_color.image=f.current_color.image;assert(validate_frame_contract(f)==FrameContractError::kAliasedImages);
 f.output_color=img(2,f.output_extent,VK_IMAGE_USAGE_STORAGE_BIT,VK_IMAGE_ASPECT_COLOR_BIT,VK_IMAGE_LAYOUT_GENERAL);
 f.delta_seconds=std::numeric_limits<float>::infinity();assert(validate_frame_contract(f)==FrameContractError::kInvalidDelta);f.delta_seconds=0.0f;assert(validate_frame_contract(f)==FrameContractError::kInvalidDelta);
 f.delta_seconds=1.0f/60.0f;f.current_color.usage=0;assert(validate_frame_contract(f)==FrameContractError::kMissingUsage);
 return 0;
}

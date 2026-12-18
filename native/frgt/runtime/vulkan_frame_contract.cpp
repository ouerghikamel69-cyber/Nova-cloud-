#include "vulkan_frame_contract.hpp"
#include <cmath>
namespace nova::frgt { namespace {
bool valid_extent(VkExtent2D e){return e.width>0&&e.height>0;}
bool same_extent(VkExtent2D a,VkExtent2D b){return a.width==b.width&&a.height==b.height;}
bool has(uint32_t f,FrameFeature x){return (f&static_cast<uint32_t>(x))!=0;}
FrameContractError input(const VulkanImageContract& i,VkImageAspectFlags a,VkExtent2D e){return validate_image_contract(i,VK_IMAGE_USAGE_SAMPLED_BIT,a,e);}
}
FrameContractError validate_image_contract(const VulkanImageContract& i,VkImageUsageFlags usage,VkImageAspectFlags aspect,VkExtent2D expected){
 if(i.image==VK_NULL_HANDLE||i.view==VK_NULL_HANDLE)return FrameContractError::kNullResource;
 if(!valid_extent(i.extent)||!valid_extent(expected))return FrameContractError::kInvalidExtent;
 if(i.format==VK_FORMAT_UNDEFINED)return FrameContractError::kInvalidFormat;
 if(i.layout==VK_IMAGE_LAYOUT_UNDEFINED||i.layout==VK_IMAGE_LAYOUT_PREINITIALIZED)return FrameContractError::kInvalidLayout;
 if((i.usage&usage)!=usage)return FrameContractError::kMissingUsage;
 if(aspect==0||i.aspect!=aspect)return FrameContractError::kInvalidAspect;
 if(i.samples!=VK_SAMPLE_COUNT_1_BIT)return FrameContractError::kUnsupportedSampleCount;
 if(!same_extent(i.extent,expected))return FrameContractError::kExtentMismatch;
 if(i.queue_family_index==VK_QUEUE_FAMILY_IGNORED)return FrameContractError::kInvalidLayout;
 if((usage&VK_IMAGE_USAGE_STORAGE_BIT)!=0&&i.layout!=VK_IMAGE_LAYOUT_GENERAL)return FrameContractError::kInvalidLayout;
 return FrameContractError::kSuccess;
}
FrameContractError validate_frame_contract(const VulkanFrameContract& f){
 if(!valid_extent(f.render_extent)||!valid_extent(f.output_extent))return FrameContractError::kInvalidExtent;
 if(!std::isfinite(f.delta_seconds)||f.delta_seconds<=0.0f||f.delta_seconds>0.25f)return FrameContractError::kInvalidDelta;
 auto r=input(f.current_color,VK_IMAGE_ASPECT_COLOR_BIT,f.render_extent); if(r!=FrameContractError::kSuccess)return r;
 r=validate_image_contract(f.output_color,VK_IMAGE_USAGE_STORAGE_BIT,VK_IMAGE_ASPECT_COLOR_BIT,f.output_extent); if(r!=FrameContractError::kSuccess)return r;
 if(f.current_color.image==f.output_color.image)return FrameContractError::kAliasedImages;
 if(has(f.enabled_features,kFrameGeneration)){
  if(f.previous_color.image==VK_NULL_HANDLE||f.motion_vectors.image==VK_NULL_HANDLE)return FrameContractError::kMissingRequiredResource;
  r=input(f.previous_color,VK_IMAGE_ASPECT_COLOR_BIT,f.render_extent);if(r!=FrameContractError::kSuccess)return r;
  r=input(f.motion_vectors,VK_IMAGE_ASPECT_COLOR_BIT,f.render_extent);if(r!=FrameContractError::kSuccess)return r;
  if(f.previous_color.image==f.current_color.image||f.previous_color.image==f.output_color.image||f.motion_vectors.image==f.current_color.image||f.motion_vectors.image==f.output_color.image)return FrameContractError::kAliasedImages;
 }
 if(has(f.enabled_features,kAiAntiAliasing)||has(f.enabled_features,kRayReconstruction)){
  if(f.depth.image==VK_NULL_HANDLE)return FrameContractError::kMissingRequiredResource;
  r=input(f.depth,VK_IMAGE_ASPECT_DEPTH_BIT,f.render_extent);if(r!=FrameContractError::kSuccess)return r;
 }
 if(has(f.enabled_features,kRayReconstruction)) {
  if(f.motion_vectors.image==VK_NULL_HANDLE)return FrameContractError::kMissingRequiredResource;
  r=input(f.motion_vectors,VK_IMAGE_ASPECT_COLOR_BIT,f.render_extent);
  if(r!=FrameContractError::kSuccess)return r;
 }
 return FrameContractError::kSuccess;
}
const char* frame_contract_error_string(FrameContractError e){switch(e){
 case FrameContractError::kSuccess:return "success";case FrameContractError::kNullResource:return "null Vulkan image or view";
 case FrameContractError::kInvalidExtent:return "zero image extent";case FrameContractError::kInvalidFormat:return "undefined image format";
 case FrameContractError::kInvalidLayout:return "invalid image layout or queue family";case FrameContractError::kMissingUsage:return "required image usage flag is missing";
 case FrameContractError::kInvalidAspect:return "image aspect does not match its role";case FrameContractError::kUnsupportedSampleCount:return "compute path requires single-sample images";
 case FrameContractError::kExtentMismatch:return "image extent does not match frame extent";case FrameContractError::kInvalidDelta:return "delta time must be finite and in (0, 0.25]";
 case FrameContractError::kMissingRequiredResource:return "enabled feature is missing a required input";case FrameContractError::kAliasedImages:return "input and output images must not alias";
 }return "unknown frame contract error";}
} // namespace nova::frgt

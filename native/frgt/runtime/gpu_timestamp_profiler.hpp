#pragma once
#include <vulkan/vulkan.h>
#include <array>
#include <cstdint>
namespace nova::frgt {
enum class GpuTimedStage:uint32_t { preprocessing=0,motion_estimation=1,frame_generation=2,ai_upscale=3,ray_reconstruction=4,count=5 };
enum class TimestampStatus:uint32_t { ok=0,not_ready=1,unsupported=2,invalid_argument=3,vulkan_error=4 };
struct GpuTimestampProfiler {
 VkDevice device=VK_NULL_HANDLE;
 VkQueryPool pool=VK_NULL_HANDLE;
 float timestamp_period_ns=0.0f;
 uint32_t valid_bits=0;
};
struct GpuStageDuration { float milliseconds=0.0f;bool valid=false; };
GpuTimestampProfiler create_gpu_timestamp_profiler(VkPhysicalDevice,VkDevice,uint32_t queue_family_index);
void destroy_gpu_timestamp_profiler(GpuTimestampProfiler&) noexcept;
TimestampStatus reset_gpu_timestamps(const GpuTimestampProfiler&,VkCommandBuffer) noexcept;
TimestampStatus begin_gpu_timestamp(const GpuTimestampProfiler&,VkCommandBuffer,GpuTimedStage) noexcept;
TimestampStatus end_gpu_timestamp(const GpuTimestampProfiler&,VkCommandBuffer,GpuTimedStage) noexcept;
// Call only after the submission fence has signaled; this function never stalls the GPU.
TimestampStatus read_gpu_timestamp(const GpuTimestampProfiler&,GpuTimedStage,GpuStageDuration*) noexcept;
}
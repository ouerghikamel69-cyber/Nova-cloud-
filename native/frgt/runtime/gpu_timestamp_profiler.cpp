#include "gpu_timestamp_profiler.hpp"
#include <stdexcept>
#include <vector>
namespace nova::frgt {
namespace {
constexpr uint32_t kStages=static_cast<uint32_t>(GpuTimedStage::count);
bool valid(GpuTimedStage s){return static_cast<uint32_t>(s)<kStages;}
uint32_t first(GpuTimedStage s){return static_cast<uint32_t>(s)*2u;}
}
GpuTimestampProfiler create_gpu_timestamp_profiler(VkPhysicalDevice physical,VkDevice device,uint32_t family){
 if(physical==VK_NULL_HANDLE||device==VK_NULL_HANDLE)throw std::invalid_argument("NOVA FRGT timestamp profiler requires valid Vulkan devices");
 uint32_t count=0;vkGetPhysicalDeviceQueueFamilyProperties(physical,&count,nullptr);
 if(family>=count)throw std::invalid_argument("NOVA FRGT timestamp queue family is out of range");
 std::vector<VkQueueFamilyProperties> queues(count);vkGetPhysicalDeviceQueueFamilyProperties(physical,&count,queues.data());
 VkPhysicalDeviceProperties props{};vkGetPhysicalDeviceProperties(physical,&props);
 const uint32_t bits=queues[family].timestampValidBits;
 if(bits==0||props.limits.timestampPeriod<=0.0f)throw std::runtime_error("Selected Vulkan queue does not support timestamp queries");
 VkQueryPoolCreateInfo info{VK_STRUCTURE_TYPE_QUERY_POOL_CREATE_INFO};info.queryType=VK_QUERY_TYPE_TIMESTAMP;info.queryCount=kStages*2u;
 VkQueryPool pool=VK_NULL_HANDLE;if(vkCreateQueryPool(device,&info,nullptr,&pool)!=VK_SUCCESS)throw std::runtime_error("Failed to create NOVA FRGT timestamp query pool");
 return {device,pool,props.limits.timestampPeriod,bits};
}
void destroy_gpu_timestamp_profiler(GpuTimestampProfiler& p) noexcept {if(p.device!=VK_NULL_HANDLE&&p.pool!=VK_NULL_HANDLE)vkDestroyQueryPool(p.device,p.pool,nullptr);p={};}
TimestampStatus reset_gpu_timestamps(const GpuTimestampProfiler& p,VkCommandBuffer cmd) noexcept {
 if(p.pool==VK_NULL_HANDLE||cmd==VK_NULL_HANDLE)return TimestampStatus::invalid_argument;
 vkCmdResetQueryPool(cmd,p.pool,0,kStages*2u);return TimestampStatus::ok;
}
TimestampStatus begin_gpu_timestamp(const GpuTimestampProfiler& p,VkCommandBuffer cmd,GpuTimedStage s) noexcept {
 if(p.pool==VK_NULL_HANDLE||cmd==VK_NULL_HANDLE||!valid(s))return TimestampStatus::invalid_argument;
 if(p.valid_bits==0)return TimestampStatus::unsupported;
 vkCmdWriteTimestamp(cmd,VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT,p.pool,first(s));return TimestampStatus::ok;
}
TimestampStatus end_gpu_timestamp(const GpuTimestampProfiler& p,VkCommandBuffer cmd,GpuTimedStage s) noexcept {
 if(p.pool==VK_NULL_HANDLE||cmd==VK_NULL_HANDLE||!valid(s))return TimestampStatus::invalid_argument;
 if(p.valid_bits==0)return TimestampStatus::unsupported;
 vkCmdWriteTimestamp(cmd,VK_PIPELINE_STAGE_COMPUTE_SHADER_BIT,p.pool,first(s)+1u);return TimestampStatus::ok;
}
TimestampStatus read_gpu_timestamp(const GpuTimestampProfiler& p,GpuTimedStage s,GpuStageDuration* out) noexcept {
 if(out==nullptr||p.device==VK_NULL_HANDLE||p.pool==VK_NULL_HANDLE||!valid(s)||p.valid_bits==0||p.timestamp_period_ns<=0.0f)return TimestampStatus::invalid_argument;
 uint64_t values[2]={0,0};const VkResult result=vkGetQueryPoolResults(p.device,p.pool,first(s),2,sizeof(values),values,sizeof(uint64_t),VK_QUERY_RESULT_64_BIT);
 if(result==VK_NOT_READY)return TimestampStatus::not_ready;
 if(result!=VK_SUCCESS)return TimestampStatus::vulkan_error;
 const uint64_t mask=p.valid_bits>=64?~uint64_t{0}:((uint64_t{1}<<p.valid_bits)-1u);
 const uint64_t ticks=(values[1]-values[0])&mask;
 out->milliseconds=static_cast<float>((static_cast<double>(ticks)*p.timestamp_period_ns)/1000000.0);
 out->valid=true;return TimestampStatus::ok;
}
}
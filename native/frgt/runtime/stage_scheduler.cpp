#include "stage_scheduler.hpp"
#include <algorithm>
#include <cmath>
namespace nova::frgt {
StagePlan plan_stage(const StageCapabilities& c,const HybridDecision& d) noexcept {
 StagePlan p{};const bool cpu=c.cpu_implementation,gpu=c.gpu_implementation;
 if(!cpu&&!gpu)return p;
 const bool shares_valid=std::isfinite(d.cpu_work_share)&&std::isfinite(d.gpu_work_share)&&d.cpu_work_share>=0.0f&&d.gpu_work_share>=0.0f;
 if(cpu&&gpu&&c.partitionable&&shares_valid){
  const float cs=std::min(1.0f,d.cpu_work_share),gs=std::min(1.0f,d.gpu_work_share),sum=cs+gs;
  if(sum>0.0001f){p.placement=StagePlacement::split;p.cpu_share=cs/sum;p.gpu_share=gs/sum;return p;}
 }
 // GPU-only shaders are never silently reassigned to the CPU.
 if(cpu&&!gpu){p.placement=StagePlacement::cpu;p.cpu_share=1.0f;}
 else if(gpu&&!cpu){p.placement=StagePlacement::gpu;p.gpu_share=1.0f;}
 else if(d.mode==HybridMode::cpu_only||(shares_valid&&d.cpu_work_share>=d.gpu_work_share)){p.placement=StagePlacement::cpu;p.cpu_share=1.0f;}
 else {p.placement=StagePlacement::gpu;p.gpu_share=1.0f;}
 return p;
}
}
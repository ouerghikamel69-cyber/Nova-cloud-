#include "stage_scheduler.hpp"
#include <algorithm>
namespace nova::frgt {
StagePlan plan_stage(const StageCapabilities& c,const HybridDecision& d) noexcept {
 StagePlan p{}; const bool cpu=c.cpu_implementation, gpu=c.gpu_implementation;
 if(!cpu&&!gpu) return p;
 if(cpu&&gpu&&c.partitionable) {
  const float cs=std::max(0.0f,std::min(1.0f,d.cpu_work_share));
  const float gs=std::max(0.0f,std::min(1.0f,d.gpu_work_share));
  const float sum=cs+gs;
  if(sum>0.0001f){p.placement=StagePlacement::split;p.cpu_share=cs/sum;p.gpu_share=gs/sum;return p;}
 }
 // GPU-only shaders are never silently reassigned to the CPU.
 if(cpu&&!gpu){p.placement=StagePlacement::cpu;p.cpu_share=1.0f;}
 else if(gpu&&!cpu){p.placement=StagePlacement::gpu;p.gpu_share=1.0f;}
 else if(d.mode==HybridMode::cpu_only||d.cpu_work_share>=d.gpu_work_share){p.placement=StagePlacement::cpu;p.cpu_share=1.0f;}
 else {p.placement=StagePlacement::gpu;p.gpu_share=1.0f;}
 return p;
}
}
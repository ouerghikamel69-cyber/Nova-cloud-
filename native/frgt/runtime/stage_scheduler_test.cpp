#include "stage_scheduler.hpp"
#include <cassert>
using namespace nova::frgt;
int main(){
 HybridDecision d{};d.cpu_work_share=.7f;d.gpu_work_share=.3f;d.mode=HybridMode::balanced;
 auto p=plan_stage({true,true,true,false},d);assert(p.placement==StagePlacement::split&&p.cpu_share>p.gpu_share);
 p=plan_stage({false,true,false,false},d);assert(p.placement==StagePlacement::gpu&&p.gpu_share==1.0f);
 p=plan_stage({true,false,false,false},d);assert(p.placement==StagePlacement::cpu&&p.cpu_share==1.0f);
 p=plan_stage({false,false,false,true},d);assert(p.placement==StagePlacement::skip);
 p=plan_stage({true,true,false,false},d);assert(p.placement==StagePlacement::cpu);
 return 0;
}
#include "frame_telemetry.hpp"
#include <cmath>\n#include <limits>
namespace nova::frgt {
namespace { bool valid_stage(TimedStage s){return static_cast<size_t>(s)<static_cast<size_t>(TimedStage::count);} }
bool FrameTelemetry::end_cpu_stage(TimedStage s,Token start) noexcept {
 if(!valid_stage(s))return false;const float ms=std::chrono::duration<float,std::milli>(Clock::now()-start).count();
 if(!std::isfinite(ms)||ms<0.0f)return false;auto& t=timings_[static_cast<size_t>(s)];t.cpu_ms=ms;t.cpu_valid=true;return true;
}
bool FrameTelemetry::record_gpu_timestamp_ms(TimedStage s,float ms) noexcept {
 if(!valid_stage(s)||!std::isfinite(ms)||ms<0.0f)return false;auto& t=timings_[static_cast<size_t>(s)];t.gpu_ms=ms;t.gpu_valid=true;return true;
}
const StageTiming& FrameTelemetry::get(TimedStage s) const noexcept {static const StageTiming empty{};return valid_stage(s)?timings_[static_cast<size_t>(s)]:empty;}
bool FrameTelemetry::apply_to(HybridTelemetry* out) const noexcept {
 if(out==nullptr)return false;
 double cpu=0.0,gpu=0.0;
 for(const auto& t:timings_){
  if(t.cpu_valid){if(!std::isfinite(t.cpu_ms)||t.cpu_ms<0.0f)return false;cpu+=t.cpu_ms;}
  if(t.gpu_valid){if(!std::isfinite(t.gpu_ms)||t.gpu_ms<0.0f)return false;gpu+=t.gpu_ms;}
 }
 if(!std::isfinite(cpu)||!std::isfinite(gpu)||cpu>std::numeric_limits<float>::max()||gpu>std::numeric_limits<float>::max())return false;
 out->cpu_frame_ms=static_cast<float>(cpu);out->gpu_frame_ms=static_cast<float>(gpu);return true;
}
void FrameTelemetry::reset() noexcept{timings_={};}
}
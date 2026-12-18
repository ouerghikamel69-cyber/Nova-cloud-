#include "frame_telemetry.hpp"
#include <cmath>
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
void FrameTelemetry::reset() noexcept{timings_={};}
}
#include "frame_telemetry.hpp"
#include <cassert>
#include <limits>
using namespace nova::frgt;
int main(){FrameTelemetry t;auto token=t.begin_cpu_stage();assert(t.end_cpu_stage(TimedStage::preprocessing,token));assert(t.get(TimedStage::preprocessing).cpu_valid);assert(t.get(TimedStage::preprocessing).cpu_ms>=0.0f);assert(t.record_gpu_timestamp_ms(TimedStage::ai_upscale,3.25f));assert(t.get(TimedStage::ai_upscale).gpu_valid);assert(!t.record_gpu_timestamp_ms(TimedStage::ai_upscale,std::numeric_limits<float>::infinity()));t.reset();assert(!t.get(TimedStage::ai_upscale).gpu_valid);return 0;}
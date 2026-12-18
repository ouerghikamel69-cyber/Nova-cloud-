#pragma once
#include <array>
#include <chrono>
#include <cstddef>
#include <cstdint>
#include "hybrid_scheduler.hpp"
namespace nova::frgt {
enum class TimedStage:uint32_t { preprocessing=0,motion_estimation=1,frame_generation=2,ai_upscale=3,ray_reconstruction=4,count=5 };
struct StageTiming { float cpu_ms=0.0f;float gpu_ms=0.0f;bool cpu_valid=false;bool gpu_valid=false; };
class FrameTelemetry {
 public:
 using Clock=std::chrono::steady_clock;using Token=Clock::time_point;
 Token begin_cpu_stage() const noexcept{return Clock::now();}
 bool end_cpu_stage(TimedStage,Token) noexcept;
 // GPU time must originate from device timestamp queries, never CPU submit latency.
 bool record_gpu_timestamp_ms(TimedStage,float) noexcept;
 const StageTiming& get(TimedStage) const noexcept;\n bool apply_to(HybridTelemetry*) const noexcept;\n void reset() noexcept;
 private:static constexpr std::size_t kCount=static_cast<std::size_t>(TimedStage::count);std::array<StageTiming,kCount> timings_{};
};
}
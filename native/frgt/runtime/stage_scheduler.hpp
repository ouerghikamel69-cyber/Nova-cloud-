#pragma once
#include "hybrid_scheduler.hpp"
#include <cstdint>
namespace nova::frgt {
enum class FrgtStage : uint32_t { preprocessing=0, motion_estimation=1, frame_generation=2, ai_upscale=3, ray_reconstruction=4, count=5 };
struct StageCapabilities { bool cpu_implementation=false; bool gpu_implementation=false; bool partitionable=false; bool optional=false; };
enum class StagePlacement : uint32_t { skip=0, cpu=1, gpu=2, split=3 };
struct StagePlan { StagePlacement placement=StagePlacement::skip; float cpu_share=0.0f; float gpu_share=0.0f; };
StagePlan plan_stage(const StageCapabilities&, const HybridDecision&) noexcept;
}
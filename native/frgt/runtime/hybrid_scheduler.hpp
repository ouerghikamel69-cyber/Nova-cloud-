#pragma once

#include <cstdint>

namespace nova::frgt {

enum class HybridMode : uint32_t { cpu_only = 0, balanced = 1, gpu_preferred = 2 };

enum class SchedulerStatus : uint32_t {
  ok = 0,
  invalid_input = 1,
  no_usable_processor = 2
};

struct HybridTelemetry {
  float cpu_utilization = 0.0f;       // [0, 1]
  float gpu_utilization = 0.0f;       // [0, 1]
  float cpu_frame_ms = 0.0f;          // measured NOVA CPU work
  float gpu_frame_ms = 0.0f;          // measured NOVA GPU work
  float target_frame_ms = 16.6667f;
  uint64_t system_memory_free_bytes = 0;
  uint64_t system_memory_total_bytes = 0;
  uint64_t gpu_memory_free_bytes = 0;
  uint64_t gpu_memory_total_bytes = 0;
  float thermal_headroom = 1.0f;      // [0, 1], 1 = cool / no throttling
  bool cpu_available = true;
  bool gpu_available = true;
  bool gpu_compute_supported = true;
  bool motion_vectors_available = false;
  bool depth_available = false;
};

struct HybridDecision {
  HybridMode mode = HybridMode::cpu_only;
  float cpu_work_share = 1.0f;        // partitionable preprocessing only
  float gpu_work_share = 0.0f;        // partitionable GPU work only
  float render_scale = 0.75f;         // recommended input/output ratio
  bool enable_frame_generation = false;
  bool enable_ai_upscale = false;
  bool enable_ray_reconstruction = false;
  bool reduce_history_buffers = true;
  float estimated_pressure = 1.0f;
};

class HybridAdaptiveScheduler {
 public:
  SchedulerStatus update(const HybridTelemetry& telemetry,
                         HybridDecision* decision) noexcept;
  void reset() noexcept;

 private:
  float smoothed_cpu_pressure_ = -1.0f;
  float smoothed_gpu_pressure_ = -1.0f;
  float smoothed_memory_pressure_ = -1.0f;
  HybridMode previous_mode_ = HybridMode::balanced;
};

}  // namespace nova::frgt

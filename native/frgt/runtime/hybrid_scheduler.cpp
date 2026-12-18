#include "hybrid_scheduler.hpp"

#include <algorithm>
#include <cmath>

namespace nova::frgt {
namespace {

bool finite01(float v) { return std::isfinite(v) && v >= 0.0f && v <= 1.0f; }
float clamp01(float v) { return std::max(0.0f, std::min(1.0f, v)); }
float ema(float previous, float sample) {
  return previous < 0.0f ? sample : previous * 0.75f + sample * 0.25f;
}
float memory_pressure(uint64_t free_bytes, uint64_t total_bytes) {
  if (total_bytes == 0 || free_bytes > total_bytes) return -1.0f;
  const double used = static_cast<double>(total_bytes - free_bytes);
  return static_cast<float>(used / static_cast<double>(total_bytes));
}

}  // namespace

void HybridAdaptiveScheduler::reset() noexcept {
  smoothed_cpu_pressure_ = -1.0f;
  smoothed_gpu_pressure_ = -1.0f;
  smoothed_memory_pressure_ = -1.0f;
  previous_mode_ = HybridMode::balanced;
}

SchedulerStatus HybridAdaptiveScheduler::update(
    const HybridTelemetry& t, HybridDecision* out) noexcept {
  if (out == nullptr || !finite01(t.cpu_utilization) ||
      !finite01(t.gpu_utilization) || !finite01(t.thermal_headroom) ||
      !std::isfinite(t.cpu_frame_ms) || t.cpu_frame_ms < 0.0f ||
      !std::isfinite(t.gpu_frame_ms) || t.gpu_frame_ms < 0.0f ||
      !std::isfinite(t.target_frame_ms) || t.target_frame_ms <= 0.0f ||
      (t.system_memory_total_bytes != 0 &&
       t.system_memory_free_bytes > t.system_memory_total_bytes) ||
      (t.gpu_memory_total_bytes != 0 &&
       t.gpu_memory_free_bytes > t.gpu_memory_total_bytes)) {
    return SchedulerStatus::invalid_input;
  }
  if (!t.cpu_available && !(t.gpu_available && t.gpu_compute_supported))
    return SchedulerStatus::no_usable_processor;

  const float cpu_time_pressure = clamp01(t.cpu_frame_ms / t.target_frame_ms);
  const float gpu_time_pressure = clamp01(t.gpu_frame_ms / t.target_frame_ms);
  const float cpu_sample = std::max(t.cpu_utilization, cpu_time_pressure);
  const float gpu_sample = std::max(t.gpu_utilization, gpu_time_pressure);
  const float sys_mem = memory_pressure(t.system_memory_free_bytes,
                                        t.system_memory_total_bytes);
  const float gpu_mem = memory_pressure(t.gpu_memory_free_bytes,
                                        t.gpu_memory_total_bytes);
  const float mem_sample = std::max(sys_mem < 0.0f ? 0.0f : sys_mem,
                                    gpu_mem < 0.0f ? 0.0f : gpu_mem);

  smoothed_cpu_pressure_ = ema(smoothed_cpu_pressure_, cpu_sample);
  smoothed_gpu_pressure_ = ema(smoothed_gpu_pressure_, gpu_sample);
  smoothed_memory_pressure_ = ema(smoothed_memory_pressure_, mem_sample);

  const float thermal_penalty = 1.0f - t.thermal_headroom;
  const float cpu_pressure = clamp01(smoothed_cpu_pressure_ + thermal_penalty * 0.35f);
  const float gpu_pressure = clamp01(smoothed_gpu_pressure_ + thermal_penalty * 0.35f);
  const float mem_pressure = clamp01(smoothed_memory_pressure_);
  const bool gpu_usable = t.gpu_available && t.gpu_compute_supported;

  // Work shares apply only to workloads designed to be split (for example,
  // preprocessing/analysis). They do not imply that arbitrary shader work can
  // be migrated to CPU without a separate implementation.
  float cpu_capacity = t.cpu_available ? (1.0f - cpu_pressure) : 0.0f;
  float gpu_capacity = gpu_usable ? (1.0f - gpu_pressure) : 0.0f;
  if (mem_pressure > 0.88f) {
    cpu_capacity *= 0.75f;
    gpu_capacity *= 0.55f;
  }
  const float capacity_sum = cpu_capacity + gpu_capacity;
  if (capacity_sum > 0.0001f) {
    out->cpu_work_share = cpu_capacity / capacity_sum;
    out->gpu_work_share = gpu_capacity / capacity_sum;
  } else if (t.cpu_available && gpu_usable) {
    // Both processors are saturated: send partitionable work toward the
    // less pressured side, while the render-scale recommendation backs off.
    out->cpu_work_share = cpu_pressure <= gpu_pressure ? 1.0f : 0.0f;
    out->gpu_work_share = 1.0f - out->cpu_work_share;
  } else {
    out->cpu_work_share = t.cpu_available ? 1.0f : 0.0f;
    out->gpu_work_share = gpu_usable ? 1.0f : 0.0f;
  }

  if (!gpu_usable) {
    out->mode = HybridMode::cpu_only;
  } else if (gpu_pressure + 0.12f < cpu_pressure) {
    out->mode = HybridMode::gpu_preferred;
  } else {
    out->mode = HybridMode::balanced;
  }

  // Hysteresis avoids mode oscillation from small telemetry fluctuations.
  if (previous_mode_ != out->mode) {
    const float delta = std::fabs(cpu_pressure - gpu_pressure);
    if (delta < 0.12f && previous_mode_ != HybridMode::balanced)
      out->mode = previous_mode_;
  }
  previous_mode_ = out->mode;

  float scale = 1.0f;
  scale -= std::max(cpu_pressure, gpu_pressure) * 0.28f;
  scale -= std::max(0.0f, mem_pressure - 0.70f) * 0.65f;
  scale -= thermal_penalty * 0.20f;
  out->render_scale = std::max(0.50f, std::min(1.0f, scale));

  const bool enough_budget = std::max(cpu_pressure, gpu_pressure) < 0.72f &&
                             mem_pressure < 0.88f &&
                             t.thermal_headroom > 0.25f;
  out->enable_frame_generation = gpu_usable && enough_budget &&
      t.motion_vectors_available && t.depth_available &&
      t.gpu_frame_ms < t.target_frame_ms * 0.45f;
  out->enable_ai_upscale = gpu_usable && enough_budget &&
      t.gpu_frame_ms < t.target_frame_ms * 0.55f;
  // Ray reconstruction is intentionally gated off until an actual supported
  // ray-tracing/reconstruction backend reports and validates its capability.
  out->enable_ray_reconstruction = false;
  out->reduce_history_buffers = mem_pressure > 0.78f;
  out->estimated_pressure = std::max(cpu_pressure,
      std::max(gpu_pressure, std::max(mem_pressure, thermal_penalty)));
  return SchedulerStatus::ok;
}

}  // namespace nova::frgt

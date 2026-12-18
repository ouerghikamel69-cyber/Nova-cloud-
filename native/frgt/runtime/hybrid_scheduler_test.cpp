#include "hybrid_scheduler.hpp"

#include <cassert>
#include <cmath>
#include <limits>

using namespace nova::frgt;

int main() {
  HybridAdaptiveScheduler scheduler;
  HybridDecision d{};
  HybridTelemetry t{};
  t.cpu_utilization = 0.90f;
  t.gpu_utilization = 0.15f;
  t.cpu_frame_ms = 14.0f;
  t.gpu_frame_ms = 2.0f;
  t.target_frame_ms = 16.0f;
  t.system_memory_total_bytes = 8ull * 1024 * 1024 * 1024;
  t.system_memory_free_bytes = 5ull * 1024 * 1024 * 1024;
  t.gpu_memory_total_bytes = 2ull * 1024 * 1024 * 1024;
  t.gpu_memory_free_bytes = 1500ull * 1024 * 1024;
  t.thermal_headroom = 0.9f;
  t.motion_vectors_available = true;
  t.depth_available = true;
  assert(scheduler.update(t, &d) == SchedulerStatus::ok);
  assert(d.gpu_work_share > d.cpu_work_share);
  assert(d.render_scale >= 0.50f && d.render_scale <= 1.0f);

  scheduler.reset();
  t.cpu_utilization = 0.20f;
  t.gpu_utilization = 0.95f;
  t.cpu_frame_ms = 2.0f;
  t.gpu_frame_ms = 15.0f;
  assert(scheduler.update(t, &d) == SchedulerStatus::ok);
  assert(d.cpu_work_share > d.gpu_work_share);
  assert(!d.enable_frame_generation);
  assert(!d.enable_ray_reconstruction);

  t.cpu_available = false;
  t.gpu_available = false;
  assert(scheduler.update(t, &d) == SchedulerStatus::no_usable_processor);

  t.cpu_available = true;
  t.gpu_available = true;
  t.cpu_utilization = std::numeric_limits<float>::quiet_NaN();
  assert(scheduler.update(t, &d) == SchedulerStatus::invalid_input);
  assert(scheduler.update(t, nullptr) == SchedulerStatus::invalid_input);
  return 0;
}

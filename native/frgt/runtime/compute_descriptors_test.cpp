#include "compute_descriptors.hpp"

#include <cassert>
#include <stdexcept>
#include <vector>

int main() {
  using nova::frgt::ComputePipelineKind;
  using nova::frgt::make_descriptor_pool_plan;

  const auto plan = make_descriptor_pool_plan({
      ComputePipelineKind::motion_estimation,
      ComputePipelineKind::frame_generation,
      ComputePipelineKind::ai_uhd_upscale,
  });
  assert(plan.max_sets == 3);
  assert(plan.storage_images == 7);
  assert(plan.storage_buffers == 3);

  const auto single = make_descriptor_pool_plan({
      ComputePipelineKind::frame_generation,
  });
  assert(single.max_sets == 1);
  assert(single.storage_images == 3);
  assert(single.storage_buffers == 1);

  bool rejected_empty = false;
  try {
    (void)make_descriptor_pool_plan({});
  } catch (const std::invalid_argument&) {
    rejected_empty = true;
  }
  assert(rejected_empty);
  return 0;
}

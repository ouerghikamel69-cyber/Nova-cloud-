#include "compute_dispatch.hpp"

#include <stdexcept>

namespace nova::frgt {
namespace {

void validate(const ComputeDispatch& d, uint32_t divisor) {
  if (d.command_buffer == VK_NULL_HANDLE ||
      d.pipeline == VK_NULL_HANDLE ||
      d.pipeline_layout == VK_NULL_HANDLE ||
      d.descriptor_set == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT dispatch handles must be valid");
  }
  if (d.width == 0 || d.height == 0 ||
      d.width > UINT32_MAX - 7 || d.height > UINT32_MAX - 7) {
    throw std::invalid_argument("NOVA FRGT dispatch extent is invalid");
  }
  if (divisor == 2 && (d.width < 2 || d.height < 2)) {
    throw std::invalid_argument("NOVA UHD output extent must be at least 2x2");
  }
}

void record(const ComputeDispatch& d, uint32_t divisor) {
  validate(d, divisor);
  vkCmdBindPipeline(d.command_buffer, VK_PIPELINE_BIND_POINT_COMPUTE,
                    d.pipeline);
  vkCmdBindDescriptorSets(d.command_buffer, VK_PIPELINE_BIND_POINT_COMPUTE,
                          d.pipeline_layout, 0, 1, &d.descriptor_set, 0,
                          nullptr);
  const uint32_t groups_x = (d.width + 7) / 8;
  const uint32_t groups_y = (d.height + 7) / 8;
  vkCmdDispatch(d.command_buffer, groups_x, groups_y, 1);
}

}  // namespace

void record_frame_generation(const ComputeDispatch& dispatch) {
  record(dispatch, 1);
}

void record_uhd_upscale(const ComputeDispatch& dispatch) {
  record(dispatch, 2);
}

}  // namespace nova::frgt

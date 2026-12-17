#include "compute_dispatch.hpp"

#include <limits>
#include <stdexcept>

namespace nova::frgt {
namespace {

uint32_t groups_for(uint32_t extent) { return (extent + 7u) / 8u; }

void validate(const ComputeDispatch& d, bool upscale) {
  if (d.physical_device == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT physical device is required");
  }
  if (d.command_buffer == VK_NULL_HANDLE ||
      d.pipeline == VK_NULL_HANDLE ||
      d.pipeline_layout == VK_NULL_HANDLE ||
      d.descriptor_set == VK_NULL_HANDLE) {
    throw std::invalid_argument("NOVA FRGT dispatch handles must be valid");
  }
  if (d.width == 0 || d.height == 0) {
    throw std::invalid_argument("NOVA FRGT dispatch extent is invalid");
  }
  const uint32_t scale = upscale ? 2u : 1u;
  const uint32_t max_extent =
      (std::numeric_limits<uint32_t>::max)() - 7u;
  if (d.width > max_extent / scale || d.height > max_extent / scale) {
    throw std::invalid_argument("NOVA FRGT output extent overflows dispatch");
  }
  VkPhysicalDeviceProperties properties{};
  vkGetPhysicalDeviceProperties(d.physical_device, &properties);
  const uint32_t groups_x = groups_for(d.width * scale);
  const uint32_t groups_y = groups_for(d.height * scale);
  if (groups_x > properties.limits.maxComputeWorkGroupCount[0] ||
      groups_y > properties.limits.maxComputeWorkGroupCount[1]) {
    throw std::invalid_argument(
        "NOVA FRGT dispatch exceeds physical-device workgroup limits");
  }
}

void record(const ComputeDispatch& d, bool upscale) {
  validate(d, upscale);
  vkCmdBindPipeline(d.command_buffer, VK_PIPELINE_BIND_POINT_COMPUTE,
                    d.pipeline);
  vkCmdBindDescriptorSets(d.command_buffer, VK_PIPELINE_BIND_POINT_COMPUTE,
                          d.pipeline_layout, 0, 1, &d.descriptor_set, 0,
                          nullptr);
  const uint32_t scale = upscale ? 2u : 1u;
  vkCmdDispatch(d.command_buffer, groups_for(d.width * scale),
                groups_for(d.height * scale), 1);
}

}  // namespace

void record_motion_estimation(const ComputeDispatch& dispatch) {
  record(dispatch, false);
}

void record_frame_generation(const ComputeDispatch& dispatch) {
  record(dispatch, false);
}

void record_uhd_upscale(const ComputeDispatch& dispatch) {
  record(dispatch, true);
}

}  // namespace nova::frgt

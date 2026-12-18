#include "../sdk/nova_frgt_sdk.h"

#include <cassert>
#include <cmath>
#include <cstdint>
#include <limits>
#include <type_traits>

template <typename Handle>
Handle fake_handle(uintptr_t value) {
  if constexpr (std::is_pointer_v<Handle>) {
    return reinterpret_cast<Handle>(value);
  } else {
    return static_cast<Handle>(value);
  }
}

int main() {
  const NovaFrgtApi* api = nova_frgt_get_api(NOVA_FRGT_SDK_VERSION);
  assert(api != nullptr);
  assert(api->sdk_version == NOVA_FRGT_SDK_VERSION);
  assert(nova_frgt_get_api(NOVA_FRGT_SDK_VERSION + 1) == nullptr);

  NovaFrgtCapabilities caps{};
  caps.struct_size = sizeof(caps);
  assert(api->query_capabilities(&caps) == NOVA_FRGT_ERROR_NOT_INITIALIZED);

  NovaFrgtDeviceContext context{};
  context.struct_size = sizeof(context);
  context.graphics_api = NOVA_FRGT_GRAPHICS_VULKAN;
  context.device = 1;
  context.physical_device = 2;
  context.graphics_queue = 3;
  assert(api->initialize(&context) == NOVA_FRGT_SUCCESS);

  caps = {};
  caps.struct_size = sizeof(caps);
  assert(api->query_capabilities(&caps) == NOVA_FRGT_SUCCESS);
  assert(caps.graphics_api == NOVA_FRGT_GRAPHICS_VULKAN);
  assert(caps.supported_features == 0);

  NovaFrgtSettings settings{};
  settings.struct_size = sizeof(settings);
  settings.render_scale = 1.0f;
  assert(api->configure(&settings) == NOVA_FRGT_SUCCESS);
  settings.enabled_features = NOVA_FRGT_FEATURE_FRAME_GENERATION;
  assert(api->configure(&settings) == NOVA_FRGT_ERROR_UNSUPPORTED_FEATURE);
  settings.enabled_features = 0;
  settings.sharpening = std::numeric_limits<float>::quiet_NaN();
  assert(api->configure(&settings) == NOVA_FRGT_ERROR_INVALID_ARGUMENT);

  NovaFrgtFrameResources frame{};
  frame.struct_size = sizeof(frame);
  frame.color_current = 10;
  frame.output_color = 11;
  frame.render_extent = {1280, 720};
  frame.output_extent = {1920, 1080};
  frame.delta_seconds = 1.0f / 60.0f;
  assert(api->process_frame(&frame, 12) == NOVA_FRGT_ERROR_UNSUPPORTED_FEATURE);
  frame.delta_seconds = std::numeric_limits<float>::infinity();
  assert(api->process_frame(&frame, 12) == NOVA_FRGT_ERROR_INVALID_ARGUMENT);

  api->shutdown();
  assert(api->query_capabilities(&caps) == NOVA_FRGT_ERROR_NOT_INITIALIZED);
  return 0;
}

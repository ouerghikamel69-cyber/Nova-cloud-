#include "../sdk/nova_frgt_sdk.h"

#include <cmath>
#include <cstdint>
#include <mutex>

namespace {

std::mutex g_mutex;
bool g_initialized = false;
NovaFrgtGraphicsApi g_graphics_api = NOVA_FRGT_GRAPHICS_VULKAN;

NovaFrgtResult initialize(const NovaFrgtDeviceContext* context) {
  if (context == nullptr || context->struct_size < sizeof(NovaFrgtDeviceContext))
    return NOVA_FRGT_ERROR_INVALID_ARGUMENT;
  if (context->graphics_api != NOVA_FRGT_GRAPHICS_VULKAN)
    return NOVA_FRGT_ERROR_UNSUPPORTED_API;
  if (context->device == 0 || context->physical_device == 0 ||
      context->graphics_queue == 0)
    return NOVA_FRGT_ERROR_INVALID_ARGUMENT;

  std::lock_guard<std::mutex> lock(g_mutex);
  g_graphics_api = context->graphics_api;
  g_initialized = true;
  return NOVA_FRGT_SUCCESS;
}

NovaFrgtResult query_capabilities(NovaFrgtCapabilities* capabilities) {
  if (capabilities == nullptr ||
      capabilities->struct_size < sizeof(NovaFrgtCapabilities))
    return NOVA_FRGT_ERROR_INVALID_ARGUMENT;

  std::lock_guard<std::mutex> lock(g_mutex);
  if (!g_initialized) return NOVA_FRGT_ERROR_NOT_INITIALIZED;

  const uint32_t caller_size = capabilities->struct_size;
  *capabilities = {};
  capabilities->struct_size = caller_size;
  capabilities->graphics_api = static_cast<uint32_t>(g_graphics_api);
  // No processing feature is advertised until its complete GPU path is
  // implemented and validated on a real device.
  return NOVA_FRGT_SUCCESS;
}

NovaFrgtResult configure(const NovaFrgtSettings* settings) {
  if (settings == nullptr || settings->struct_size < sizeof(NovaFrgtSettings))
    return NOVA_FRGT_ERROR_INVALID_ARGUMENT;
  if (!std::isfinite(settings->render_scale) ||
      !std::isfinite(settings->sharpening) ||
      !std::isfinite(settings->frame_generation_strength) ||
      settings->render_scale < 0.0f || settings->render_scale > 1.0f ||
      settings->sharpening < 0.0f || settings->sharpening > 1.0f ||
      settings->frame_generation_strength < 0.0f ||
      settings->frame_generation_strength > 1.0f)
    return NOVA_FRGT_ERROR_INVALID_ARGUMENT;

  std::lock_guard<std::mutex> lock(g_mutex);
  if (!g_initialized) return NOVA_FRGT_ERROR_NOT_INITIALIZED;
  if (settings->enabled_features != 0)
    return NOVA_FRGT_ERROR_UNSUPPORTED_FEATURE;
  return NOVA_FRGT_SUCCESS;
}

NovaFrgtResult process_frame(const NovaFrgtFrameResources* resources,
                             uintptr_t command_context) {
  if (resources == nullptr ||
      resources->struct_size < sizeof(NovaFrgtFrameResources) ||
      command_context == 0 || resources->color_current == 0 ||
      resources->output_color == 0 || resources->render_extent.width == 0 ||
      resources->render_extent.height == 0 ||
      resources->output_extent.width == 0 ||
      resources->output_extent.height == 0 ||
      !std::isfinite(resources->delta_seconds) ||
      resources->delta_seconds <= 0.0f)
    return NOVA_FRGT_ERROR_INVALID_ARGUMENT;

  std::lock_guard<std::mutex> lock(g_mutex);
  if (!g_initialized) return NOVA_FRGT_ERROR_NOT_INITIALIZED;
  // The ABI and validation path are live, but the end-to-end Vulkan frame
  // graph (descriptors, transitions, submission and output hand-off) is not.
  return NOVA_FRGT_ERROR_UNSUPPORTED_FEATURE;
}

void shutdown() {
  std::lock_guard<std::mutex> lock(g_mutex);
  g_initialized = false;
  g_graphics_api = NOVA_FRGT_GRAPHICS_VULKAN;
}

const NovaFrgtApi kApi = {
    sizeof(NovaFrgtApi),
    NOVA_FRGT_SDK_VERSION,
    &initialize,
    &query_capabilities,
    &configure,
    &process_frame,
    &shutdown,
};

}  // namespace

extern "C" NOVA_FRGT_API const NovaFrgtApi* nova_frgt_get_api(
    uint32_t requested_version) {
  if (requested_version != NOVA_FRGT_SDK_VERSION) return nullptr;
  return &kApi;
}

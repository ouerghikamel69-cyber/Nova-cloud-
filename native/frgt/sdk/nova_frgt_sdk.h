#pragma once

#include <stdint.h>

#if defined(_WIN32)
  #if defined(NOVA_FRGT_SDK_BUILD)
    #define NOVA_FRGT_API __declspec(dllexport)
  #else
    #define NOVA_FRGT_API __declspec(dllimport)
  #endif
#else
  #define NOVA_FRGT_API __attribute__((visibility("default")))
#endif

#ifdef __cplusplus
extern "C" {
#endif

#define NOVA_FRGT_SDK_VERSION 1u

typedef enum NovaFrgtGraphicsApi {
  NOVA_FRGT_GRAPHICS_VULKAN = 1,
  NOVA_FRGT_GRAPHICS_D3D12 = 2
} NovaFrgtGraphicsApi;

typedef enum NovaFrgtFeature {
  NOVA_FRGT_FEATURE_FRAME_GENERATION = 1u << 0,
  NOVA_FRGT_FEATURE_AI_SUPER_RESOLUTION = 1u << 1,
  NOVA_FRGT_FEATURE_AI_ANTI_ALIASING = 1u << 2,
  NOVA_FRGT_FEATURE_RAY_RECONSTRUCTION = 1u << 3
} NovaFrgtFeature;

typedef enum NovaFrgtResult {
  NOVA_FRGT_SUCCESS = 0,
  NOVA_FRGT_ERROR_INVALID_ARGUMENT = 1,
  NOVA_FRGT_ERROR_UNSUPPORTED_API = 2,
  NOVA_FRGT_ERROR_UNSUPPORTED_FEATURE = 3,
  NOVA_FRGT_ERROR_RESOURCE_STATE = 4,
  NOVA_FRGT_ERROR_DEVICE_LOST = 5,
  NOVA_FRGT_ERROR_NOT_INITIALIZED = 6
} NovaFrgtResult;

typedef struct NovaFrgtExtent2D {
  uint32_t width;
  uint32_t height;
} NovaFrgtExtent2D;

typedef struct NovaFrgtDeviceContext {
  uint32_t struct_size;
  NovaFrgtGraphicsApi graphics_api;
  // Opaque native handles. Their interpretation is defined by graphics_api.
  // The game engine retains ownership; NOVA FRGT must not destroy them.
  uintptr_t device;
  uintptr_t physical_device;
  uintptr_t graphics_queue;
  uint32_t queue_family_index;
} NovaFrgtDeviceContext;

typedef struct NovaFrgtFrameResources {
  uint32_t struct_size;
  // Opaque native texture/image handles owned by the game engine.
  uintptr_t color_current;
  uintptr_t color_previous;
  uintptr_t depth_current;
  uintptr_t motion_vectors;
  uintptr_t output_color;
  NovaFrgtExtent2D render_extent;
  NovaFrgtExtent2D output_extent;
  uint32_t color_format;
  uint32_t depth_format;
  uint32_t motion_vector_format;
  uint32_t frame_index;
  float delta_seconds;
  // The engine must provide resources in the documented states/layouts and
  // perform the required ownership transfers and synchronization.
} NovaFrgtFrameResources;

typedef struct NovaFrgtSettings {
  uint32_t struct_size;
  uint32_t enabled_features;
  float render_scale;
  float sharpening;
  float frame_generation_strength;
  uint32_t quality_mode;
} NovaFrgtSettings;

typedef struct NovaFrgtCapabilities {
  uint32_t struct_size;
  uint32_t supported_features;
  uint32_t graphics_api;
  uint32_t max_texture_width;
  uint32_t max_texture_height;
  uint32_t requires_motion_vectors;
  uint32_t requires_depth;
  uint32_t reserved[8];
} NovaFrgtCapabilities;

typedef struct NovaFrgtApi {
  uint32_t struct_size;
  uint32_t sdk_version;
  NovaFrgtResult (*initialize)(const NovaFrgtDeviceContext* context);
  NovaFrgtResult (*query_capabilities)(NovaFrgtCapabilities* capabilities);
  NovaFrgtResult (*configure)(const NovaFrgtSettings* settings);
  // Records work into the engine-provided command context in a future
  // backend implementation. This SDK contract does not imply the function
  // is available until the runtime exports a matching implementation.
  NovaFrgtResult (*process_frame)(const NovaFrgtFrameResources* resources,
                                  uintptr_t command_context);
  void (*shutdown)(void);
} NovaFrgtApi;

// Runtime entry point. A game must link/load the official NOVA FRGT runtime
// and explicitly call this API; it is not a global driver override.
NOVA_FRGT_API const NovaFrgtApi* nova_frgt_get_api(uint32_t requested_version);

#ifdef __cplusplus
}
#endif

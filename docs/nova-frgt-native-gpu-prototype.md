{
  "name": "NOVA FRGT UHD SR",
  "version": 1,
  "architecture": "2x residual CNN",
  "input": "RGBA8 image",
  "output": "RGBA8 image at 2x width and 2x height",
  "precision": "float32",
  "hidden_channels": 16,
  "input_features": 7,
  "kernel": "3x3",
  "weight_layout": {
    "conv1_weights": 1008,
    "conv1_bias": 16,
    "conv2_weights": 48,
    "conv2_bias": 3
  },
  "trained_weights_included": false,
  "runtime_enabled": false,
  "note": "A trained, validated model is required. Do not dispatch with placeholder or untrusted weights."
}


## UHD inference safety hardening

The compute shader now checks that the output extent is exactly 2x the input extent and that the model SSBO contains at least 1,075 float32 values before reading weights. Short buffers and non-finite hidden/output activations take the bilinear fallback path for that pixel. This prevents out-of-bounds model reads and avoids propagating NaN/Inf into the output. This is defensive shader behavior, not evidence of a trained model or active AI runtime.

## Ray-tracing integration gate

The current ray-tracing stages remain shader-only. The closest-hit normal is still a visual placeholder and must not be used as production geometry shading. Before enabling RT, the native renderer must provide real vertex/index/material buffers, BLAS and TLAS construction, a shader-binding table, a Vulkan ray-tracing pipeline, explicit synchronization and resource lifetime management, plus capability checks for the required Vulkan extensions/features. A Windows DXR backend is a separate implementation and validation target. No external-game injection or anti-cheat bypass is part of this design.


## Native Vulkan capability probe

`native/frgt/runtime/vulkan_capabilities.cpp` now queries the selected physical device's Vulkan API version, required ray-tracing device extensions, and the Vulkan 1.2 buffer-device-address, acceleration-structure, and ray-tracing-pipeline feature bits. It returns an explicit list of missing requirements and fails closed for devices below Vulkan 1.2. The probe is compiled by the Linux CI job.

This is a capability gate only: it does not create a logical device, enable extensions, allocate buffers, build BLAS/TLAS, create an SBT or RT pipeline, dispatch rays, or present frames. A positive probe must never be treated as proof that the NOVA ray-tracing renderer is operational.

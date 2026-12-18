# NOVA FRGT Hybrid Adaptive Scheduler

## Purpose
The scheduler balances partitionable CPU-side preprocessing and GPU compute according to measured frame time, utilization, memory pressure, and thermal headroom. It is designed to avoid treating a weak device as a GPU-only device.

## Inputs
- CPU and GPU utilization plus measured NOVA CPU/GPU frame time.
- Target frame budget.
- Available system RAM and GPU memory.
- Thermal headroom.
- CPU/GPU availability and compute support.
- Motion-vector and depth availability.

## Outputs
- Normalized CPU/GPU work shares for workloads explicitly implemented as partitionable.
- Recommended render scale.
- Conservative Frame Generation and AI-upscaling gates.
- Memory-history reduction recommendation.
- A mode hint for CPU-only, balanced, or GPU-preferred scheduling.

## Safety and correctness rules
- Invalid, non-finite, or out-of-range telemetry is rejected.
- Unsupported processors are never assigned work.
- Work shares are normalized and do not imply arbitrary GPU shaders can execute on CPU.
- A moving average smooths telemetry and mode hysteresis reduces rapid switching.
- High pressure lowers render scale and disables optional expensive features.
- Ray Reconstruction remains disabled until a real compatible backend is implemented and capability-tested.
- If both processors are saturated, the scheduler recommends reduced render scale and assigns partitionable work to the less pressured processor.

## Important implementation boundary
This module is a telemetry-driven decision component. It does not yet collect hardware telemetry itself, move arbitrary rendering work between CPU and GPU, or wire every FRGT pipeline stage to the returned shares. Engine integration must instrument stages and apply the decisions at safe scheduling boundaries. GPU-only operations (for example Vulkan compute shader dispatch) cannot be moved to CPU without a separate CPU implementation.

## Low-end device policy
Prefer stable frame pacing over synthetic FPS. Reduce render scale and history memory under pressure, skip Frame Generation when the GPU budget is tight or required motion/depth inputs are missing, and keep a CPU fallback for stages with a real CPU implementation.

# Low-end CPU/GPU execution integration

This layer adds concrete primitives around the hybrid policy:
- FrameTelemetry measures NOVA CPU stage duration with steady_clock.
- GPU duration is accepted only from backend device timestamp queries. CPU queue-submit latency is not misreported as GPU execution time.
- plan_stage selects only implementations declared by each stage. Splitting is allowed only when both implementations exist and the stage explicitly declares itself partitionable.
- GPU-only shader stages remain GPU-only unless a separate CPU implementation is authored and validated.

## CPU-only build validation

Configure native/frgt/low_end as a standalone CMake source directory. It does not require the Vulkan SDK, so policy and telemetry tests can run on CPU-only development hosts. This does not validate Vulkan execution.

Production wiring still requires Vulkan timestamp-query adapters, platform memory/thermal providers, and registration of each real renderer stage. No hardware telemetry or production renderer integration is claimed by these primitives.
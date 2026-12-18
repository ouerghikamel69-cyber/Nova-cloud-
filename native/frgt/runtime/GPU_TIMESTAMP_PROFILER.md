# Vulkan GPU timestamp profiler

The profiler creates a Vulkan timestamp query pool with two queries per FRGT stage.
Record `reset_gpu_timestamps` once in a command buffer, then bracket each measured
compute stage with `begin_gpu_timestamp` and `end_gpu_timestamp`. Submit the
command buffer and call `read_gpu_timestamp` only after its completion fence signals.

The read path is non-blocking: `not_ready` means the submission has not completed.
Durations use the physical device timestamp period and the queue family's valid-bit
width, including wraparound handling. Devices/queue families with zero timestamp
valid bits are reported as unsupported. The profiler measures GPU command execution
between timestamp points; it does not measure CPU submit latency.

The caller owns command buffers, queue submission, fences, and synchronization.
The current implementation measures compute-shader stages only and must be wired
into the renderer before any runtime performance claims can be made.
import 'dart:typed_data';

import 'nova_frgt_engine.dart';

enum NovaFrgtPlatform { android, windows, web, linux, macos, ios, unknown }

/// Contract for a real FRGT execution backend. Implementations must return
/// capability flags only for features they can execute and have validated.
abstract interface class NovaFrgtBackend {
  String get id;
  int get priority;
  bool isAvailable(NovaFrgtPlatform platform);
  NovaFrgtBackendCapabilities get capabilities;

  NovaFrgtResult generateFrame({
    required Uint8List previousFrame,
    required Uint8List currentFrame,
    required int width,
    required int height,
    required int blockSize,
    required int searchRadius,
  });
}

/// Correctness/reference backend. This is CPU processing, not GPU acceleration.
class NovaFrgtCpuReferenceBackend implements NovaFrgtBackend {
  NovaFrgtCpuReferenceBackend({
    NovaFrgtEngine engine = const NovaFrgtEngine(),
  }) : _engine = engine;

  final NovaFrgtEngine _engine;

  @override
  String get id => 'NOVA_CPU_BLOCK_MATCHING_REFERENCE';

  @override
  int get priority => 0;

  @override
  bool isAvailable(NovaFrgtPlatform platform) => true;

  @override
  NovaFrgtBackendCapabilities get capabilities =>
      const NovaFrgtBackendCapabilities(
        frameInterpolation: true,
        gpuAcceleration: false,
        rayTracing: false,
        graphicsQualityPipeline: false,
      );

  @override
  NovaFrgtResult generateFrame({
    required Uint8List previousFrame,
    required Uint8List currentFrame,
    required int width,
    required int height,
    required int blockSize,
    required int searchRadius,
  }) {
    return _engine.generateMidpoint(
      frameA: previousFrame,
      frameB: currentFrame,
      width: width,
      height: height,
      blockSize: blockSize,
      searchRadius: searchRadius,
    );
  }
}

class NovaFrgtBackendCapabilities {
  const NovaFrgtBackendCapabilities({
    required this.frameInterpolation,
    required this.gpuAcceleration,
    required this.rayTracing,
    required this.graphicsQualityPipeline,
  });

  final bool frameInterpolation;
  final bool gpuAcceleration;
  final bool rayTracing;
  final bool graphicsQualityPipeline;
}

/// Selects only backends that explicitly report availability on this platform.
/// CPU reference remains the safe fallback until native GPU backends exist.
class NovaFrgtBackendRegistry {
  NovaFrgtBackendRegistry({
    required this.platform,
    List<NovaFrgtBackend>? backends,
  }) : _backends = List.unmodifiable(
          backends ?? <NovaFrgtBackend>[NovaFrgtCpuReferenceBackend()],
        );

  final NovaFrgtPlatform platform;
  final List<NovaFrgtBackend> _backends;

  NovaFrgtBackend get activeBackend {
    final candidates = _backends
        .where((backend) => backend.isAvailable(platform))
        .toList()
      ..sort((a, b) => b.priority.compareTo(a.priority));
    if (candidates.isEmpty) {
      throw StateError('No validated NOVA FRGT backend is available.');
    }
    return candidates.first;
  }
}

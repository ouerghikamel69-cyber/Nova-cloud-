import 'dart:typed_data';

import 'nova_frgt_engine.dart';

/// Central entry point for all NOVA-owned graphics features.
///
/// Platform backends are registered only after they are implemented and
/// validated. The CPU implementation remains a reference backend.
class NovaFrgtCore {
  NovaFrgtCore({
    NovaFrgtEngine engine = const NovaFrgtEngine(),
    NovaFrgtSecurityPolicy securityPolicy = const NovaFrgtSecurityPolicy(),
  })  : _engine = engine,
        securityPolicy = securityPolicy;

  final NovaFrgtEngine _engine;
  final NovaFrgtSecurityPolicy securityPolicy;
  final NovaFrgtMetrics metrics = NovaFrgtMetrics();

  static const int maxFramePixels = 16 * 1024 * 1024;
  bool _enabled = true;

  bool get enabled => _enabled;
  String get activeBackend => 'NOVA_CPU_BLOCK_MATCHING_REFERENCE';

  /// Truthful capability report. A feature is enabled only when a working
  /// backend has actually been registered and validated.
  NovaFrgtCapabilities get capabilities => const NovaFrgtCapabilities(
        frameInterpolation: true,
        gpuAcceleration: false,
        rayTracing: false,
        graphicsQualityPipeline: false,
        externalGameCapture: false,
        supportedPlatforms: <String>['Dart CPU reference'],
      );

  void setEnabled(bool value) {
    _enabled = value;
  }

  NovaFrgtResult generateFrame({
    required Uint8List previousFrame,
    required Uint8List currentFrame,
    required int width,
    required int height,
    int blockSize = 8,
    int searchRadius = 4,
  }) {
    if (!_enabled) {
      throw StateError('NOVA FRGT is disabled by the user or safety policy.');
    }
    securityPolicy.validateFrameInput(
      width: width,
      height: height,
      previousFrame: previousFrame,
      currentFrame: currentFrame,
      maxPixels: maxFramePixels,
    );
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

/// Conservative defaults: no game injection, anti-cheat interference,
/// privilege escalation, credential collection, or silent external capture.
class NovaFrgtSecurityPolicy {
  const NovaFrgtSecurityPolicy({
    this.allowNOVAOwnedFrameBuffers = true,
    this.allowExternalGameCapture = false,
    this.allowProcessInjection = false,
    this.allowAntiCheatInterference = false,
    this.allowPrivilegeEscalation = false,
    this.allowCredentialCollection = false,
  });

  final bool allowNOVAOwnedFrameBuffers;
  final bool allowExternalGameCapture;
  final bool allowProcessInjection;
  final bool allowAntiCheatInterference;
  final bool allowPrivilegeEscalation;
  final bool allowCredentialCollection;

  void validateFrameInput({
    required int width,
    required int height,
    required Uint8List previousFrame,
    required Uint8List currentFrame,
    required int maxPixels,
  }) {
    if (!allowNOVAOwnedFrameBuffers) {
      throw StateError('NOVA-owned frame processing is disabled by policy.');
    }
    if (width <= 0 || height <= 0 || width > maxPixels ~/ height) {
      throw ArgumentError('Frame dimensions exceed the safe processing limit.');
    }
    final expectedBytes = width * height * 4;
    if (previousFrame.length != expectedBytes ||
        currentFrame.length != expectedBytes) {
      throw ArgumentError('Frame buffers do not match the declared RGBA size.');
    }
  }

  bool get permitsExternalCapture => allowExternalGameCapture &&
      !allowProcessInjection &&
      !allowAntiCheatInterference &&
      !allowPrivilegeEscalation;
}

class NovaFrgtCapabilities {
  const NovaFrgtCapabilities({
    required this.frameInterpolation,
    required this.gpuAcceleration,
    required this.rayTracing,
    required this.graphicsQualityPipeline,
    required this.externalGameCapture,
    required this.supportedPlatforms,
  });

  final bool frameInterpolation;
  final bool gpuAcceleration;
  final bool rayTracing;
  final bool graphicsQualityPipeline;
  final bool externalGameCapture;
  final List<String> supportedPlatforms;
}

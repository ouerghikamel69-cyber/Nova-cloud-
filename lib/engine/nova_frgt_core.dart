import 'dart:typed_data';

import 'nova_frgt_backend.dart';
import 'nova_frgt_contracts.dart';
import 'nova_frgt_engine.dart';

/// Central entry point for all NOVA-owned graphics features.
class NovaFrgtCore {
  NovaFrgtCore({
    NovaFrgtSecurityPolicy securityPolicy = const NovaFrgtSecurityPolicy(),
    NovaFrgtPlatform platform = NovaFrgtPlatform.unknown,
    NovaFrgtBackendRegistry? backendRegistry,
  })  : securityPolicy = securityPolicy,
        backendRegistry = backendRegistry ??
            NovaFrgtBackendRegistry(platform: platform);

  final NovaFrgtSecurityPolicy securityPolicy;
  final NovaFrgtBackendRegistry backendRegistry;
  final NovaFrgtMetrics metrics = NovaFrgtMetrics();

  static const int maxFramePixels = 16 * 1024 * 1024;
  bool _enabled = true;

  bool get enabled => _enabled;
  String get activeBackend => backendRegistry.activeBackend.id;

  /// A capability is true only when the selected backend reports it.
  NovaFrgtCapabilities get capabilities {
    final backend = backendRegistry.activeBackend;
    final caps = backend.capabilities;
    return NovaFrgtCapabilities(
      frameInterpolation: caps.frameInterpolation,
      gpuAcceleration: caps.gpuAcceleration,
      rayTracing: caps.rayTracing,
      graphicsQualityPipeline: caps.graphicsQualityPipeline,
      externalGameCapture: false,
      supportedPlatforms: <String>[backendRegistry.platform.name, backend.id],
    );
  }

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
      throw const NovaFrgtException(
        NovaFrgtErrorCode.disabled,
        'NOVA FRGT is disabled by the user or safety policy.',
      );
    }
    if (blockSize <= 0 || searchRadius < 0) {
      throw const NovaFrgtException(
        NovaFrgtErrorCode.invalidParameter,
        'Block size must be positive and search radius cannot be negative.',
      );
    }
    securityPolicy.validateFrameInput(
      width: width,
      height: height,
      previousFrame: previousFrame,
      currentFrame: currentFrame,
      maxPixels: maxFramePixels,
    );
    return backendRegistry.activeBackend.generateFrame(
      previousFrame: previousFrame,
      currentFrame: currentFrame,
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
      throw const NovaFrgtException(
        NovaFrgtErrorCode.disabled,
        'NOVA-owned frame processing is disabled by policy.',
      );
    }
    NovaFrgtFrameContract(width: width, height: height).validatePair(
      previousFrame: previousFrame,
      currentFrame: currentFrame,
      maxPixels: maxPixels,
    );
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

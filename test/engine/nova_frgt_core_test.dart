import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/engine/nova_frgt_backend.dart';
import 'package:nova_cloud/engine/nova_frgt_contracts.dart';
import 'package:nova_cloud/engine/nova_frgt_core.dart';
import 'package:nova_cloud/engine/nova_frgt_engine.dart';

void main() {
  group('NovaFrgtCore', () {
    test('routes NOVA-owned frame buffers through the CPU reference backend', () {
      final core = NovaFrgtCore(platform: NovaFrgtPlatform.android);
      final a = Uint8List(8 * 8 * 4);
      final b = Uint8List(8 * 8 * 4);

      final result = core.generateFrame(
        previousFrame: a,
        currentFrame: b,
        width: 8,
        height: 8,
      );

      expect(result.generatedFrames, 1);
      expect(result.backend, 'NOVA_CPU_BLOCK_MATCHING_REFERENCE');
      expect(core.capabilities.frameInterpolation, isTrue);
      expect(core.capabilities.gpuAcceleration, isFalse);
      expect(core.capabilities.rayTracing, isFalse);
      expect(core.capabilities.externalGameCapture, isFalse);
    });

    test('blocks processing with a stable disabled error code', () {
      final core = NovaFrgtCore()..setEnabled(false);
      final frame = Uint8List(4);
      expect(
        () => core.generateFrame(
          previousFrame: frame,
          currentFrame: frame,
          width: 1,
          height: 1,
        ),
        throwsA(isA<NovaFrgtException>().having(
          (error) => error.code,
          'code',
          NovaFrgtErrorCode.disabled,
        )),
      );
    });

    test('rejects unsafe frame dimensions before allocation', () {
      const policy = NovaFrgtSecurityPolicy();
      expect(
        () => policy.validateFrameInput(
          width: NovaFrgtCore.maxFramePixels + 1,
          height: 1,
          previousFrame: Uint8List(0),
          currentFrame: Uint8List(0),
          maxPixels: NovaFrgtCore.maxFramePixels,
        ),
        throwsA(isA<NovaFrgtException>().having(
          (error) => error.code,
          'code',
          NovaFrgtErrorCode.frameTooLarge,
        )),
      );
    });

    test('external capture and privileged interference are denied by default',
        () {
      const policy = NovaFrgtSecurityPolicy();
      expect(policy.permitsExternalCapture, isFalse);
      expect(policy.allowProcessInjection, isFalse);
      expect(policy.allowAntiCheatInterference, isFalse);
      expect(policy.allowPrivilegeEscalation, isFalse);
      expect(policy.allowCredentialCollection, isFalse);
    });

    test('registry refuses to select unavailable native backends', () {
      final registry = NovaFrgtBackendRegistry(
        platform: NovaFrgtPlatform.windows,
        backends: <NovaFrgtBackend>[_UnavailableTestBackend()],
      );
      expect(() => registry.activeBackend, throwsStateError);
    });
  });
}

class _UnavailableTestBackend implements NovaFrgtBackend {
  @override
  String get id => 'UNAVAILABLE_GPU_BACKEND';
  @override
  int get priority => 100;
  @override
  bool isAvailable(NovaFrgtPlatform platform) => false;
  @override
  NovaFrgtBackendCapabilities get capabilities =>
      const NovaFrgtBackendCapabilities(
        frameInterpolation: true,
        gpuAcceleration: true,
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
  }) => throw UnimplementedError();
}

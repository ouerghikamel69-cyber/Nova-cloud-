import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/engine/nova_frgt_core.dart';

void main() {
  group('NovaFrgtCore', () {
    test('routes NOVA-owned frame buffers through the reference backend', () {
      final core = NovaFrgtCore();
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

    test('blocks processing when FRGT is disabled', () {
      final core = NovaFrgtCore()..setEnabled(false);
      final frame = Uint8List(4);
      expect(
        () => core.generateFrame(
          previousFrame: frame,
          currentFrame: frame,
          width: 1,
          height: 1,
        ),
        throwsStateError,
      );
    });

    test('rejects unsafe frame dimensions before allocation', () {
      final policy = const NovaFrgtSecurityPolicy();
      expect(
        () => policy.validateFrameInput(
          width: NovaFrgtCore.maxFramePixels + 1,
          height: 1,
          previousFrame: Uint8List(0),
          currentFrame: Uint8List(0),
          maxPixels: NovaFrgtCore.maxFramePixels,
        ),
        throwsArgumentError,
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
  });
}

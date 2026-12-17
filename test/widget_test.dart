import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/engine/nova_smart_engine.dart';

void main() {
  group('NOVA Smart Engine policy', () {
    test('limits load on a low-memory device', () {
      final result = NovaSmartEngine.recommend(
        device: {'ramGb': 3, 'availableRamGb': 0.5, 'thermalStatus': 0},
        profile: 'تلقائي',
        requestedFps: 120,
        requestedScale: 1.0,
        autoResolution: true,
        framePacing: true,
      );

      expect(result['targetFps'], lessThanOrEqualTo(45));
      expect(result['renderScale'], lessThanOrEqualTo(0.75));
      expect(result['reason'], contains('الذاكرة'));
    });

    test('reduces workload under critical thermal status', () {
      final result = NovaSmartEngine.recommend(
        device: {'ramGb': 8, 'availableRamGb': 4, 'thermalStatus': 4},
        profile: 'تلقائي',
        requestedFps: 120,
        requestedScale: 1.0,
        autoResolution: true,
        framePacing: true,
      );

      expect(result['targetFps'], lessThanOrEqualTo(45));
      expect(result['renderScale'], lessThanOrEqualTo(0.7));
      expect(result['reason'], contains('حرارة حرجة'));
    });

    test('clamps requested values to supported policy bounds', () {
      final result = NovaSmartEngine.recommend(
        device: {'ramGb': 8, 'availableRamGb': 4, 'thermalStatus': 0},
        profile: 'تلقائي',
        requestedFps: 240,
        requestedScale: 1.5,
        autoResolution: true,
        framePacing: false,
      );

      expect(result['targetFps'], 120);
      expect(result['renderScale'], 1.0);
      expect(result['framePacingRequested'], isFalse);
    });

    test('does not claim unsupported frame generation or ray tracing', () {
      final result = NovaSmartEngine.recommend(
        device: {},
        profile: 'تلقائي',
        requestedFps: 60,
        requestedScale: 1.0,
        autoResolution: true,
        framePacing: true,
      );

      expect(result['frameGeneration'], contains('غير متاح'));
      expect(result['rayTracing'], contains('يتطلب'));
      expect(result['scope'], 'NOVA-owned runtime only');
    });
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/engine/nova_uhd_reconstruction.dart';

void main() {
  test('upscales RGBA input to exactly 2x dimensions', () {
    final input = Uint8List.fromList(<int>[
      255, 0, 0, 255, 0, 255, 0, 255,
      0, 0, 255, 255, 255, 255, 255, 255,
    ]);
    final result = const NovaUhdReconstruction().upscale2x(
      input: input, width: 2, height: 2,
    );
    expect(result.width, 4);
    expect(result.height, 4);
    expect(result.frame.length, 4 * 4 * 4);
    expect(result.backend, 'NOVA_CPU_BILINEAR_SAFE_FALLBACK');
    expect(result.isAi, isFalse);
    expect(result.frame.every((v) => v >= 0 && v <= 255), isTrue);
  });

  test('rejects incorrect input buffer sizes', () {
    expect(
      () => const NovaUhdReconstruction().upscale2x(
        input: Uint8List(4), width: 2, height: 2,
      ),
      throwsArgumentError,
    );
  });

  test('rejects unsafe output dimensions', () {
    expect(
      () => const NovaUhdReconstruction().upscale2x(
        input: Uint8List(4), width: 4097, height: 1025,
      ),
      throwsArgumentError,
    );
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/engine/nova_frgt_core.dart';

void main() {
  group('NovaFrgtCore input contract', () {
    final frame = Uint8List(4 * 4 * 4);

    test('rejects search radius above bounded CPU budget', () {
      expect(
        () => NovaFrgtCore().generateFrame(
          previousFrame: frame, currentFrame: frame,
          width: 4, height: 4,
          searchRadius: NovaFrgtCore.maxSearchRadius + 1,
        ),
        throwsArgumentError,
      );
    });

    test('rejects block size outside supported range', () {
      expect(
        () => NovaFrgtCore().generateFrame(
          previousFrame: frame, currentFrame: frame,
          width: 4, height: 4,
          blockSize: NovaFrgtCore.maxBlockSize + 1,
        ),
        throwsArgumentError,
      );
    });

    test('rejects mismatched RGBA buffer lengths', () {
      expect(
        () => NovaFrgtCore().generateFrame(
          previousFrame: Uint8List(3), currentFrame: frame,
          width: 4, height: 4,
        ),
        throwsArgumentError,
      );
    });
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/engine/nova_frgt_contracts.dart';

void main() {
  group('NovaFrgtFrameContract', () {
    test('accepts a valid RGBA8 frame pair', () {
      const contract = NovaFrgtFrameContract(width: 16, height: 8);
      final frame = Uint8List(16 * 8 * 4);
      contract.validatePair(
        previousFrame: frame,
        currentFrame: frame,
        maxPixels: 1024,
      );
      expect(contract.expectedByteLength(maxPixels: 1024), 512);
    });

    test('rejects zero and negative dimensions with stable error codes', () {
      for (final dimensions in <(int, int)>[(0, 1), (1, 0), (-1, 2)]) {
        expect(
          () => NovaFrgtFrameContract(
            width: dimensions.$1,
            height: dimensions.$2,
          ).expectedByteLength(maxPixels: 100),
          throwsA(
            isA<NovaFrgtException>().having(
              (error) => error.code,
              'code',
              NovaFrgtErrorCode.invalidDimensions,
            ),
          ),
        );
      }
    });

    test('rejects pixel-budget overflow before byte-length calculation', () {
      expect(
        () => const NovaFrgtFrameContract(width: 101, height: 10)
            .expectedByteLength(maxPixels: 1000),
        throwsA(
          isA<NovaFrgtException>().having(
            (error) => error.code,
            'code',
            NovaFrgtErrorCode.frameTooLarge,
          ),
        ),
      );
    });

    test('rejects mismatched input buffer lengths', () {
      expect(
        () => const NovaFrgtFrameContract(width: 2, height: 2).validatePair(
          previousFrame: Uint8List(16),
          currentFrame: Uint8List(15),
          maxPixels: 4,
        ),
        throwsA(
          isA<NovaFrgtException>().having(
            (error) => error.code,
            'code',
            NovaFrgtErrorCode.bufferLengthMismatch,
          ),
        ),
      );
    });

    test('rejects NaN and infinities in floating point parameters', () {
      for (final value in <double>[double.nan, double.infinity, double.negativeInfinity]) {
        expect(
          () => validateFiniteParameters({'scale': value}),
          throwsA(
            isA<NovaFrgtException>().having(
              (error) => error.code,
              'code',
              NovaFrgtErrorCode.nonFiniteValue,
            ),
          ),
        );
      }
      expect(() => validateFiniteParameters({'scale': 1.25}), returnsNormally);
    });
  });
}

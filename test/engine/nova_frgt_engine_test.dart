import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nova_cloud/engine/nova_frgt_engine.dart';

void main() {
  test('generates an RGBA midpoint frame and motion field', () {
    const width = 16;
    const height = 16;
    final a = Uint8List(width * height * 4);
    final b = Uint8List(width * height * 4);
    for (var i = 0; i < width * height; i++) {
      a[i * 4] = 20;
      a[i * 4 + 1] = 40;
      a[i * 4 + 2] = 60;
      a[i * 4 + 3] = 255;
      b[i * 4] = 100;
      b[i * 4 + 1] = 120;
      b[i * 4 + 2] = 140;
      b[i * 4 + 3] = 255;
    }

    final result = const NovaFrgtEngine().generateMidpoint(
      frameA: a, frameB: b, width: width, height: height,
      blockSize: 8, searchRadius: 2,
    );

    expect(result.frame.length, width * height * 4);
    expect(result.frame[0], 60);
    expect(result.frame[1], 80);
    expect(result.frame[2], 100);
    expect(result.frame[3], 255);
    expect(result.motionVectors, hasLength(4));
    expect(result.generatedFrames, 1);
    expect(result.backend, 'NOVA_CPU_BLOCK_MATCHING_REFERENCE');
    expect(result.processingTime, isA<Duration>());
  });

  test('handles dimensions that are not multiples of the block size', () {
    const width = 13;
    const height = 11;
    final a = Uint8List(width * height * 4);
    final b = Uint8List(width * height * 4);
    for (var i = 0; i < width * height; i++) {
      a[i * 4] = 30;
      a[i * 4 + 1] = 60;
      a[i * 4 + 2] = 90;
      a[i * 4 + 3] = 0;
      b[i * 4] = 50;
      b[i * 4 + 1] = 80;
      b[i * 4 + 2] = 110;
      b[i * 4 + 3] = 0;
    }

    final result = const NovaFrgtEngine().generateMidpoint(
      frameA: a,
      frameB: b,
      width: width,
      height: height,
      blockSize: 8,
      searchRadius: 1,
    );

    expect(result.frame, hasLength(width * height * 4));
    expect(result.motionVectors, hasLength(4));
    expect(result.frame[0], 40);
    expect(result.frame[1], 70);
    expect(result.frame[2], 100);
    expect(result.frame[3], 255);
    expect(result.frame[(width * height - 1) * 4 + 3], 255);
  });

  test('rejects mismatched frame buffers', () {
    expect(
      () => const NovaFrgtEngine().generateMidpoint(
        frameA: Uint8List(4), frameB: Uint8List(8),
        width: 1, height: 1,
      ),
      throwsArgumentError,
    );
  });

  test('rejects invalid dimensions and search parameters', () {
    const engine = NovaFrgtEngine();
    final frame = Uint8List(4);

    expect(
      () => engine.generateMidpoint(
        frameA: frame, frameB: frame, width: 0, height: 1,
      ),
      throwsArgumentError,
    );
    expect(
      () => engine.generateMidpoint(
        frameA: frame, frameB: frame, width: 1, height: 1, blockSize: 1,
      ),
      throwsArgumentError,
    );
    expect(
      () => engine.generateMidpoint(
        frameA: frame, frameB: frame, width: 1, height: 1, searchRadius: -1,
      ),
      throwsArgumentError,
    );
  });
}

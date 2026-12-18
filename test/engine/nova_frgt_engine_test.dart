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

  test('detects a hard scene cut and uses zero-motion crossfade', () {
    const width = 8;
    const height = 8;
    final a = Uint8List(width * height * 4);
    final b = Uint8List(width * height * 4);
    for (var i = 0; i < width * height; i++) {
      a[i * 4] = 0;
      a[i * 4 + 1] = 0;
      a[i * 4 + 2] = 0;
      a[i * 4 + 3] = 255;
      b[i * 4] = 255;
      b[i * 4 + 1] = 255;
      b[i * 4 + 2] = 255;
      b[i * 4 + 3] = 255;
    }

    final result = const NovaFrgtEngine().generateMidpoint(
      frameA: a, frameB: b, width: width, height: height,
    );

    expect(result.isSceneCut, isTrue);
    expect(result.sceneChangeScore, 1);
    expect(result.motionVectors.every((v) => v.dx == 0 && v.dy == 0), isTrue);
    expect(result.frame[0], 128);
    expect(result.frame[3], 255);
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

  test('rejects frames above the configured CPU pixel budget', () {
    const engine = NovaFrgtEngine();
    final frame = Uint8List(4);
    expect(
      () => engine.generateMidpoint(
        frameA: frame,
        frameB: frame,
        width: 1,
        height: 1,
        maxPixels: 0,
      ),
      throwsArgumentError,
    );
    expect(
      () => engine.generateMidpoint(
        frameA: frame,
        frameB: frame,
        width: 2,
        height: 2,
        maxPixels: 3,
      ),
      throwsArgumentError,
    );
  });

  test('bounds CPU motion-search parameters', () {
    const engine = NovaFrgtEngine();
    final frame = Uint8List(4);
    expect(
      () => engine.generateMidpoint(
        frameA: frame, frameB: frame, width: 1, height: 1,
        searchRadius: 33,
      ),
      throwsArgumentError,
    );
    expect(
      () => engine.generateMidpoint(
        frameA: frame, frameB: frame, width: 1, height: 1,
        blockSize: 129,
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

  test('reports confident zero motion for an unchanged frame', () {
    const width = 16;
    const height = 16;
    final frame = Uint8List(width * height * 4);
    for (var i = 0; i < width * height; i++) {
      frame[i * 4] = 80;
      frame[i * 4 + 1] = 120;
      frame[i * 4 + 2] = 160;
      frame[i * 4 + 3] = 255;
    }

    final result = const NovaFrgtEngine().generateMidpoint(
      frameA: frame,
      frameB: Uint8List.fromList(frame),
      width: width,
      height: height,
      blockSize: 8,
      searchRadius: 2,
    );

    expect(result.isSceneCut, isFalse);
    expect(result.motionVectors, hasLength(4));
    expect(result.motionVectors.every((v) =>
      v.dx == 0 && v.dy == 0 && v.confidence >= 0.99 &&
      v.consistencyError == 0
    ), isTrue);
  });

  test('tracks a translated textured block with bidirectional matching', () {
    const width = 16;
    const height = 16;
    final a = Uint8List(width * height * 4);
    final b = Uint8List(width * height * 4);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final value = ((x * 37 + y * 53 + x * y * 11) % 251) + 1;
        final i = (y * width + x) * 4;
        a[i] = value;
        a[i + 1] = (value * 3) % 256;
        a[i + 2] = (value * 7) % 256;
        a[i + 3] = 255;
      }
    }
    // Shift the complete image one pixel to the right; edge pixels are clamped.
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final sx = (x - 1).clamp(0, width - 1);
        final from = (y * width + sx) * 4;
        final to = (y * width + x) * 4;
        b[to] = a[from];
        b[to + 1] = a[from + 1];
        b[to + 2] = a[from + 2];
        b[to + 3] = 255;
      }
    }

    final result = const NovaFrgtEngine().generateMidpoint(
      frameA: a,
      frameB: b,
      width: width,
      height: height,
      blockSize: 8,
      searchRadius: 2,
    );

    final firstBlock = result.motionVectors.first;
    expect(firstBlock.dx, 1);
    expect(firstBlock.dy, 0);
    expect(firstBlock.confidence, greaterThan(0.75));
    expect(firstBlock.consistencyError, 0);
  });

  test('keeps motion confidence in the normalized range', () {
    const width = 13;
    const height = 11;
    final a = Uint8List(width * height * 4);
    final b = Uint8List(width * height * 4);
    for (var i = 0; i < width * height; i++) {
      a[i * 4] = (i * 17) % 256;
      a[i * 4 + 1] = (i * 29) % 256;
      a[i * 4 + 2] = (i * 7) % 256;
      a[i * 4 + 3] = 255;
      b[i * 4] = (i * 19) % 256;
      b[i * 4 + 1] = (i * 31) % 256;
      b[i * 4 + 2] = (i * 11) % 256;
      b[i * 4 + 3] = 255;
    }

    final result = const NovaFrgtEngine().generateMidpoint(
      frameA: a, frameB: b, width: width, height: height,
      blockSize: 8, searchRadius: 2,
    );

    expect(result.motionVectors.every((v) =>
      v.confidence >= 0 && v.confidence <= 1 &&
      v.consistencyError >= 0
    ), isTrue);
  });

  group('NovaFrgtMetrics', () {
    test('keeps native, generated and actually displayed counts independent', () {
      final metrics = NovaFrgtMetrics();
      const elapsed = Duration(seconds: 2);
      for (var i = 0; i < 60; i++) {
        metrics.recordNativeFrame(elapsed);
      }
      for (var i = 0; i < 30; i++) {
        metrics.recordGeneratedFrame(
          elapsed, const Duration(milliseconds: 4),
        );
      }
      for (var i = 0; i < 75; i++) {
        metrics.recordDisplayedFrame(elapsed);
      }

      final result = metrics.snapshot();
      expect(result['native_fps'], 30);
      expect(result['generated_fps'], 15);
      expect(result['displayed_fps'], 37.5);
      expect(result['avg_generation_ms'], 4);
      expect(result['last_generation_ms'], 4);
    });

    test('rejects negative or non-monotonic elapsed time', () {
      final metrics = NovaFrgtMetrics();
      metrics.recordNativeFrame(const Duration(seconds: 2));
      expect(
        () => metrics.recordDisplayedFrame(const Duration(seconds: 1)),
        throwsArgumentError,
      );
      expect(
        () => metrics.recordNativeFrame(const Duration(seconds: -1)),
        throwsArgumentError,
      );
    });

    test('reset clears counters and timings', () {
      final metrics = NovaFrgtMetrics();
      metrics.recordNativeFrame(const Duration(seconds: 1));
      metrics.recordGeneratedFrame(
        const Duration(seconds: 1), const Duration(milliseconds: 5),
      );
      metrics.recordDisplayedFrame(const Duration(seconds: 1));
      metrics.reset();

      expect(metrics.nativeFrames, 0);
      expect(metrics.generatedFrames, 0);
      expect(metrics.displayedFrames, 0);
      expect(metrics.snapshot()['avg_generation_ms'], 0);
    });
  });
}

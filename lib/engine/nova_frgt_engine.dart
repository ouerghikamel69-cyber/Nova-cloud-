import 'dart:typed_data';

/// NOVA FRGT's first proprietary software reference implementation.
///
/// This performs block-matching motion estimation and creates a midpoint RGBA
/// frame. It is a real frame-interpolation algorithm for frames supplied by a
/// NOVA-owned renderer. It is not yet a real-time GPU/game-capture integration.
class NovaFrgtEngine {
  const NovaFrgtEngine();

  NovaFrgtResult generateMidpoint({
    required Uint8List frameA,
    required Uint8List frameB,
    required int width,
    required int height,
    int blockSize = 8,
    int searchRadius = 4,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Frame dimensions must be positive.');
    }
    if (blockSize < 2 || searchRadius < 0) {
      throw ArgumentError('Invalid block size or search radius.');
    }
    final expected = width * height * 4;
    if (frameA.length != expected || frameB.length != expected) {
      throw ArgumentError('Both frames must be width × height RGBA buffers.');
    }

    final watch = Stopwatch()..start();
    final vectors = <NovaFrgtMotionVector>[];
    final columns = (width + blockSize - 1) ~/ blockSize;
    final rows = (height + blockSize - 1) ~/ blockSize;

    for (var by = 0; by < rows; by++) {
      for (var bx = 0; bx < columns; bx++) {
        final x0 = bx * blockSize;
        final y0 = by * blockSize;
        final x1 = (x0 + blockSize).clamp(0, width).toInt();
        final y1 = (y0 + blockSize).clamp(0, height).toInt();
        var bestDx = 0;
        var bestDy = 0;
        var bestSad = 0x7fffffff;

        for (var dy = -searchRadius; dy <= searchRadius; dy++) {
          for (var dx = -searchRadius; dx <= searchRadius; dx++) {
            if (x0 + dx < 0 || y0 + dy < 0 ||
                x1 + dx > width || y1 + dy > height) {
              continue;
            }
            var sad = 0;
            for (var y = y0; y < y1; y += 2) {
              for (var x = x0; x < x1; x += 2) {
                final a = _luma(frameA, width, x, y);
                final b = _luma(frameB, width, x + dx, y + dy);
                sad += (a - b).abs();
              }
            }
            if (sad < bestSad) {
              bestSad = sad;
              bestDx = dx;
              bestDy = dy;
            }
          }
        }
        vectors.add(NovaFrgtMotionVector(
          x: x0, y: y0, width: x1 - x0, height: y1 - y0,
          dx: bestDx, dy: bestDy, sad: bestSad,
        ));
      }
    }

    final output = Uint8List(expected);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final vector = vectors[(y ~/ blockSize) * columns + (x ~/ blockSize)];
        final halfDx = vector.dx * 0.5;
        final halfDy = vector.dy * 0.5;
        final fromA = _sample(frameA, width, height, x - halfDx, y - halfDy);
        final fromB = _sample(frameB, width, height, x + halfDx, y + halfDy);
        final offset = (y * width + x) * 4;
        for (var channel = 0; channel < 3; channel++) {
          output[offset + channel] =
              ((fromA[channel] + fromB[channel]) * 0.5).round().clamp(0, 255).toInt();
        }
        output[offset + 3] = 255;
      }
    }

    watch.stop();
    return NovaFrgtResult(
      frame: output,
      width: width,
      height: height,
      motionVectors: List.unmodifiable(vectors),
      processingTime: watch.elapsed,
      generatedFrames: 1,
      backend: 'NOVA_CPU_BLOCK_MATCHING_REFERENCE',
    );
  }

  static int _luma(Uint8List frame, int width, int x, int y) {
    final i = (y * width + x) * 4;
    return (frame[i] * 77 + frame[i + 1] * 150 + frame[i + 2] * 29) >> 8;
  }

  static List<double> _sample(
    Uint8List frame, int width, int height, double x, double y,
  ) {
    final cx = x.clamp(0.0, (width - 1).toDouble());
    final cy = y.clamp(0.0, (height - 1).toDouble());
    final x0 = cx.floor();
    final y0 = cy.floor();
    final x1 = (x0 + 1).clamp(0, width - 1);
    final y1 = (y0 + 1).clamp(0, height - 1);
    final fx = cx - x0;
    final fy = cy - y0;
    final result = <double>[0, 0, 0];
    for (var c = 0; c < 3; c++) {
      final p00 = frame[(y0 * width + x0) * 4 + c].toDouble();
      final p10 = frame[(y0 * width + x1) * 4 + c].toDouble();
      final p01 = frame[(y1 * width + x0) * 4 + c].toDouble();
      final p11 = frame[(y1 * width + x1) * 4 + c].toDouble();
      final top = p00 + (p10 - p00) * fx;
      final bottom = p01 + (p11 - p01) * fx;
      result[c] = (top + (bottom - top) * fy).toDouble();
    }
    return result;
  }
}

class NovaFrgtMotionVector {
  const NovaFrgtMotionVector({
    required this.x, required this.y, required this.width,
    required this.height, required this.dx, required this.dy,
    required this.sad,
  });
  final int x, y, width, height, dx, dy, sad;
}

class NovaFrgtResult {
  const NovaFrgtResult({
    required this.frame, required this.width, required this.height,
    required this.motionVectors, required this.processingTime,
    required this.generatedFrames, required this.backend,
  });
  final Uint8List frame;
  final int width, height;
  final List<NovaFrgtMotionVector> motionVectors;
  final Duration processingTime;
  final int generatedFrames;
  final String backend;
}

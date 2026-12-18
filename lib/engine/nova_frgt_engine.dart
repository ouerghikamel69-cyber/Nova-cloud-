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
    int maxPixels = 8388608,
  }) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Frame dimensions must be positive.');
    }
    if (maxPixels <= 0 || width > maxPixels ~/ height) {
      throw ArgumentError.value(
        '$width x $height',
        'frameDimensions',
        'Frame exceeds the configured $maxPixels-pixel CPU reference budget.',
      );
    }
    if (blockSize < 2 || blockSize > 128 ||
        searchRadius < 0 || searchRadius > 32) {
      throw ArgumentError(
        'blockSize must be 2..128 and searchRadius must be 0..32.',
      );
    }
    final expected = width * height * 4;
    if (frameA.length != expected || frameB.length != expected) {
      throw ArgumentError('Both frames must be width × height RGBA buffers.');
    }

    final watch = Stopwatch()..start();
    // Detect hard cuts before block matching. Motion vectors across unrelated
    // scenes are meaningless, so a cut uses a clean temporal crossfade.
    final sceneChangeScore = _sceneChangeScore(frameA, frameB, width, height);
    final isSceneCut = sceneChangeScore >= 0.28;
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
        var bestSad = 0;
        var confidence = 0.0;
        var consistencyError = 0;

        if (!isSceneCut) {
          final forward = _findBestMatch(
            source: frameA, target: frameB, width: width, height: height,
            x0: x0, y0: y0, x1: x1, y1: y1,
            searchRadius: searchRadius,
          );
          // Reverse matching must start at the forward-displaced block.
          // Matching the same undisplaced coordinates would compare unrelated
          // pixels and incorrectly reject genuine object motion.
          final backward = _findBestMatch(
            source: frameB, target: frameA, width: width, height: height,
            x0: x0 + forward.dx, y0: y0 + forward.dy,
            x1: x1 + forward.dx, y1: y1 + forward.dy,
            searchRadius: searchRadius,
          );
          bestDx = forward.dx;
          bestDy = forward.dy;
          bestSad = forward.sad;
          consistencyError =
              (forward.dx + backward.dx).abs() +
              (forward.dy + backward.dy).abs();
          final samples = (((x1 - x0) + 1) ~/ 2) *
              (((y1 - y0) + 1) ~/ 2);
          final meanSad = bestSad / samples.clamp(1, 0x7fffffff);
          // Forward/backward disagreement is an L1 distance. Its maximum
          // within the configured square search window is 4 * radius.
          final maxConsistencyError =
              (4 * searchRadius).clamp(1, 0x7fffffff);
          final motionConfidence =
              (1.0 - consistencyError / maxConsistencyError)
                  .clamp(0.0, 1.0);
          final imageConfidence = (1.0 - meanSad / 255.0)
              .clamp(0.0, 1.0);
          confidence = motionConfidence * imageConfidence;
          // Unreliable vectors are not used for warping; temporal blending is
          // a safer fallback around occlusions and ambiguous repeated textures.
          if (confidence < 0.25) {
            bestDx = 0;
            bestDy = 0;
          }
        }
        vectors.add(NovaFrgtMotionVector(
          x: x0, y: y0, width: x1 - x0, height: y1 - y0,
          dx: bestDx, dy: bestDy, sad: bestSad,
          confidence: confidence,
          consistencyError: consistencyError.toDouble(),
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
      sceneChangeScore: sceneChangeScore,
      isSceneCut: isSceneCut,
    );
  }

  static _NovaFrgtMatch _findBestMatch({
    required Uint8List source,
    required Uint8List target,
    required int width,
    required int height,
    required int x0,
    required int y0,
    required int x1,
    required int y1,
    required int searchRadius,
  }) {
    var bestDx = 0;
    var bestDy = 0;
    var bestSad = 0x7fffffff;
    var bestMotionMagnitude = 0x7fffffff;
    for (var dy = -searchRadius; dy <= searchRadius; dy++) {
      for (var dx = -searchRadius; dx <= searchRadius; dx++) {
        if (x0 + dx < 0 || y0 + dy < 0 ||
            x1 + dx > width || y1 + dy > height) {
          continue;
        }
        var sad = 0;
        var valid = true;
        for (var y = y0; y < y1; y += 2) {
          final targetY = y + dy;
          if (targetY < 0 || targetY >= height) { valid = false; break; }
          for (var x = x0; x < x1; x += 2) {
            final targetX = x + dx;
            if (targetX < 0 || targetX >= width) { valid = false; break; }
            final a = _luma(source, width, x, y);
            final b = _luma(target, width, targetX, targetY);
            sad += (a - b).abs();
          }
          if (!valid) break;
        }
        final motionMagnitude = dx.abs() + dy.abs();
        if (valid && (sad < bestSad ||
            (sad == bestSad && motionMagnitude < bestMotionMagnitude))) {
          bestSad = sad;
          bestMotionMagnitude = motionMagnitude;
          bestDx = dx;
          bestDy = dy;
        }
      }
    }
    return _NovaFrgtMatch(
      dx: bestDx, dy: bestDy,
      sad: bestSad == 0x7fffffff ? 0 : bestSad,
    );
  }

  static double _sceneChangeScore(
    Uint8List a, Uint8List b, int width, int height,
  ) {
    var total = 0;
    var samples = 0;
    // A 4-pixel grid keeps this diagnostic inexpensive on the CPU reference.
    for (var y = 0; y < height; y += 4) {
      for (var x = 0; x < width; x += 4) {
        total += (_luma(a, width, x, y) - _luma(b, width, x, y)).abs();
        samples++;
      }
    }
    return samples == 0 ? 0 : total / (samples * 255.0);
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
    this.confidence = 1.0,
    this.consistencyError = 0,
  });
  final int x, y, width, height, dx, dy, sad;
  /// 0..1 confidence from bidirectional motion consistency and photometric fit.
  final double confidence;
  /// Forward/backward displacement disagreement, in pixels (L1 norm); lower is better.
  final double consistencyError;
}

class NovaFrgtResult {
  const NovaFrgtResult({
    required this.frame, required this.width, required this.height,
    required this.motionVectors, required this.processingTime,
    required this.generatedFrames, required this.backend,
    this.sceneChangeScore = 0,
    this.isSceneCut = false,
  });
  final Uint8List frame;
  final int width, height;
  final List<NovaFrgtMotionVector> motionVectors;
  final Duration processingTime;
  final int generatedFrames;
  final String backend;
  /// Normalized sampled luminance difference between input frames (0..1).
  final double sceneChangeScore;
  /// True when interpolation fell back to a temporal crossfade for a hard cut.
  final bool isSceneCut;

  /// Mean confidence across the block motion field, normalized to 0..1.
  double get averageMotionConfidence {
    if (motionVectors.isEmpty) return 0;
    return motionVectors.fold<double>(
          0, (sum, vector) => sum + vector.confidence,
        ) /
        motionVectors.length;
  }

  /// Number of blocks that used the conservative no-warp fallback.
  int get lowConfidenceBlocks =>
      motionVectors.where((vector) => vector.confidence < 0.25).length;
}


/// Independent FRGT counters. The renderer must report actual presentation
/// events; this class never infers displayed FPS from native + generated FPS.
class NovaFrgtMetrics {
  Duration _lastElapsed = Duration.zero;
  int nativeFrames = 0;
  int generatedFrames = 0;
  int displayedFrames = 0;
  double _generationMsTotal = 0;
  double lastGenerationMs = 0;

  void recordNativeFrame(Duration elapsed) {
    _acceptElapsed(elapsed);
    nativeFrames++;
  }

  void recordGeneratedFrame(Duration elapsed, Duration processingTime) {
    _acceptElapsed(elapsed);
    if (processingTime.isNegative) {
      throw ArgumentError.value(processingTime, 'processingTime');
    }
    generatedFrames++;
    lastGenerationMs = processingTime.inMicroseconds / 1000.0;
    _generationMsTotal += lastGenerationMs;
  }

  /// Call only when a frame was actually submitted/presented by the renderer.
  void recordDisplayedFrame(Duration elapsed) {
    _acceptElapsed(elapsed);
    displayedFrames++;
  }

  Map<String, double> snapshot() {
    final seconds = _lastElapsed.inMicroseconds / 1000000.0;
    final avgGenerationMs =
        generatedFrames == 0 ? 0.0 : _generationMsTotal / generatedFrames;
    if (seconds <= 0) {
      return <String, double>{
        'native_fps': 0,
        'generated_fps': 0,
        'displayed_fps': 0,
        'avg_generation_ms': avgGenerationMs,
        'last_generation_ms': lastGenerationMs,
      };
    }
    return <String, double>{
      'native_fps': nativeFrames / seconds,
      'generated_fps': generatedFrames / seconds,
      'displayed_fps': displayedFrames / seconds,
      'avg_generation_ms': avgGenerationMs,
      'last_generation_ms': lastGenerationMs,
    };
  }

  void reset() {
    _lastElapsed = Duration.zero;
    nativeFrames = 0;
    generatedFrames = 0;
    displayedFrames = 0;
    _generationMsTotal = 0;
    lastGenerationMs = 0;
  }

  void _acceptElapsed(Duration elapsed) {
    if (elapsed.isNegative || elapsed < _lastElapsed) {
      throw ArgumentError.value(
        elapsed, 'elapsed', 'Elapsed time must be non-negative and monotonic.',
      );
    }
    _lastElapsed = elapsed;
  }
}


class _NovaFrgtMatch {
  const _NovaFrgtMatch({
    required this.dx, required this.dy, required this.sad,
  });
  final int dx;
  final int dy;
  final int sad;
}

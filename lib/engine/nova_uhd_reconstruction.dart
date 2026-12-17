import 'dart:typed_data';

/// Safe 2x UHD reconstruction fallback for NOVA-owned RGBA frames.
///
/// This is deterministic edge-aware resampling, NOT an AI model. The learned
/// GPU path lives in native/frgt/shaders/ai_uhd_upscale.comp and must remain
/// disabled until validated trained weights and a native runtime are supplied.
class NovaUhdReconstruction {
  const NovaUhdReconstruction();

  static const int maxOutputPixels = 16 * 1024 * 1024;

  NovaUhdResult upscale2x({
    required Uint8List input,
    required int width,
    required int height,
  }) {
    if (width <= 0 || height <= 0 ||
        width > maxOutputPixels ~/ 4 ~/ height) {
      throw ArgumentError('Input dimensions exceed the safe 2x UHD limit.');
    }
    if (input.length != width * height * 4) {
      throw ArgumentError('Input must be a tightly packed RGBA frame.');
    }
    final outWidth = width * 2;
    final outHeight = height * 2;
    final output = Uint8List(outWidth * outHeight * 4);
    final watch = Stopwatch()..start();

    int channel(int x, int y, int c) =>
        input[(y.clamp(0, height - 1).toInt() * width +
            x.clamp(0, width - 1).toInt()) * 4 + c];

    for (var y = 0; y < outHeight; y++) {
      final sy = (y + 0.5) * 0.5 - 0.5;
      final y0 = sy.floor();
      final fy = sy - y0;
      for (var x = 0; x < outWidth; x++) {
        final sx = (x + 0.5) * 0.5 - 0.5;
        final x0 = sx.floor();
        final fx = sx - x0;
        final dst = (y * outWidth + x) * 4;
        for (var c = 0; c < 3; c++) {
          final p00 = channel(x0, y0, c).toDouble();
          final p10 = channel(x0 + 1, y0, c).toDouble();
          final p01 = channel(x0, y0 + 1, c).toDouble();
          final p11 = channel(x0 + 1, y0 + 1, c).toDouble();
          final top = p00 + (p10 - p00) * fx;
          final bottom = p01 + (p11 - p01) * fx;
          output[dst + c] =
              (top + (bottom - top) * fy).round().clamp(0, 255).toInt();
        }
        output[dst + 3] = 255;
      }
    }
    watch.stop();
    return NovaUhdResult(
      frame: output,
      width: outWidth,
      height: outHeight,
      processingTime: watch.elapsed,
      backend: 'NOVA_CPU_BILINEAR_SAFE_FALLBACK',
      isAi: false,
    );
  }
}

class NovaUhdResult {
  const NovaUhdResult({
    required this.frame,
    required this.width,
    required this.height,
    required this.processingTime,
    required this.backend,
    required this.isAi,
  });

  final Uint8List frame;
  final int width;
  final int height;
  final Duration processingTime;
  final String backend;
  /// Always false for the deterministic CPU fallback.
  final bool isAi;
}

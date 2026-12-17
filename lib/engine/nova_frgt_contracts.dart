/// Stable input/output validation contracts for NOVA FRGT.
library;

import 'dart:typed_data';

enum NovaFrgtErrorCode {
  disabled,
  invalidDimensions,
  frameTooLarge,
  bufferLengthMismatch,
  unsupportedPixelFormat,
  invalidParameter,
  nonFiniteValue,
  backendUnavailable,
}

enum NovaFrgtPixelFormat { rgba8 }

class NovaFrgtException implements Exception {
  const NovaFrgtException(this.code, this.message);

  final NovaFrgtErrorCode code;
  final String message;

  @override
  String toString() => 'NovaFrgtException(${code.name}): $message';
}

/// Explicit contract for a pair of same-sized, tightly packed input frames.
class NovaFrgtFrameContract {
  const NovaFrgtFrameContract({
    required this.width,
    required this.height,
    this.format = NovaFrgtPixelFormat.rgba8,
  });

  final int width;
  final int height;
  final NovaFrgtPixelFormat format;

  static const int bytesPerPixel = 4;

  int expectedByteLength({required int maxPixels}) {
    if (width <= 0 || height <= 0) {
      throw const NovaFrgtException(
        NovaFrgtErrorCode.invalidDimensions,
        'Frame width and height must both be positive.',
      );
    }
    if (maxPixels <= 0 || width > maxPixels ~/ height) {
      throw const NovaFrgtException(
        NovaFrgtErrorCode.frameTooLarge,
        'Frame exceeds the configured pixel budget.',
      );
    }
    if (format != NovaFrgtPixelFormat.rgba8) {
      throw const NovaFrgtException(
        NovaFrgtErrorCode.unsupportedPixelFormat,
        'Only tightly packed RGBA8 frames are currently supported.',
      );
    }
    // The pixel budget check above bounds this multiplication.
    return width * height * bytesPerPixel;
  }

  void validatePair({
    required Uint8List previousFrame,
    required Uint8List currentFrame,
    required int maxPixels,
  }) {
    final expected = expectedByteLength(maxPixels: maxPixels);
    if (previousFrame.length != expected || currentFrame.length != expected) {
      throw NovaFrgtException(
        NovaFrgtErrorCode.bufferLengthMismatch,
        'Both frame buffers must contain exactly $expected RGBA8 bytes.',
      );
    }
  }
}

/// Validates floating-point parameters before they reach native/GPU code.
void validateFiniteParameters(Map<String, double> values) {
  for (final entry in values.entries) {
    if (!entry.value.isFinite) {
      throw NovaFrgtException(
        NovaFrgtErrorCode.nonFiniteValue,
        'Parameter "${entry.key}" must be finite.',
      );
    }
  }
}

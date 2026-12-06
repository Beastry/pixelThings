import 'package:flutter/material.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

/// Result of fitting an image onto the app pixel grid and palette.
class PixelizeResult {
  final int width;
  final int height;
  final List<Color> pixels;
  final List<String> notes;

  const PixelizeResult({
    required this.width,
    required this.height,
    required this.pixels,
    required this.notes,
  });
}

/// Local pixelizer. No network and no extra image package.
///
/// Samples the source with a box filter (so anti-aliased edges collapse),
/// pulls down images that are too bright for an LCD, then snaps every
/// pixel to [PixelPalette].
class ImagePixelizer {
  static PixelizeResult pixelizeRgba({
    required List<int> rgba,
    required int sourceWidth,
    required int sourceHeight,
    required int outWidth,
    required int outHeight,
    int colorCount = PixelPalette.maxColors,
  }) {
    if (sourceWidth <= 0 || sourceHeight <= 0 || outWidth <= 0 || outHeight <= 0) {
      throw ArgumentError('Pixelizer sizes must be positive');
    }
    if (rgba.length < sourceWidth * sourceHeight * 4) {
      throw ArgumentError('RGBA buffer is smaller than the source image');
    }

    final samples = <_Rgb>[];
    var luminanceSum = 0.0;

    for (var y = 0; y < outHeight; y++) {
      final y0 = (y * sourceHeight) ~/ outHeight;
      var y1 = ((y + 1) * sourceHeight) ~/ outHeight;
      if (y1 <= y0) y1 = y0 + 1;

      for (var x = 0; x < outWidth; x++) {
        final x0 = (x * sourceWidth) ~/ outWidth;
        var x1 = ((x + 1) * sourceWidth) ~/ outWidth;
        if (x1 <= x0) x1 = x0 + 1;

        var r = 0;
        var g = 0;
        var b = 0;
        var count = 0;
        for (var sy = y0; sy < y1 && sy < sourceHeight; sy++) {
          for (var sx = x0; sx < x1 && sx < sourceWidth; sx++) {
            final i = (sy * sourceWidth + sx) * 4;
            r += rgba[i];
            g += rgba[i + 1];
            b += rgba[i + 2];
            count++;
          }
        }
        if (count == 0) count = 1;
        samples.add(_Rgb(r ~/ count, g ~/ count, b ~/ count));
        luminanceSum += (r + g + b) / (3.0 * count);
      }
    }

    final notes = <String>[];
    final mean = luminanceSum / samples.length;
    var variance = 0.0;
    for (final sample in samples) {
      final lum = (sample.r + sample.g + sample.b) / 3.0;
      final delta = lum - mean;
      variance += delta * delta;
    }
    variance /= samples.length;
    var level = 1.0;
    if (mean > 200) {
      level = 0.55;
      notes.add(
        'Source was very bright. Levels were pulled down so the LCD palette stays readable.',
      );
    }
    if (sourceWidth > outWidth * 4 || sourceHeight > outHeight * 4) {
      notes.add(
        'Fine detail was averaged onto the ${outWidth}x$outHeight pixel grid.',
      );
    }

    final limit = colorCount.clamp(2, PixelPalette.fullPalette.length);
    final pixels = <Color>[];
    for (final sample in samples) {
      final color = Color.fromRGBO(
        (sample.r * level).round().clamp(0, 255),
        (sample.g * level).round().clamp(0, 255),
        (sample.b * level).round().clamp(0, 255),
        1,
      );
      pixels.add(PixelPalette.quantize(color, limit: limit));
    }

    final unique = pixels.toSet().length;
    if (unique <= 2 && variance > 400) {
      notes.add(
        'Very few colors survived. The picture may be hard to recognize; try more colors or a simpler image.',
      );
    }

    return PixelizeResult(
      width: outWidth,
      height: outHeight,
      pixels: pixels,
      notes: notes,
    );
  }

  /// Explicit demo placeholder. Hashes the prompt into palette pixels.
  ///
  /// This is not a model result. Callers must label it as a demo and must
  /// not use it when a real request is missing or fails.
  static PixelizeResult fromPrompt(
    String prompt, {
    int width = 32,
    int height = 16,
  }) {
    final notes = <String>[
      'Demo placeholder. Built on-device from the prompt and snapped to the palette. This is not a model result.',
    ];
    if (prompt.trim().isEmpty) {
      notes.add('Empty prompt. Showing a quiet amber grid.');
    }

    final pixels = <Color>[];
    final seed = prompt.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    const palette = PixelPalette.fullPalette;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final n = (seed + x * 13 + y * 29 + (x * y)) & 0x7fffffff;
        final on = (n % 5) != 0;
        pixels.add(on ? palette[n % palette.length] : PixelPalette.background);
      }
    }

    return PixelizeResult(
      width: width,
      height: height,
      pixels: pixels,
      notes: notes,
    );
  }
}

class _Rgb {
  final int r;
  final int g;
  final int b;
  const _Rgb(this.r, this.g, this.b);
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/pixel/image_pixelizer.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

void main() {
  test('box filter snaps a flat red field onto the palette', () {
    const width = 8;
    const height = 4;
    final rgba = List<int>.filled(width * height * 4, 0);
    for (var i = 0; i < width * height; i++) {
      rgba[i * 4] = 220;
      rgba[i * 4 + 1] = 20;
      rgba[i * 4 + 2] = 10;
      rgba[i * 4 + 3] = 255;
    }

    final result = ImagePixelizer.pixelizeRgba(
      rgba: rgba,
      sourceWidth: width,
      sourceHeight: height,
      outWidth: 4,
      outHeight: 2,
      colorCount: 16,
    );

    expect(result.pixels, hasLength(8));
    expect(result.pixels.toSet(), {PixelPalette.quantize(const Color(0xFFDC140A))});
    expect(result.notes, isEmpty);
  });

  test('very bright and very fine sources are called out', () {
    const width = 64;
    const height = 32;
    final rgba = List<int>.filled(width * height * 4, 255);

    final result = ImagePixelizer.pixelizeRgba(
      rgba: rgba,
      sourceWidth: width,
      sourceHeight: height,
      outWidth: 8,
      outHeight: 4,
    );

    expect(result.notes.any((note) => note.contains('very bright')), isTrue);
    expect(result.notes.any((note) => note.contains('Fine detail')), isTrue);
    for (final pixel in result.pixels) {
      expect(PixelPalette.fullPalette.contains(pixel), isTrue);
    }
  });

  test('prompt stub stays on the palette and share codes round-trip', () {
    final generated = ImagePixelizer.fromPrompt('amber waves');
    expect(generated.pixels, hasLength(32 * 16));
    expect(generated.notes.first, contains('Demo placeholder'));
    expect(generated.notes.first, contains('not a model result'));
    for (final pixel in generated.pixels) {
      expect(PixelPalette.fullPalette.contains(pixel), isTrue);
    }

    final art = SavedPixelArt(
      title: 'STUB',
      source: 'local-stub',
      width: generated.width,
      height: generated.height,
      pixels: generated.pixels,
    );
    final decoded = decodePixelArt(encodePixelArt(art));
    expect(decoded, isNotNull);
    expect(decoded!.pixels, art.pixels);
    expect(decodePixelArt('not-a-code'), isNull);
  });
}

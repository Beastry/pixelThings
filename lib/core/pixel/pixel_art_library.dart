import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

/// One saved pixel-art piece. Held in memory for this app session.
class SavedPixelArt {
  final String title;
  final String source;
  final int width;
  final int height;
  final List<Color> pixels;

  const SavedPixelArt({
    required this.title,
    required this.source,
    required this.width,
    required this.height,
    required this.pixels,
  });

  String toShareCode() => encodePixelArt(this);
}

/// Session library. Community adopts are kept here for this app session.
class PixelArtLibrary extends ChangeNotifier {
  PixelArtLibrary();

  /// App-wide library. Widget tests use [detached] so disposing a
  /// [ProviderScope] does not dispose this instance.
  static final instance = PixelArtLibrary();

  /// A library that is not [instance].
  factory PixelArtLibrary.detached() => PixelArtLibrary();

  final List<SavedPixelArt> items = [];

  void add(SavedPixelArt art) {
    items.insert(0, art);
    notifyListeners();
  }

  void adopt(SavedPixelArt art) {
    add(art);
  }
}

final pixelArtLibraryProvider =
    ChangeNotifierProvider<PixelArtLibrary>((ref) => PixelArtLibrary.instance);

/// Compact share text. Palette index per pixel, no image file and no host.
String encodePixelArt(SavedPixelArt art) {
  final buffer = StringBuffer('PX1:${art.width}x${art.height}:');
  for (final color in art.pixels) {
    final index = PixelPalette.fullPalette.indexOf(color);
    buffer.write((index < 0 ? 0 : index).toRadixString(16));
  }
  return buffer.toString();
}

/// Returns null when the code is not a pixel-art share string.
SavedPixelArt? decodePixelArt(String raw, {String title = 'ADOPTED'}) {
  final text = raw.trim();
  if (!text.startsWith('PX1:')) return null;
  final parts = text.split(':');
  if (parts.length != 3) return null;
  final size = parts[1].split('x');
  if (size.length != 2) return null;
  final width = int.tryParse(size[0]);
  final height = int.tryParse(size[1]);
  if (width == null || height == null || width <= 0 || height <= 0) {
    return null;
  }
  final body = parts[2];
  if (body.length != width * height) return null;

  final pixels = <Color>[];
  for (final unit in body.codeUnits) {
    final index = int.tryParse(String.fromCharCode(unit), radix: 16);
    if (index == null || index >= PixelPalette.fullPalette.length) {
      return null;
    }
    pixels.add(PixelPalette.fullPalette[index]);
  }

  return SavedPixelArt(
    title: title,
    source: 'community',
    width: width,
    height: height,
    pixels: pixels,
  );
}

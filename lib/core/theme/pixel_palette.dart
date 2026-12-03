import 'package:flutter/material.dart';

/// Pixel-art color palette with limited colors for LCD/retro aesthetic.
/// All colors are designed to work on a pixel grid without anti-aliasing.
class PixelPalette {
  static const int maxColors = 16;
  
  // Core display colors (Retro Amber inspired)
  static const Color background = Color(0xFF0A0A08);
  static const Color pixelOff = Color(0xFF1A1812);
  static const Color pixelDim = Color(0xFF2D2820);
  
  // Primary amber tones (main UI)
  static const Color amberBright = Color(0xFFFFAA00);
  static const Color amberMedium = Color(0xFFCC8800);
  static const Color amberDim = Color(0xFF775500);
  static const Color amberDark = Color(0xFF442D00);
  
  // Accent colors (limited, for indicators/states)
  static const Color accentGreen = Color(0xFF00AA44);
  static const Color accentRed = Color(0xFFCC3300);
  static const Color accentBlue = Color(0xFF0088AA);
  
  // Grayscale (for inactive states)
  static const Color grayBright = Color(0xFFAAAAAA);
  static const Color grayMedium = Color(0xFF666666);
  static const Color grayDim = Color(0xFF333333);
  static const Color grayDark = Color(0xFF1A1A1A);
  
  /// The full 16-color palette for pixel art creation
  static const List<Color> fullPalette = [
    background,
    pixelOff,
    pixelDim,
    amberBright,
    amberMedium,
    amberDim,
    amberDark,
    accentGreen,
    accentRed,
    accentBlue,
    grayBright,
    grayMedium,
    grayDim,
    grayDark,
    Color(0xFFFFDD88), // Light amber highlight
    Color(0xFF442200), // Deep brown shadow
  ];
  
  /// Find the closest palette color for a given input color.
  /// [limit] uses only the first N palette entries (still grid-safe colors).
  static Color quantize(Color input, {int? limit}) {
    if (input.a < 0.5) return background;

    final colors = limit == null
        ? fullPalette
        : fullPalette.take(limit.clamp(1, fullPalette.length));

    var minDistance = double.infinity;
    var closest = background;

    for (final paletteColor in colors) {
      final distance = _colorDistance(input, paletteColor);
      if (distance < minDistance) {
        minDistance = distance;
        closest = paletteColor;
      }
    }

    return closest;
  }

  /// Quantize an image's colors to the palette
  static List<Color> quantizeColors(List<Color> colors, {int? limit}) {
    return colors.map((color) => quantize(color, limit: limit)).toList();
  }

  static int channel(double component) =>
      (component * 255.0).round().clamp(0, 255);

  static double _colorDistance(Color c1, Color c2) {
    final dr = c1.r - c2.r;
    final dg = c1.g - c2.g;
    final db = c1.b - c2.b;
    return dr * dr + dg * dg + db * db;
  }

  /// Get a dimmed version of a color (for inactive states)
  static Color dim(Color color, [double factor = 0.4]) {
    return Color.fromRGBO(
      channel(color.r * factor),
      channel(color.g * factor),
      channel(color.b * factor),
      1,
    );
  }
}

/// Theme configuration that uses the pixel palette
class PixelThemeData {
  final Color primary;
  final Color secondary;
  final Color background;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderActive;
  final Color borderInactive;
  final Color indicatorOn;
  final Color indicatorOff;
  
  const PixelThemeData({
    required this.primary,
    required this.secondary,
    required this.background,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderActive,
    required this.borderInactive,
    required this.indicatorOn,
    required this.indicatorOff,
  });
  
  static const retroAmber = PixelThemeData(
    primary: PixelPalette.amberBright,
    secondary: PixelPalette.amberMedium,
    background: PixelPalette.background,
    textPrimary: PixelPalette.amberBright,
    textSecondary: PixelPalette.amberDim,
    borderActive: PixelPalette.amberMedium,
    borderInactive: PixelPalette.amberDark,
    indicatorOn: PixelPalette.amberBright,
    indicatorOff: PixelPalette.pixelDim,
  );
  
  static const matrixGreen = PixelThemeData(
    primary: Color(0xFF00FF00),
    secondary: Color(0xFF00CC00),
    background: PixelPalette.background,
    textPrimary: Color(0xFF00FF00),
    textSecondary: Color(0xFF007700),
    borderActive: Color(0xFF00AA00),
    borderInactive: Color(0xFF004400),
    indicatorOn: Color(0xFF00FF00),
    indicatorOff: PixelPalette.pixelDim,
  );
  
  static const cyberBlue = PixelThemeData(
    primary: Color(0xFF00AAFF),
    secondary: Color(0xFF0088CC),
    background: PixelPalette.background,
    textPrimary: Color(0xFF00AAFF),
    textSecondary: Color(0xFF005588),
    borderActive: Color(0xFF0088AA),
    borderInactive: Color(0xFF003355),
    indicatorOn: Color(0xFF00AAFF),
    indicatorOff: PixelPalette.pixelDim,
  );
}

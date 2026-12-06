import 'dart:math' as math;

import 'package:pixel_things/core/fonts/pixel_font.dart';

/// Where a clock face sits on the matrix, in cell coordinates.
///
/// Each font pixel is an S×S block of cells. S is the largest integer that
/// keeps the face inside the matrix. A short matrix uses the 5×7 face instead
/// of clipping the 8×12 face.
class ClockFacePlacement {
  final bool useLargeFace;
  final int scale;
  final int originX;
  final int originY;

  /// 0 hides the seconds. Otherwise each seconds font pixel is this many cells.
  final int secondsScale;
  final int secondsDx;
  final int secondsDy;

  /// 0 hides the weekday dots.
  final int weekScale;
  final int weekDy;

  const ClockFacePlacement({
    required this.useLargeFace,
    required this.scale,
    required this.originX,
    required this.originY,
    required this.secondsScale,
    required this.secondsDx,
    required this.secondsDy,
    required this.weekScale,
    required this.weekDy,
  });

  bool get drawSeconds => secondsScale > 0;
  bool get drawWeek => weekScale > 0;

  /// Largest S such that [glyphWidth]×[glyphHeight] font pixels fit.
  /// Returns 0 when even S = 1 does not fit.
  static int largestScale(
    int matrixWidth,
    int matrixHeight,
    int glyphWidth,
    int glyphHeight,
  ) {
    if (glyphWidth <= 0 || glyphHeight <= 0) return 0;
    if (matrixWidth < glyphWidth || matrixHeight < glyphHeight) return 0;
    final sx = matrixWidth ~/ glyphWidth;
    final sy = matrixHeight ~/ glyphHeight;
    return sx < sy ? sx : sy;
  }

  /// Centered time. Uses the 8×12 face when it fits at S ≥ 1, otherwise the
  /// 5×7 face. Seconds and the weekday row are drawn only when they fit
  /// beside or under that face.
  static ClockFacePlacement centered({
    required int matrixWidth,
    required int matrixHeight,
    required int largeWidth,
    required int secondsWidth,
    required int smallWidth,
    required bool wantSeconds,
    required bool wantWeek,
  }) {
    const largeHeight = PixelFont.largeCharHeight;
    const smallHeight = PixelFont.charHeight;
    final faceScale = largestScale(
      matrixWidth,
      matrixHeight,
      largeWidth,
      largeHeight,
    );
    if (faceScale == 0) {
      return _small(
        matrixWidth: matrixWidth,
        matrixHeight: matrixHeight,
        smallWidth: smallWidth,
        smallHeight: smallHeight,
        originX: null,
        originY: null,
      );
    }

    final timeWidth = largeWidth * faceScale;
    final timeHeight = largeHeight * faceScale;
    var secondsScale = 0;
    if (wantSeconds && secondsWidth > 0) {
      for (var candidate = faceScale; candidate >= 1; candidate--) {
        final gap = 2 * faceScale;
        final used = timeWidth + gap + secondsWidth * candidate;
        final secondsHeight = smallHeight * candidate;
        if (used <= matrixWidth && secondsHeight <= timeHeight) {
          secondsScale = candidate;
          break;
        }
      }
    }
    final extraWidth =
        secondsScale > 0 ? 2 * faceScale + secondsWidth * secondsScale : 0;
    final drawWeek = wantWeek && timeHeight + 3 * faceScale <= matrixHeight;
    final totalWidth = timeWidth + extraWidth;
    final totalHeight = timeHeight + (drawWeek ? 3 * faceScale : 0);
    return ClockFacePlacement(
      useLargeFace: true,
      scale: faceScale,
      originX: _center(matrixWidth, totalWidth),
      originY: _center(matrixHeight, totalHeight),
      secondsScale: secondsScale,
      secondsDx: secondsScale > 0 ? timeWidth + 2 * faceScale : 0,
      secondsDy: secondsScale > 0 ? timeHeight - smallHeight * secondsScale : 0,
      weekScale: drawWeek ? faceScale : 0,
      weekDy: drawWeek ? timeHeight + 2 * faceScale : 0,
    );
  }

  /// Corner clock for an effect. S stays small enough that the face covers
  /// at most about half the matrix, and at least 1 when the face fits.
  static ClockFacePlacement corner({
    required int matrixWidth,
    required int matrixHeight,
    required int smallWidth,
  }) {
    const smallHeight = PixelFont.charHeight;
    final capWidth = math.max(smallWidth, matrixWidth ~/ 2);
    final capHeight = math.max(smallHeight, matrixHeight ~/ 2);
    return _small(
      matrixWidth: math.min(matrixWidth, capWidth),
      matrixHeight: math.min(matrixHeight, capHeight),
      smallWidth: smallWidth,
      smallHeight: smallHeight,
      originX: 0,
      originY: 0,
      marginInFontPixels: true,
      fullWidth: matrixWidth,
      fullHeight: matrixHeight,
    );
  }

  static ClockFacePlacement _small({
    required int matrixWidth,
    required int matrixHeight,
    required int smallWidth,
    required int smallHeight,
    required int? originX,
    required int? originY,
    bool marginInFontPixels = false,
    int? fullWidth,
    int? fullHeight,
  }) {
    final fitted = largestScale(
      matrixWidth,
      matrixHeight,
      smallWidth,
      smallHeight,
    );
    final scale = fitted == 0 ? 1 : fitted;
    final blockWidth = smallWidth * scale;
    final blockHeight = smallHeight * scale;
    final limitWidth = fullWidth ?? matrixWidth;
    final limitHeight = fullHeight ?? matrixHeight;
    final margin = marginInFontPixels ? scale : 0;
    final x = originX ?? _center(limitWidth, blockWidth);
    final y = originY ?? _center(limitHeight, blockHeight);
    return ClockFacePlacement(
      useLargeFace: false,
      scale: scale,
      originX: _clampOrigin(margin > 0 ? margin : x, limitWidth, blockWidth),
      originY: _clampOrigin(margin > 0 ? margin : y, limitHeight, blockHeight),
      secondsScale: 0,
      secondsDx: 0,
      secondsDy: 0,
      weekScale: 0,
      weekDy: 0,
    );
  }

  static int _center(int matrixExtent, int blockExtent) {
    if (matrixExtent <= blockExtent) return 0;
    return (matrixExtent - blockExtent) ~/ 2;
  }

  static int _clampOrigin(int origin, int matrixExtent, int blockExtent) {
    final maxOrigin = math.max(0, matrixExtent - blockExtent);
    if (origin < 0) return 0;
    if (origin > maxOrigin) return maxOrigin;
    return origin;
  }
}

import 'dart:ui';

import 'package:pixel_things/core/models/pixel_matrix.dart';

enum CatPose {
  standing,
  sitting,
  sleeping,
  walking1,
  walking2,
  stretching,
}

class PixelCat {
  static const int spriteWidth = 11;
  static const int spriteHeight = 8;

  static const Color catBody = Color(0xFF00DD00);
  static const Color catOutline = Color(0xFF006600);
  static const Color catEye = Color(0xFFFFFFFF);
  static const Color catNose = Color(0xFFFF6666);

  static final Map<CatPose, List<List<int>>> _sprites = {
    CatPose.standing: [
      [0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0],
      [0, 1, 2, 1, 1, 1, 1, 1, 2, 1, 0],
      [0, 1, 3, 2, 2, 2, 2, 3, 2, 1, 0],
      [0, 1, 2, 2, 4, 2, 2, 2, 2, 1, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0],
      [0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0],
    ],
    CatPose.sitting: [
      [0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0],
      [0, 1, 2, 1, 1, 1, 1, 1, 2, 1, 0],
      [0, 1, 3, 2, 2, 2, 2, 3, 2, 1, 0],
      [0, 1, 2, 2, 4, 2, 2, 2, 2, 1, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 0, 0, 1, 2, 2, 2, 1, 0, 0, 0],
      [0, 0, 1, 1, 2, 2, 2, 1, 1, 0, 0],
      [0, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0],
    ],
    CatPose.sleeping: [
      [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
      [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
      [0, 0, 1, 1, 1, 1, 1, 1, 1, 0, 0],
      [0, 1, 2, 2, 2, 2, 2, 2, 2, 1, 0],
      [1, 2, 1, 2, 4, 2, 2, 1, 2, 2, 1],
      [0, 1, 2, 2, 2, 2, 2, 2, 2, 1, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0],
    ],
    CatPose.walking1: [
      [0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0],
      [0, 1, 2, 1, 1, 1, 1, 1, 2, 1, 0],
      [0, 1, 3, 2, 2, 2, 2, 3, 2, 1, 0],
      [0, 1, 2, 2, 4, 2, 2, 2, 2, 1, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0],
      [0, 1, 0, 0, 0, 0, 0, 0, 0, 1, 0],
    ],
    CatPose.walking2: [
      [0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0],
      [0, 1, 2, 1, 1, 1, 1, 1, 2, 1, 0],
      [0, 1, 3, 2, 2, 2, 2, 3, 2, 1, 0],
      [0, 1, 2, 2, 4, 2, 2, 2, 2, 1, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 1, 0, 0],
      [0, 1, 0, 0, 1, 0, 0, 0, 0, 1, 0],
      [0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0],
    ],
    CatPose.stretching: [
      [0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0],
      [0, 1, 2, 1, 1, 1, 1, 1, 2, 1, 0],
      [0, 1, 3, 2, 2, 2, 2, 3, 2, 1, 0],
      [0, 1, 2, 2, 4, 2, 2, 2, 2, 1, 0],
      [0, 0, 1, 2, 2, 2, 2, 2, 2, 2, 1],
      [0, 0, 0, 1, 2, 2, 2, 2, 2, 2, 1],
      [0, 0, 1, 1, 0, 0, 0, 0, 1, 1, 0],
      [0, 0, 1, 1, 0, 0, 0, 0, 1, 1, 0],
    ],
  };

  static List<List<int>> spriteRows(CatPose pose) => _sprites[pose]!;

  static Color colorForValue(int value, [Color? baseColor]) {
    return _getColorForValue(value, baseColor ?? catBody);
  }

  static Color _getColorForValue(int value, Color baseColor) {
    switch (value) {
      case 0:
        return const Color(0x00000000);
      case 1:
        return catOutline;
      case 2:
        return baseColor;
      case 3:
        return catEye;
      case 4:
        return catNose;
      default:
        return const Color(0x00000000);
    }
  }

  static PixelMatrix renderPose(CatPose pose, {Color? color}) {
    final baseColor = color ?? catBody;
    final sprite = _sprites[pose]!;
    final matrix = PixelMatrix(width: spriteWidth, height: spriteHeight);

    for (int y = 0; y < spriteHeight; y++) {
      for (int x = 0; x < spriteWidth; x++) {
        final value = sprite[y][x];
        final pixelColor = _getColorForValue(value, baseColor);
        if (pixelColor.alpha > 0) {
          matrix.setPixel(x, y, pixelColor);
        }
      }
    }

    return matrix;
  }

  static void drawOnMatrix(
    PixelMatrix target,
    CatPose pose,
    int startX,
    int startY, {
    Color? color,
  }) {
    final baseColor = color ?? catBody;
    final sprite = _sprites[pose]!;

    for (int y = 0; y < spriteHeight; y++) {
      for (int x = 0; x < spriteWidth; x++) {
        final tx = startX + x;
        final ty = startY + y;
        if (tx >= 0 && tx < target.width && ty >= 0 && ty < target.height) {
          final value = sprite[y][x];
          final pixelColor = _getColorForValue(value, baseColor);
          if (pixelColor.alpha > 0) {
            target.setPixel(tx, ty, pixelColor);
          }
        }
      }
    }
  }

  static const List<CatPose> walkingFrames = [CatPose.walking1, CatPose.walking2];
  static const List<CatPose> idleFrames = [CatPose.sleeping];
  static const List<CatPose> stretchFrames = [
    CatPose.standing,
    CatPose.stretching,
    CatPose.standing,
  ];
}

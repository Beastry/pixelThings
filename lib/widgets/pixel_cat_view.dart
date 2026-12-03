import 'package:flutter/material.dart';
import 'package:pixel_things/core/sprites/cat_animation_state.dart';
import 'package:pixel_things/core/sprites/pixel_cat.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

class PixelCatView extends StatelessWidget {
  final CatPose pose;
  final int pixelSize;
  final int idlePhase;

  const PixelCatView({
    super.key,
    required this.pose,
    this.pixelSize = 3,
    this.idlePhase = 0,
  });

  @override
  Widget build(BuildContext context) {
    final zWidth = idlePhase > 0 ? pixelSize * 6 : 0;
    return CustomPaint(
      size: Size(
        (PixelCat.spriteWidth * pixelSize + zWidth).toDouble(),
        (PixelCat.spriteHeight * pixelSize).toDouble(),
      ),
      painter: _PixelCatPainter(
        pose: pose,
        pixelSize: pixelSize,
        idlePhase: pose == CatPose.sleeping ? idlePhase : 0,
      ),
    );
  }
}

class PixelCatStrip extends StatelessWidget {
  final CatPose pose;
  final int walkOffset;
  final bool walking;
  final int idlePhase;

  const PixelCatStrip({
    super.key,
    required this.pose,
    required this.walkOffset,
    required this.walking,
    this.idlePhase = 0,
  });

  @override
  Widget build(BuildContext context) {
    const pixelSize = 3;
    return ColoredBox(
      color: PixelPalette.background,
      child: SizedBox(
        height: PixelCat.spriteHeight * pixelSize + 4,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            const catWidth = (PixelCat.spriteWidth + 6) * pixelSize;
            final parked = (constraints.maxWidth - catWidth - 8)
                .clamp(0.0, constraints.maxWidth);
            const travel =
                CatAnimationState.travelSpritePixels * pixelSize;
            final start = (parked - travel).clamp(0.0, parked);
            final dx = walking
                ? start + walkOffset * pixelSize
                : parked;
            return Stack(
              children: [
                Positioned(
                  left: dx,
                  top: 2,
                  child: PixelCatView(
                    pose: pose,
                    pixelSize: pixelSize,
                    idlePhase: idlePhase,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PixelCatPainter extends CustomPainter {
  final CatPose pose;
  final int pixelSize;
  final int idlePhase;

  _PixelCatPainter({
    required this.pose,
    required this.pixelSize,
    required this.idlePhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;
    final sprite = PixelCat.spriteRows(pose);

    for (var y = 0; y < sprite.length; y++) {
      for (var x = 0; x < sprite[y].length; x++) {
        final color = PixelCat.colorForValue(sprite[y][x]);
        if (color.alpha == 0) continue;
        paint.color = color;
        canvas.drawRect(
          Rect.fromLTWH(
            (x * pixelSize).toDouble(),
            (y * pixelSize).toDouble(),
            pixelSize.toDouble(),
            pixelSize.toDouble(),
          ),
          paint,
        );
      }
    }

    if (idlePhase > 0) {
      _drawZzz(canvas, paint, sprite[0].length);
    }
  }

  void _drawZzz(Canvas canvas, Paint paint, int spriteColumns) {
    const z = [
      [1, 1, 1],
      [0, 0, 1],
      [0, 1, 0],
      [1, 0, 0],
      [1, 1, 1],
    ];
    paint.color = PixelCat.catBody;
    final originX = spriteColumns + 1;
    for (var i = 0; i < idlePhase && i < 2; i++) {
      final ox = originX + i * 2;
      final oy = i;
      for (var y = 0; y < z.length; y++) {
        for (var x = 0; x < z[y].length; x++) {
          if (z[y][x] == 0) continue;
          canvas.drawRect(
            Rect.fromLTWH(
              ((ox + x) * pixelSize).toDouble(),
              ((oy + y) * pixelSize).toDouble(),
              pixelSize.toDouble(),
              pixelSize.toDouble(),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelCatPainter oldDelegate) {
    return oldDelegate.pose != pose ||
        oldDelegate.pixelSize != pixelSize ||
        oldDelegate.idlePhase != idlePhase;
  }
}

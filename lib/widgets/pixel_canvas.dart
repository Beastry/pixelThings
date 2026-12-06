import 'package:flutter/material.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/core/utils/color_utils.dart';

class PixelCanvas extends StatelessWidget {
  final PixelMatrix matrix;
  final double pixelGap;

  const PixelCanvas({
    super.key,
    required this.matrix,
    this.pixelGap = 0,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PixelCanvasPainter(
        matrix: matrix,
        pixelGap: pixelGap,
      ),
      size: Size.infinite,
    );
  }
}

class _PixelCanvasPainter extends CustomPainter {
  final PixelMatrix matrix;
  final double pixelGap;

  _PixelCanvasPainter({
    required this.matrix,
    required this.pixelGap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (matrix.width <= 0 || matrix.height <= 0 || size.isEmpty) {
      return;
    }

    final pixelWidth = size.width / matrix.width;
    final pixelHeight = size.height / matrix.height;
    final pixelSize = pixelWidth < pixelHeight ? pixelWidth : pixelHeight;

    final totalWidth = pixelSize * matrix.width;
    final totalHeight = pixelSize * matrix.height;
    final offsetX = (size.width - totalWidth) / 2;
    final offsetY = (size.height - totalHeight) / 2;

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    // A non-positive gap fills the cell so neighboring squares share an edge.
    final gap = pixelGap > 0 ? pixelGap : 0.0;
    final cell = pixelSize - gap * 2;
    if (cell <= 0) {
      return;
    }

    for (var y = 0; y < matrix.height; y++) {
      for (var x = 0; x < matrix.width; x++) {
        final color = matrix.getPixel(x, y);
        final displayColor = (color.value == 0xFF000000 || color.opacity == 0)
            ? PixelColors.pixelOff
            : color;

        paint.color = displayColor;
        canvas.drawRect(
          Rect.fromLTWH(
            offsetX + x * pixelSize + gap,
            offsetY + y * pixelSize + gap,
            cell,
            cell,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelCanvasPainter oldDelegate) {
    return true; // Always repaint for animations
  }
}

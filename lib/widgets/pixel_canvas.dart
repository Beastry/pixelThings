import 'package:flutter/material.dart';
import 'package:pixel_things/core/models/app_settings.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/core/pixel/device_pixel_grid.dart';
import 'package:pixel_things/core/utils/color_utils.dart';

class PixelCanvas extends StatelessWidget {
  final PixelMatrix matrix;

  /// Device pixels along one side of a cell.
  final int cellSize;

  /// Device pixels of gutter between neighboring cells.
  final int cellGap;

  final double devicePixelRatio;

  const PixelCanvas({
    super.key,
    required this.matrix,
    this.cellSize = AppSettings.cellSizeDefault,
    this.cellGap = AppSettings.cellGapDefault,
    this.devicePixelRatio = 1,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PixelCanvasPainter(
        matrix: matrix,
        cellSize: cellSize,
        cellGap: cellGap,
        devicePixelRatio: devicePixelRatio,
      ),
      size: Size.infinite,
    );
  }
}

class _PixelCanvasPainter extends CustomPainter {
  final PixelMatrix matrix;
  final int cellSize;
  final int cellGap;
  final double devicePixelRatio;

  _PixelCanvasPainter({
    required this.matrix,
    required this.cellSize,
    required this.cellGap,
    required this.devicePixelRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (matrix.width <= 0 || matrix.height <= 0 || size.isEmpty) {
      return;
    }

    final grid = DevicePixelGrid.forMatrix(
      columns: matrix.width,
      rows: matrix.height,
      logicalWidth: size.width,
      logicalHeight: size.height,
      devicePixelRatio: devicePixelRatio,
      cellSize: cellSize,
      cellGap: cellGap,
    );
    if (grid.cellSize <= 0) {
      return;
    }

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (var y = 0; y < matrix.height; y++) {
      for (var x = 0; x < matrix.width; x++) {
        final color = matrix.getPixel(x, y);
        final displayColor = (color.toARGB32() == 0xFF000000 || color.a == 0)
            ? PixelColors.pixelOff
            : color;

        paint.color = displayColor;
        canvas.drawRect(grid.cellRect(x, y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelCanvasPainter oldDelegate) {
    return true;
  }
}

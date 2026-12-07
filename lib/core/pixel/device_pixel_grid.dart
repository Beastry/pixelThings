import 'dart:ui';

/// Lays a matrix out so every cell is an integer number of device pixels.
///
/// Pitch is `cellSize + cellGap`. Column and row counts are the floor of the
/// canvas device size over that pitch. Each cell is an N×N device-pixel
/// square, gutters of G device pixels sit only between cells, and leftover
/// device pixels are split as a centered margin.
class DevicePixelGrid {
  final int columns;
  final int rows;
  final int cellSize;
  final int cellGap;
  final int originX;
  final int originY;
  final double devicePixelRatio;

  const DevicePixelGrid({
    required this.columns,
    required this.rows,
    required this.cellSize,
    required this.cellGap,
    required this.originX,
    required this.originY,
    required this.devicePixelRatio,
  });

  int get pitch => cellSize + cellGap;

  /// Grid that fills [logicalWidth] × [logicalHeight] at [devicePixelRatio].
  static DevicePixelGrid layout({
    required double logicalWidth,
    required double logicalHeight,
    required double devicePixelRatio,
    required int cellSize,
    required int cellGap,
  }) {
    final dpr = _dpr(devicePixelRatio);
    final n = cellSize;
    final g = cellGap < 0 ? 0 : cellGap;
    final pitch = n + g;
    final deviceW = _deviceExtent(logicalWidth, dpr);
    final deviceH = _deviceExtent(logicalHeight, dpr);
    final columns = _count(deviceW, pitch, n);
    final rows = _count(deviceH, pitch, n);
    return _place(
      columns: columns,
      rows: rows,
      cellSize: n,
      cellGap: g,
      deviceW: deviceW,
      deviceH: deviceH,
      devicePixelRatio: dpr,
    );
  }

  /// Places an existing matrix on the same integer device-pixel grid.
  static DevicePixelGrid forMatrix({
    required int columns,
    required int rows,
    required double logicalWidth,
    required double logicalHeight,
    required double devicePixelRatio,
    required int cellSize,
    required int cellGap,
  }) {
    final dpr = _dpr(devicePixelRatio);
    final n = cellSize;
    final g = cellGap < 0 ? 0 : cellGap;
    return _place(
      columns: columns < 0 ? 0 : columns,
      rows: rows < 0 ? 0 : rows,
      cellSize: n,
      cellGap: g,
      deviceW: _deviceExtent(logicalWidth, dpr),
      deviceH: _deviceExtent(logicalHeight, dpr),
      devicePixelRatio: dpr,
    );
  }

  Rect cellRect(int x, int y) {
    final dpr = devicePixelRatio;
    return Rect.fromLTWH(
      (originX + x * pitch) / dpr,
      (originY + y * pitch) / dpr,
      cellSize / dpr,
      cellSize / dpr,
    );
  }

  static DevicePixelGrid _place({
    required int columns,
    required int rows,
    required int cellSize,
    required int cellGap,
    required int deviceW,
    required int deviceH,
    required double devicePixelRatio,
  }) {
    final gridW = _span(columns, cellSize, cellGap);
    final gridH = _span(rows, cellSize, cellGap);
    return DevicePixelGrid(
      columns: columns,
      rows: rows,
      cellSize: cellSize,
      cellGap: cellGap,
      originX: _origin(deviceW, gridW),
      originY: _origin(deviceH, gridH),
      devicePixelRatio: devicePixelRatio,
    );
  }

  static double _dpr(double devicePixelRatio) {
    if (devicePixelRatio.isFinite && devicePixelRatio > 0) {
      return devicePixelRatio;
    }
    return 1;
  }

  static int _deviceExtent(double logical, double dpr) {
    if (!logical.isFinite || logical <= 0) return 0;
    return (logical * dpr).floor();
  }

  /// How many cells of [cell] with trailing pitch [pitch] fit in [deviceExtent].
  /// A single cell is kept when it fits but a full pitch does not.
  static int _count(int deviceExtent, int pitch, int cell) {
    if (cell <= 0 || pitch <= 0 || deviceExtent < cell) return 0;
    final fitted = deviceExtent ~/ pitch;
    return fitted < 1 ? 1 : fitted;
  }

  static int _span(int count, int cell, int gap) {
    if (count <= 0 || cell <= 0) return 0;
    return count * cell + (count - 1) * gap;
  }

  static int _origin(int deviceExtent, int gridExtent) {
    if (gridExtent <= 0 || gridExtent >= deviceExtent) return 0;
    return (deviceExtent - gridExtent) ~/ 2;
  }
}

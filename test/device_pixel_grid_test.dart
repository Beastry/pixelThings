import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/fonts/clock_face_placement.dart';
import 'package:pixel_things/core/fonts/pixel_font.dart';
import 'package:pixel_things/core/pixel/device_pixel_grid.dart';

void main() {
  test('default pitch floors the canvas and centers the leftover', () {
    final grid = DevicePixelGrid.layout(
      logicalWidth: 800,
      logicalHeight: 324,
      devicePixelRatio: 1,
      cellSize: 6,
      cellGap: 1,
    );

    expect(grid.pitch, 7);
    expect(grid.columns, 114);
    expect(grid.rows, 46);
    expect(grid.originX, 1);
    expect(grid.originY, 1);
    const span = 114 * 6 + 113 * 1;
    expect(grid.originX + span, lessThanOrEqualTo(800));
    expect(800 - (grid.originX + span), lessThanOrEqualTo(grid.originX + 1));
  });

  test('a 3x canvas keeps every cell edge on a device pixel', () {
    const dpr = 3.0;
    final grid = DevicePixelGrid.layout(
      logicalWidth: 844,
      logicalHeight: 300,
      devicePixelRatio: dpr,
      cellSize: 6,
      cellGap: 1,
    );

    final deviceW = (844 * dpr).floor();
    expect(grid.columns, deviceW ~/ grid.pitch);
    final rect = grid.cellRect(4, 2);
    expect(rect.left * dpr, grid.originX + 4 * grid.pitch);
    expect(rect.top * dpr, grid.originY + 2 * grid.pitch);
    expect(rect.width * dpr, 6);
    expect(rect.height * dpr, 6);
    expect(rect.left * dpr, (rect.left * dpr).roundToDouble());
    expect(rect.top * dpr, (rect.top * dpr).roundToDouble());
  });

  test('gap 0 uses a pitch of N and still centers leftover pixels', () {
    final grid = DevicePixelGrid.layout(
      logicalWidth: 100,
      logicalHeight: 40,
      devicePixelRatio: 1,
      cellSize: 6,
      cellGap: 0,
    );
    expect(grid.pitch, 6);
    expect(grid.columns, 16);
    expect(grid.rows, 6);
    expect(grid.originX, 2);
    expect(grid.cellRect(1, 0).left, grid.originX + 6);
  });

  test('centered clock uses S=2 on a fine grid and the small face when short',
      () {
    final wide = ClockFacePlacement.centered(
      matrixWidth: 114,
      matrixHeight: 46,
      largeWidth: PixelFont.getLargeTextWidth('12:00'),
      secondsWidth: PixelFont.getSmallTextWidth('00'),
      smallWidth: PixelFont.getSmallTextWidth('12:00'),
      wantSeconds: true,
      wantWeek: true,
    );
    expect(wide.useLargeFace, isTrue);
    expect(wide.scale, 2);
    expect(wide.secondsScale, 1);
    expect(wide.drawWeek, isTrue);
    expect(wide.originY, greaterThanOrEqualTo(0));
    expect(
      wide.originY + PixelFont.largeCharHeight * wide.scale,
      lessThanOrEqualTo(46),
    );
    expect(
      wide.originX +
          wide.secondsDx +
          PixelFont.getSmallTextWidth('00') * wide.secondsScale,
      lessThanOrEqualTo(114),
    );

    final short = ClockFacePlacement.centered(
      matrixWidth: 32,
      matrixHeight: 10,
      largeWidth: PixelFont.getLargeTextWidth('12:00'),
      secondsWidth: PixelFont.getSmallTextWidth('00'),
      smallWidth: PixelFont.getSmallTextWidth('12:00'),
      wantSeconds: true,
      wantWeek: true,
    );
    expect(short.useLargeFace, isFalse);
    expect(short.scale, 1);
    expect(short.originY, greaterThanOrEqualTo(0));
    expect(
      short.originY + PixelFont.charHeight * short.scale,
      lessThanOrEqualTo(10),
    );
  });
}

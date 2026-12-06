import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/app.dart';
import 'package:pixel_things/core/models/app_settings.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/core/utils/color_utils.dart';
import 'package:pixel_things/platform/storage_service.dart';
import 'package:pixel_things/widgets/pixel_canvas.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _amber = 0xFFFFAA00;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pixel gap defaults to a tight grid', () {
    expect(const AppSettings().pixelGap, 0);
    expect(AppSettings.fromJson(const {}).pixelGap, 0);
    expect(
      PixelCanvas(matrix: PixelMatrix(width: 1, height: 1)).pixelGap,
      0,
    );
  });

  test('a saved thin gap is kept and the old default gap is not', () {
    expect(AppSettings.fromJson(const {'pixelGap': 0.5}).pixelGap, 0.5);
    expect(AppSettings.fromJson(const {'pixelGap': 2}).pixelGap, 0);
    expect(AppSettings.fromJson(const {'pixelGap': 2.0}).pixelGap, 0);

    final loaded = AppSettings.fromJson(const {
      'pixelGap': 2.0,
      'showSeconds': false,
    });
    expect(loaded.pixelGap, 0);
    expect(loaded.showSeconds, isFalse);
    expect(AppSettings.fromJson(loaded.toJson()).pixelGap, 0);
  });

  testWidgets('default canvas fills each cell with a square and no gap',
      (tester) async {
    final matrix = PixelMatrix(width: 2, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));
    matrix.setPixel(1, 0, const Color(_amber));

    await _pumpCanvas(tester, matrix: matrix, width: 20, height: 10);

    expect(find.byType(CustomPaint), isNot(paints..circle()));
    expect(
      find.byType(CustomPaint),
      paints
        ..rect(rect: const Rect.fromLTWH(0, 0, 10, 10))
        ..rect(rect: const Rect.fromLTWH(10, 0, 10, 10)),
    );

    final pixels = await _readPixels(tester, 20);
    for (var y = 0; y < 10; y++) {
      for (var x = 0; x < 20; x++) {
        _expectArgb(pixels, 20, x, y, _amber);
      }
    }
  });

  testWidgets('square corners stay lit and an off cell uses the off color',
      (tester) async {
    final matrix = PixelMatrix(width: 2, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));

    await _pumpCanvas(tester, matrix: matrix, width: 20, height: 10);

    final pixels = await _readPixels(tester, 20);
    for (final point in const [
      (0, 0),
      (9, 0),
      (0, 9),
      (9, 9),
      (5, 5),
    ]) {
      _expectArgb(pixels, 20, point.$1, point.$2, _amber);
    }
    _expectArgb(pixels, 20, 10, 0, PixelColors.pixelOff.toARGB32());
    _expectArgb(pixels, 20, 19, 9, PixelColors.pixelOff.toARGB32());
  });

  testWidgets('a positive gap insets the square instead of drawing a dot',
      (tester) async {
    final matrix = PixelMatrix(width: 2, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));
    matrix.setPixel(1, 0, const Color(_amber));

    await _pumpCanvas(
      tester,
      matrix: matrix,
      width: 20,
      height: 10,
      pixelGap: 2,
    );

    expect(find.byType(CustomPaint), isNot(paints..circle()));
    expect(
      find.byType(CustomPaint),
      paints
        ..rect(rect: const Rect.fromLTWH(2, 2, 6, 6))
        ..rect(rect: const Rect.fromLTWH(12, 2, 6, 6)),
    );

    final pixels = await _readPixels(tester, 20);
    _expectArgb(pixels, 20, 0, 0, 0x00000000);
    _expectArgb(pixels, 20, 2, 2, _amber);
    _expectArgb(pixels, 20, 7, 7, _amber);
    _expectArgb(pixels, 20, 8, 5, 0x00000000);
    _expectArgb(pixels, 20, 11, 5, 0x00000000);
    _expectArgb(pixels, 20, 12, 2, _amber);
  });

  testWidgets('fractional edges stay fully on or fully off', (tester) async {
    final matrix = PixelMatrix(width: 1, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));

    await _pumpCanvas(tester, matrix: matrix, width: 11, height: 10);

    final pixels = await _readPixels(tester, 11);
    var lit = 0;
    var clear = 0;
    for (var y = 0; y < 10; y++) {
      for (var x = 0; x < 11; x++) {
        final argb = _argbAt(pixels, 11, x, y);
        if (argb == _amber) {
          lit++;
        } else if (argb == 0x00000000) {
          clear++;
        } else {
          fail(
            'Blended pixel at ($x, $y): '
            '0x${argb.toRadixString(16).padLeft(8, '0')}',
          );
        }
      }
    }
    expect(lit, greaterThan(0));
    expect(clear, greaterThan(0));
  });

  testWidgets('main clock uses the settings gap, including a legacy 2.0',
      (tester) async {
    await _pumpMainClock(tester, const {'pixelGap': 2.0});
    expect(tester.widget<PixelCanvas>(find.byType(PixelCanvas)).pixelGap, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('main clock keeps a saved thin gap', (tester) async {
    await _pumpMainClock(tester, const {'pixelGap': 0.5});
    expect(tester.widget<PixelCanvas>(find.byType(PixelCanvas)).pixelGap, 0.5);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Future<void> _pumpMainClock(
  WidgetTester tester,
  Map<String, Object> settings,
) async {
  StorageService.debugClearCache();
  SharedPreferences.setMockInitialValues({
    'app_settings': jsonEncode(settings),
  });
  await tester.pumpWidget(const ProviderScope(child: PixelThingsApp()));
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 20)),
  );
  await tester.pump();
}

Future<void> _pumpCanvas(
  WidgetTester tester, {
  required PixelMatrix matrix,
  required double width,
  required double height,
  double? pixelGap,
}) {
  return tester.pumpWidget(
    Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: const Key('pixel-canvas-boundary'),
        child: SizedBox(
          width: width,
          height: height,
          child: pixelGap == null
              ? PixelCanvas(matrix: matrix)
              : PixelCanvas(matrix: matrix, pixelGap: pixelGap),
        ),
      ),
    ),
  );
}

Future<Uint8List> _readPixels(WidgetTester tester, int width) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('pixel-canvas-boundary')),
  );
  final image = await tester.runAsync(
    () => boundary.toImage(pixelRatio: 1),
  );
  final data = await tester.runAsync(
    () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  expect(image!.width, width);
  return data!.buffer.asUint8List();
}

int _argbAt(Uint8List bytes, int width, int x, int y) {
  final i = (y * width + x) * 4;
  return (bytes[i + 3] << 24) |
      (bytes[i] << 16) |
      (bytes[i + 1] << 8) |
      bytes[i + 2];
}

void _expectArgb(Uint8List bytes, int width, int x, int y, int argb) {
  final actual = _argbAt(bytes, width, x, y);
  expect(
    actual.toRadixString(16),
    argb.toRadixString(16),
    reason: 'pixel ($x, $y)',
  );
}

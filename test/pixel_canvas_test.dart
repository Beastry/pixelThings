import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/app.dart';
import 'package:pixel_things/core/fonts/pixel_font.dart';
import 'package:pixel_things/core/models/app_settings.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/core/utils/color_utils.dart';
import 'package:pixel_things/platform/storage_service.dart';
import 'package:pixel_things/providers/app_state.dart';
import 'package:pixel_things/screens/settings_screen.dart';
import 'package:pixel_things/widgets/pixel_canvas.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _amber = 0xFFFFAA00;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cell size and gap default to 6 and 1 device pixels', () {
    const settings = AppSettings();
    expect(settings.cellSize, 6);
    expect(settings.cellGap, 1);
    expect(AppSettings.fromJson(const {}).cellSize, 6);
    expect(AppSettings.fromJson(const {}).cellGap, 1);
    final canvas = PixelCanvas(matrix: PixelMatrix(width: 1, height: 1));
    expect(canvas.cellSize, 6);
    expect(canvas.cellGap, 1);
  });

  test('saved cell size and gap round-trip inside their ranges', () {
    final loaded = AppSettings.fromJson(const {
      'cellSize': 8,
      'cellGap': 0,
      'showSeconds': false,
    });
    expect(loaded.cellSize, 8);
    expect(loaded.cellGap, 0);
    expect(loaded.showSeconds, isFalse);
    final again = AppSettings.fromJson(loaded.toJson());
    expect(again.cellSize, 8);
    expect(again.cellGap, 0);

    expect(AppSettings.fromJson(const {'cellSize': 99}).cellSize, 16);
    expect(AppSettings.fromJson(const {'cellSize': 1}).cellSize, 4);
    expect(AppSettings.fromJson(const {'cellGap': 40}).cellGap, 8);
    expect(AppSettings.fromJson(const {'cellGap': -2}).cellGap, 0);
  });

  test('the old circle inset of 2.0 is not the device-pixel gutter', () {
    final loaded = AppSettings.fromJson(const {'pixelGap': 2.0});
    expect(loaded.pixelGap, 0);
    expect(loaded.cellGap, 1);
    expect(loaded.cellSize, 6);
    expect(AppSettings.fromJson(loaded.toJson()).cellGap, 1);

    final kept = AppSettings.fromJson(const {
      'pixelGap': 2.0,
      'cellSize': 10,
      'cellGap': 3,
    });
    expect(kept.cellSize, 10);
    expect(kept.cellGap, 3);
    expect(kept.pixelGap, 0);
  });

  testWidgets('squares stay hard-edged with a 1 device-pixel gutter',
      (tester) async {
    final matrix = PixelMatrix(width: 2, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));
    matrix.setPixel(1, 0, const Color(_amber));

    await _pumpCanvas(
      tester,
      matrix: matrix,
      width: 13,
      height: 6,
      cellSize: 6,
      cellGap: 1,
    );

    expect(find.byType(CustomPaint), isNot(paints..circle()));
    expect(
      find.byType(CustomPaint),
      paints
        ..rect(rect: const Rect.fromLTWH(0, 0, 6, 6))
        ..rect(rect: const Rect.fromLTWH(7, 0, 6, 6)),
    );

    final pixels = await _readPixels(tester, 13);
    for (var y = 0; y < 6; y++) {
      for (var x = 0; x < 6; x++) {
        _expectArgb(pixels, 13, x, y, _amber);
        _expectArgb(pixels, 13, x + 7, y, _amber);
      }
      _expectArgb(pixels, 13, 6, y, 0x00000000);
    }
  });

  testWidgets('a gap of 0 packs neighboring squares flush', (tester) async {
    final matrix = PixelMatrix(width: 2, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));
    matrix.setPixel(1, 0, const Color(_amber));

    await _pumpCanvas(
      tester,
      matrix: matrix,
      width: 12,
      height: 6,
      cellSize: 6,
      cellGap: 0,
    );

    final pixels = await _readPixels(tester, 12);
    for (var y = 0; y < 6; y++) {
      for (var x = 0; x < 12; x++) {
        _expectArgb(pixels, 12, x, y, _amber);
      }
    }
  });

  testWidgets('an off cell is the off color and corners stay lit',
      (tester) async {
    final matrix = PixelMatrix(width: 2, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));

    await _pumpCanvas(
      tester,
      matrix: matrix,
      width: 13,
      height: 6,
      cellSize: 6,
      cellGap: 1,
    );

    final pixels = await _readPixels(tester, 13);
    for (final point in const [(0, 0), (5, 0), (0, 5), (5, 5)]) {
      _expectArgb(pixels, 13, point.$1, point.$2, _amber);
    }
    _expectArgb(pixels, 13, 7, 0, PixelColors.pixelOff.toARGB32());
    _expectArgb(pixels, 13, 12, 5, PixelColors.pixelOff.toARGB32());
    _expectArgb(pixels, 13, 6, 0, 0x00000000);
  });

  testWidgets('cell edges land on device pixels at a 2x ratio', (tester) async {
    final matrix = PixelMatrix(width: 2, height: 1);
    matrix.setPixel(0, 0, const Color(_amber));
    matrix.setPixel(1, 0, const Color(_amber));

    await _pumpCanvas(
      tester,
      matrix: matrix,
      width: 13,
      height: 6,
      cellSize: 6,
      cellGap: 1,
      devicePixelRatio: 2,
    );

    final pixels = await _readPixels(tester, 26, pixelRatio: 2);
    for (final point in const [(6, 3), (11, 8), (13, 3), (18, 8)]) {
      _expectArgb(pixels, 26, point.$1, point.$2, _amber);
    }
    _expectArgb(pixels, 26, 5, 3, 0x00000000);
    _expectArgb(pixels, 26, 12, 3, 0x00000000);
    _expectArgb(pixels, 26, 12, 8, 0x00000000);
    _expectArgb(pixels, 26, 19, 3, 0x00000000);
  });

  testWidgets('main clock uses cell size and gap, not the old 2.0 inset',
      (tester) async {
    await _pumpMainClock(tester, const {'pixelGap': 2.0});
    final legacy = tester.widget<PixelCanvas>(find.byType(PixelCanvas));
    expect(legacy.cellSize, 6);
    expect(legacy.cellGap, 1);
    expect(legacy.matrix.height, greaterThanOrEqualTo(PixelFont.largeCharHeight));
    await tester.pumpWidget(const SizedBox.shrink());

    await _pumpMainClock(tester, const {'cellSize': 8, 'cellGap': 0});
    final custom = tester.widget<PixelCanvas>(find.byType(PixelCanvas));
    expect(custom.cellSize, 8);
    expect(custom.cellGap, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('settings lists cell size and cell gap', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 2400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    StorageService.debugClearCache();
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: SettingsScreen(onBack: _noop)),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('CELL SIZE'), findsOneWidget);
    expect(find.text('CELL GAP'), findsOneWidget);
    expect(find.text('6 px'), findsOneWidget);
    expect(find.text('1 px'), findsOneWidget);
  });

  testWidgets(
      'a fine grid scales the large face and a short grid does not clip it',
      (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await tester.pump(const Duration(milliseconds: 500));

    state.updateMatrixSize(114, 46);
    final tall = _amberBounds(state.matrix);
    expect(tall.minY, greaterThanOrEqualTo(0));
    expect(tall.maxY, lessThan(state.matrix.height));
    expect(tall.maxY - tall.minY + 1, greaterThanOrEqualTo(24));
    expect(_hasSolidBlock(state.matrix, 2), isTrue);

    state.updateMatrixSize(32, 10);
    final short = _amberBounds(state.matrix);
    expect(short.maxY, lessThan(10));
    expect(
      short.maxY - short.minY + 1,
      lessThanOrEqualTo(PixelFont.charHeight),
    );
  });
}

void _noop() {}

Future<void> _pumpMainClock(
  WidgetTester tester,
  Map<String, Object> settings,
) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 400);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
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
  required int cellSize,
  required int cellGap,
  double devicePixelRatio = 1,
}) {
  return tester.pumpWidget(
    Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: const Key('pixel-canvas-boundary'),
        child: SizedBox(
          width: width,
          height: height,
          child: PixelCanvas(
            matrix: matrix,
            cellSize: cellSize,
            cellGap: cellGap,
            devicePixelRatio: devicePixelRatio,
          ),
        ),
      ),
    ),
  );
}

Future<Uint8List> _readPixels(
  WidgetTester tester,
  int width, {
  double pixelRatio = 1,
}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('pixel-canvas-boundary')),
  );
  final image = await tester.runAsync(
    () => boundary.toImage(pixelRatio: pixelRatio),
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

({int minY, int maxY}) _amberBounds(PixelMatrix matrix) {
  var minY = matrix.height;
  var maxY = -1;
  for (var y = 0; y < matrix.height; y++) {
    for (var x = 0; x < matrix.width; x++) {
      if (matrix.getPixel(x, y).toARGB32() == _amber) {
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  expect(maxY, greaterThanOrEqualTo(0), reason: 'clock drew no amber pixels');
  return (minY: minY, maxY: maxY);
}

bool _hasSolidBlock(PixelMatrix matrix, int size) {
  for (var y = 0; y <= matrix.height - size; y++) {
    for (var x = 0; x <= matrix.width - size; x++) {
      var solid = true;
      for (var dy = 0; dy < size && solid; dy++) {
        for (var dx = 0; dx < size; dx++) {
          if (matrix.getPixel(x + dx, y + dy).toARGB32() != _amber) {
            solid = false;
            break;
          }
        }
      }
      if (solid) return true;
    }
  }
  return false;
}

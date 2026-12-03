import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/fonts/pixel_font.dart';
import 'package:pixel_things/core/models/display_module.dart';

void main() {
  test('default settings enable only date/time and keep a stable order', () {
    final settings = ModuleSettings.defaultSettings();

    expect(settings.modules, hasLength(ModuleType.values.length));
    expect(settings.enabledModules.map((module) => module.type), [ModuleType.dateTime]);
    expect(
      settings.modules.map((module) => module.order).toSet(),
      hasLength(ModuleType.values.length),
    );
  });

  test('toggling off and on restores the arranged order', () {
    var settings = ModuleSettings.defaultSettings();
    settings = settings
        .toggleModule(ModuleType.customText)
        .toggleModule(ModuleType.weather)
        .reorderModule(ModuleType.customText, 0);

    final orderBefore = settings.modules
        .map((module) => '${module.type.name}:${module.order}')
        .toList();

    settings = settings.toggleModule(ModuleType.customText);
    expect(settings.enabledModules.map((module) => module.type), isNot(contains(ModuleType.customText)));

    settings = settings.toggleModule(ModuleType.customText);
    expect(
      settings.modules.map((module) => '${module.type.name}:${module.order}').toList(),
      orderBefore,
    );
    expect(
      settings.enabledModules.map((module) => module.type).first,
      ModuleType.customText,
    );
  });

  test('order and enabled flags survive json reload', () {
    var settings = ModuleSettings.defaultSettings()
        .toggleModule(ModuleType.weather)
        .toggleModule(ModuleType.customText);
    settings = settings.reorderModule(ModuleType.weather, 0);

    final restored = ModuleSettings.fromJson(settings.toJson());

    expect(
      restored.enabledModules.map((module) => module.type).toList(),
      settings.enabledModules.map((module) => module.type).toList(),
    );
    expect(restored.getModule(ModuleType.weather)!.order, 0);
    expect(restored.getModule(ModuleType.dateTime)!.enabled, isTrue);
  });

  test('missing modules from an older save are appended disabled', () {
    const partial = ModuleSettings(modules: [
      ModuleState(type: ModuleType.dateTime, enabled: true, order: 0),
      ModuleState(type: ModuleType.battery, enabled: true, order: 1),
    ]);

    final restored = ModuleSettings.fromJson(partial.toJson());

    expect(restored.getModule(ModuleType.weather)!.enabled, isFalse);
    expect(restored.getModule(ModuleType.weather)!.order, greaterThan(1));
    expect(restored.enabledModules.map((module) => module.type), [
      ModuleType.dateTime,
      ModuleType.battery,
    ]);
  });

  test('module fallback text stays visible in the pixel font', () {
    for (final text in ['SET UID', 'SET USER', 'SET SYM', 'SET TXT', 'SET CD', 'DEMO 22°', 'DEMO +2.6', 'NO NET', 'NO BAT', 'NO MOD', 'ERR']) {
      final sanitized = PixelFont.sanitizeSmall(text);
      expect(sanitized, isNot('---'));
      final matrix = PixelFont.renderSmallText(sanitized, const Color(0xFF00CCFF));
      var lit = 0;
      for (var y = 0; y < matrix.height; y++) {
        for (var x = 0; x < matrix.width; x++) {
          if (matrix.getPixel(x, y).opacity > 0 && matrix.getPixel(x, y).value != 0xFF000000) {
            lit++;
          }
        }
      }
      expect(lit, greaterThan(0), reason: text);
    }
  });
}

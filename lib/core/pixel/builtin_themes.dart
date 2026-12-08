import 'package:flutter/material.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

/// Studio grid used by hand-draw. Built-in themes sit on this same grid.
const int builtinThemeGridWidth = 32;
const int builtinThemeGridHeight = 16;

/// Saved-art source for a piece adopted from the built-in catalog.
const String builtinThemeSource = '内置主题';

/// Card title in the pixel art studio.
const String builtinThemesEntryTitle = '内置主题';

/// Short card description beside hand-draw, upload, AI, and share.
const String builtinThemesEntryDescription =
    'Holiday, season, and ornament art';

/// Explanation on the built-in themes screen.
const String builtinThemesIntro =
    'Built-in pieces for holidays, seasons, and decoration. '
    'Each one uses the studio 32×16 grid and the 16-color palette. '
    'Adopt one and it stays with your other pixel art for this session.';

/// One built-in piece. Pixels are palette indexes written as rows.
class BuiltinTheme {
  final String id;
  final String title;
  final String summary;
  final String group;
  final int width;
  final int height;
  final List<Color> pixels;

  BuiltinTheme({
    required this.id,
    required this.title,
    required this.summary,
    required this.group,
    required this.width,
    required this.height,
    required List<Color> pixels,
  }) : pixels = List<Color>.unmodifiable(pixels);

  /// A session copy. Editing the copy does not change the catalog.
  SavedPixelArt toSavedArt() {
    return SavedPixelArt(
      title: title,
      source: builtinThemeSource,
      width: width,
      height: height,
      pixels: List<Color>.from(pixels),
    );
  }
}

/// Holiday, season, and ornament pieces shipped with the studio.
final List<BuiltinTheme> builtinThemes = List<BuiltinTheme>.unmodifiable(
  _loadBuiltinThemes(),
);

List<BuiltinTheme> _loadBuiltinThemes() {
  final themes = <BuiltinTheme>[
    _theme(
      id: 'spring-meadow',
      title: '春日花田',
      summary: 'Spring meadow',
      group: 'SEASON',
      rows: const [
        '0000000000000000000000000000e000',
        '000000000000000000000000000eee00',
        '00000000000000000000000000ee3ee0',
        '000888000000088800000088800eee00',
        '0088888000008888800008888800e000',
        '0088e880000088e88000088e88000000',
        '00088800000008880000008880000000',
        '00007000000000700000000700000000',
        '00007000000000700000000700000000',
        '00077700000007770000007770000000',
        '00707070000070707000070707000000',
        '00007000000000700000000700000000',
        '00007000000000700000000700000000',
        '77777777777777777777777777777777',
        '75757575757575757575757575757575',
        '65565565565565565565565565565565',
      ],
    ),
    _theme(
      id: 'mid-autumn-lantern',
      title: '中秋灯月',
      summary: 'Mid-autumn moon and lantern',
      group: 'HOLIDAY',
      rows: const [
        '11111111111111111111111111111111',
        '12111111111111111111112111111111',
        '11111111111111111121114111111111',
        '11112111e11111111111144411111111',
        '111111eeeee111111111888881111121',
        '11111e33eeee111111118e8e81111111',
        '11111e3eeeee11111111888881211111',
        '1111eeeeeeeee11111118e8e81111111',
        '11111eeeeeee11111111888881111111',
        '11111eeeeeee11111111188811111111',
        '111111eeeee111111111114111111111',
        '11111111e11111111111118111111111',
        '11111111111111111111181811111111',
        '11111111111111111111118111111111',
        '11111111111111111111111111111111',
        '11111111111111111111111111111111',
      ],
    ),
    _theme(
      id: 'winter-pine',
      title: '冬日松雪',
      summary: 'Winter pines in snow',
      group: 'SEASON',
      rows: const [
        '11111111111111111111111111111111',
        '11c11111111111bab11111111111bab1',
        '1111111c1a1111aaa11111111111aaa1',
        '11111111a7a111bab1111111c111bab1',
        '111a111a777a111111117a7111111111',
        '11111111a7a11111111a777a11111111',
        '1111111a777ab1111111a7a111111111',
        '111111a77777a111111a777a11bab1a1',
        '111111111f11111111a77777a1aaa111',
        '111111111f11111111111f1111bab111',
        '11111111fff1111111111f1111111111',
        '11111111111111111111fff11111a111',
        '11111111111111111111111111111111',
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        'baabaabaabaabaabaabaabaabaabaaba',
        'abababababababababababababababab',
      ],
    ),
    _theme(
      id: 'new-year-fireworks',
      title: '新年烟花',
      summary: 'New year fireworks',
      group: 'HOLIDAY',
      rows: const [
        '00000000000000000000000000000000',
        '00000000000000303030000000000000',
        '00008080800000033300000000000000',
        '0000088800000333e333000090909000',
        '000888e8880000033300000009990000',
        '00000888000000303030000999a99900',
        '00008080800000000000000009990000',
        '00000000070707005000000090909000',
        '00000060007770005000404040000000',
        '00000060777e77705000044400900000',
        '0000006000777000500444e444900000',
        '00000060070707005000044400900000',
        '00cc0060000000000022404040900000',
        '00cc0050ccc00000002200000090ccc0',
        'dddddddddddddddddddddddddddddddd',
        '11111111111111111111111111111111',
      ],
    ),
    _theme(
      id: 'geometric-ornament',
      title: '几何纹样',
      summary: 'Geometric ornament',
      group: 'ORNAMENT',
      rows: const [
        '44444444444444444444444444444444',
        '46666666666666666666666666666664',
        '46000000000000000000000000000064',
        '46000800000300000800000300008064',
        '46008680003630008680003630086864',
        '46000800000300000800000300008064',
        '4600000000000000e000000000000064',
        '460003000008000eee00000800003064',
        '46003630008680ee3ee0008680036364',
        '460003000008000eee00000800003064',
        '4600000000000000e000000000000064',
        '46000800000300000800000300008064',
        '46008680003630008680003630086864',
        '46000800000300000800000300008064',
        '46666666666666666666666666666664',
        '44444444444444444444444444444444',
      ],
    ),
  ];

  final ids = <String>{};
  for (final theme in themes) {
    if (!ids.add(theme.id)) {
      throw StateError('Duplicate built-in theme id ${theme.id}');
    }
    if (theme.group != 'SEASON' &&
        theme.group != 'HOLIDAY' &&
        theme.group != 'ORNAMENT') {
      throw StateError('${theme.id} has an unknown group ${theme.group}');
    }
  }
  if (themes.length < 4) {
    throw StateError('Need at least 4 built-in themes');
  }
  return themes;
}

BuiltinTheme _theme({
  required String id,
  required String title,
  required String summary,
  required String group,
  required List<String> rows,
}) {
  final pixels = _pixelsFromPaletteRows(rows);
  return BuiltinTheme(
    id: id,
    title: title,
    summary: summary,
    group: group,
    width: builtinThemeGridWidth,
    height: builtinThemeGridHeight,
    pixels: pixels,
  );
}

/// Each character is a hex index into [PixelPalette.fullPalette].
List<Color> _pixelsFromPaletteRows(List<String> rows) {
  if (rows.length != builtinThemeGridHeight) {
    throw StateError(
      'Expected $builtinThemeGridHeight rows, got ${rows.length}',
    );
  }
  final pixels = <Color>[];
  for (final row in rows) {
    if (row.length != builtinThemeGridWidth) {
      throw StateError(
        'Expected width $builtinThemeGridWidth, got ${row.length}',
      );
    }
    for (var i = 0; i < row.length; i++) {
      final index = int.tryParse(row[i], radix: 16);
      if (index == null || index >= PixelPalette.fullPalette.length) {
        throw StateError('Palette index out of range at "${row[i]}"');
      }
      pixels.add(PixelPalette.fullPalette[index]);
    }
  }
  return pixels;
}

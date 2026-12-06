import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/pixel/builtin_themes.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/screens/builtin_themes_screen.dart';
import 'package:pixel_things/screens/pixel_art_studio.dart';

void main() {
  setUp(() {
    PixelArtLibrary.instance.items.clear();
  });

  tearDown(() {
    PixelArtLibrary.instance.items.clear();
  });

  test('catalog lists palette-aligned themes on the studio grid', () {
    expect(builtinThemes.length, greaterThanOrEqualTo(4));
    expect(builtinThemes.map((theme) => theme.id).toList(), [
      'spring-meadow',
      'mid-autumn-lantern',
      'winter-pine',
      'new-year-fireworks',
      'geometric-ornament',
    ]);

    final allowedGroups = {'SEASON', 'HOLIDAY', 'ORNAMENT'};
    for (final theme in builtinThemes) {
      expect(allowedGroups, contains(theme.group));
      expect(theme.width, builtinThemeGridWidth);
      expect(theme.height, builtinThemeGridHeight);
      expect(theme.pixels, hasLength(theme.width * theme.height));
      for (final pixel in theme.pixels) {
        expect(PixelPalette.fullPalette.contains(pixel), isTrue);
      }
    }

    for (var i = 0; i < builtinThemes.length; i++) {
      for (var j = i + 1; j < builtinThemes.length; j++) {
        expect(
          builtinThemes[i].pixels,
          isNot(builtinThemes[j].pixels),
          reason: '${builtinThemes[i].id} duplicates ${builtinThemes[j].id}',
        );
      }
    }
  });

  test('adopting one built-in theme stores a palette copy', () {
    final theme = builtinThemes.firstWhere(
      (item) => item.id == 'spring-meadow',
    );
    final library = PixelArtLibrary.instance;

    library.adopt(theme.toSavedArt());

    expect(library.items, hasLength(1));
    final saved = library.items.single;
    expect(saved.title, '春日花田');
    expect(saved.source, builtinThemeSource);
    expect(saved.source, '内置主题');
    expect(saved.width, theme.width);
    expect(saved.height, theme.height);
    expect(saved.pixels, theme.pixels);
    expect(identical(saved.pixels, theme.pixels), isFalse);

    final original = theme.pixels.first;
    saved.pixels[0] = original == PixelPalette.accentRed
        ? PixelPalette.accentBlue
        : PixelPalette.accentRed;
    expect(theme.pixels.first, original);
    for (final pixel in saved.pixels) {
      expect(PixelPalette.fullPalette.contains(pixel), isTrue);
    }
  });

  test('built-in theme copy stays neutral', () {
    final copy = [
      builtinThemesEntryTitle,
      builtinThemesEntryDescription,
      builtinThemesIntro,
      builtinThemeSource,
      'Built-in themes',
      for (final theme in builtinThemes) ...[
        theme.title,
        theme.summary,
        theme.group,
      ],
    ].join('\n');

    for (final phrase in [
      '联名',
      '官方合作',
      '授权',
      'collaboration',
      'partner',
      'licensed',
    ]) {
      expect(
        copy.toLowerCase().contains(phrase.toLowerCase()),
        isFalse,
        reason: phrase,
      );
    }
    expect(builtinThemesEntryTitle, '内置主题');
    expect(builtinThemesIntro, contains('32×16'));
    expect(builtinThemesIntro, contains('16-color palette'));
  });

  testWidgets('studio lists built-in themes and adopting one saves it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final library = PixelArtLibrary.detached();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pixelArtLibraryProvider.overrideWith((ref) => library),
        ],
        child: MaterialApp(home: PixelArtStudio(onBack: () {})),
      ),
    );

    expect(find.text('HAND DRAW'), findsOneWidget);
    expect(find.text('UPLOAD IMAGE'), findsOneWidget);
    expect(find.text('AI GENERATE'), findsOneWidget);
    expect(find.text('COMMUNITY'), findsOneWidget);
    expect(find.text('CO-CREATE'), findsOneWidget);
    expect(find.text('内置主题'), findsOneWidget);
    expect(find.text('THEMED'), findsNothing);
    expect(find.textContaining('collaboration'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('内置主题'));
    await tester.pumpAndSettle();

    expect(find.text('Built-in themes'), findsOneWidget);
    expect(find.textContaining('16-color palette'), findsOneWidget);
    expect(find.textContaining('联名'), findsNothing);
    expect(find.textContaining('官方合作'), findsNothing);
    expect(find.textContaining('授权'), findsNothing);
    expect(tester.takeException(), isNull);

    for (final theme in builtinThemes) {
      await tester.scrollUntilVisible(find.text(theme.title), 300);
      expect(find.text(theme.title), findsOneWidget);
    }

    final adopt = find.byKey(const Key('adopt-mid-autumn-lantern'));
    await tester.scrollUntilVisible(adopt, 300);
    await tester.tap(adopt);
    await tester.pump();

    expect(library.items, hasLength(1));
    final saved = library.items.single;
    final theme = builtinThemes.firstWhere(
      (item) => item.id == 'mid-autumn-lantern',
    );
    expect(saved.title, '中秋灯月');
    expect(saved.source, '内置主题');
    expect(saved.width, builtinThemeGridWidth);
    expect(saved.height, builtinThemeGridHeight);
    expect(saved.pixels, theme.pixels);
    for (final pixel in saved.pixels) {
      expect(PixelPalette.fullPalette.contains(pixel), isTrue);
    }

    await tester.tap(find.text('BACK'));
    await tester.pumpAndSettle();

    expect(find.text('中秋灯月'), findsOneWidget);
    expect(find.textContaining('内置主题'), findsWidgets);
    expect(find.textContaining('32x16'), findsOneWidget);
    expect(find.text('NO SAVED ART YET'), findsNothing);
    expect(find.text('HAND DRAW'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('built-in themes screen fits a phone and a wide window', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final library = PixelArtLibrary.detached();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pixelArtLibraryProvider.overrideWith((ref) => library),
        ],
        child: MaterialApp(home: BuiltinThemesScreen(onBack: () {})),
      ),
    );

    expect(find.text('内置主题'), findsOneWidget);
    expect(find.text('春日花田'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final theme in builtinThemes) {
      await tester.scrollUntilVisible(find.text(theme.title), 300);
      expect(find.text(theme.title), findsOneWidget);
    }
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.byKey(const Key('adopt-geometric-ornament')),
      300,
    );
    await tester.tap(find.byKey(const Key('adopt-geometric-ornament')));
    await tester.pump();

    final saved = library.items.single;
    expect(saved.title, '几何纹样');
    expect(saved.source, '内置主题');
    expect(
      saved.pixels,
      builtinThemes
          .firstWhere((theme) => theme.id == 'geometric-ornament')
          .pixels,
    );

    await tester.binding.setSurfaceSize(const Size(1200, 800));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}

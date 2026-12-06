import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/screens/community_screen.dart';
import 'package:pixel_things/screens/pixel_art_studio.dart';

void main() {
  late PixelArtLibrary library;

  setUp(() {
    library = PixelArtLibrary();
  });

  Widget host(Widget home) {
    return ProviderScope(
      overrides: [
        pixelArtLibraryProvider.overrideWith((ref) => library),
      ],
      child: MaterialApp(home: home),
    );
  }

  testWidgets('community card browses the sample catalog and adopts into My Pixel Art', (tester) async {
    await tester.pumpWidget(host(const PixelArtStudio(onBack: _noop)));

    await tester.tap(find.text('COMMUNITY'));
    await tester.pumpAndSettle();

    expect(find.text('AMBER SUN'), findsOneWidget);
    expect(find.text('GREEN SPROUT'), findsOneWidget);
    expect(find.text('NOTHING TO SHARE'), findsOneWidget);
    expect(find.textContaining('nothing was requested'), findsOneWidget);

    await tester.tap(find.byKey(const Key('community-adopt-amber-sun')));
    await tester.pump();
    expect(find.text('Added AMBER SUN to My Pixel Art.'), findsOneWidget);
    expect(library.items.single.source, 'community');
    expect(library.items.single.width, 8);
    expect(library.items.single.height, 8);

    await tester.tap(find.text('BACK'));
    await tester.pumpAndSettle();

    expect(find.text('AMBER SUN'), findsOneWidget);
    expect(find.textContaining('COMMUNITY  8x8'), findsOneWidget);
  });

  testWidgets('PX1 paste still adopts and a bad code does not', (tester) async {
    await tester.pumpWidget(host(CommunityScreen(onBack: () {})));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('community-share-code')), 'not-a-code');
    await tester.tap(find.text('ADOPT CODE'));
    await tester.pump();
    expect(find.text('That code does not match the palette and grid.'), findsOneWidget);
    expect(library.items, isEmpty);

    final code = encodePixelArt(
      const SavedPixelArt(
        title: 'MINE',
        source: 'hand-draw',
        width: 1,
        height: 1,
        pixels: [PixelPalette.accentRed],
      ),
    );
    await tester.enterText(find.byKey(const Key('community-share-code')), code);
    await tester.tap(find.text('ADOPT CODE'));
    await tester.pump();

    expect(library.items.single.title, 'ADOPTED');
    expect(library.items.single.pixels.single, PixelPalette.accentRed);
    expect(find.text('COPY LATEST CODE'), findsOneWidget);
    expect(find.textContaining('PX1:1x1:'), findsWidgets);

    final copyButton = find.byKey(const Key('community-copy-code'));
    await tester.ensureVisible(copyButton);
    await tester.tap(copyButton);
    await tester.pump();
    // Widget tests keep snackbars on screen for semantics, so the adopt
    // message is still showing and the copy message is queued behind it.
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).hideCurrentSnackBar();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.text('Share code copied.'), findsOneWidget);
  });
}

void _noop() {}

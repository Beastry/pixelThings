import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pixel_things/core/pixel/community_catalog.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled seed matches the palette and grid and can be adopted', () async {
    final works = await loadBundledSeedWorks();
    expect(works.map((work) => work.id), [
      'amber-sun',
      'green-sprout',
      'red-mark',
      'wide-dusk',
    ]);

    for (final work in works) {
      expect(work.validationError, isNull);
      final art = work.toSavedPixelArt();
      expect(art, isNotNull);
      expect(art!.title, work.title);
      expect(art.source, 'community');
      expect(art.width, work.width);
      expect(art.height, work.height);
      expect(art.pixels, hasLength(work.width * work.height));
      for (final pixel in art.pixels) {
        expect(PixelPalette.fullPalette.contains(pixel), isTrue);
      }
      final roundTrip = decodePixelArt(art.toShareCode(), title: work.title);
      expect(roundTrip!.pixels, art.pixels);
    }

    final adopted = works.first.toSavedPixelArt()!;
    final library = PixelArtLibrary();
    library.adopt(adopted);
    expect(library.items.single.title, 'AMBER SUN');
    expect(library.items.single.source, 'community');
  });

  test('catalog rows outside the palette or grid are rejected', () {
    const valid = CommunityWork(
      id: 'ok-dot',
      title: 'OK DOT',
      authorLabel: 'sample',
      width: 1,
      height: 1,
      pixels: '3',
    );
    expect(valid.validationError, isNull);
    expect(valid.toSavedPixelArt()!.pixels.single, PixelPalette.fullPalette[3]);

    CommunityWork broken(String pixels, {int width = 1, int height = 1}) {
      return CommunityWork(
        id: 'bad-dot',
        title: 'BAD DOT',
        authorLabel: 'sample',
        width: width,
        height: height,
        pixels: pixels,
      );
    }

    expect(broken('g').validationError, 'pixels');
    expect(broken('G').validationError, 'pixels');
    expect(broken('33').validationError, 'pixels');
    expect(broken('3', width: 65).validationError, 'width');
    expect(broken('3', height: 33).validationError, 'height');
    expect(broken('3', width: 0).validationError, 'width');
    expect(
      const CommunityWork(
        id: 'Bad',
        title: 'OK DOT',
        authorLabel: 'sample',
        width: 1,
        height: 1,
        pixels: '3',
      ).validationError,
      'id',
    );
    expect(broken('g').toSavedPixelArt(), isNull);
  });

  test('an empty catalog address uses the bundled seed and does not call the network', () async {
    var called = false;
    final client = CommunityCatalogClient(
      baseUrl: '',
      httpClient: MockClient((request) async {
        called = true;
        return http.Response('no', 500);
      }),
    );

    final snapshot = await client.load();

    expect(called, isFalse);
    expect(snapshot.origin, CommunityCatalogOrigin.bundledSeed);
    expect(snapshot.note, contains('nothing was requested'));
    expect(snapshot.works.map((work) => work.id), contains('amber-sun'));
  });

  test('a remote catalog drops invalid works and keeps valid ones', () async {
    final client = CommunityCatalogClient(
      baseUrl: 'http://catalog.test/',
      httpClient: MockClient((request) async {
        expect(request.url, Uri.parse('http://catalog.test/v1/works'));
        expect(request.headers['accept'], 'application/json');
        return http.Response(
          jsonEncode({
            'palette': '16',
            'encoding': 'px1-hex',
            'works': [
              {
                'id': 'ok-dot',
                'title': 'OK DOT',
                'authorLabel': 'sample',
                'width': 1,
                'height': 1,
                'pixels': '9',
              },
              {
                'id': 'bad-dot',
                'title': 'BAD DOT',
                'authorLabel': 'sample',
                'width': 1,
                'height': 1,
                'pixels': 'z',
              },
            ],
          }),
          200,
        );
      }),
    );

    final snapshot = await client.load();

    expect(snapshot.origin, CommunityCatalogOrigin.remote);
    expect(snapshot.works.map((work) => work.id), ['ok-dot']);
    expect(snapshot.note, contains('skipped'));
    expect(snapshot.works.single.toSavedPixelArt()!.pixels.single, PixelPalette.accentBlue);
  });

  test('a failed remote catalog falls back to the bundled samples', () async {
    final client = CommunityCatalogClient(
      baseUrl: 'http://127.0.0.1:9',
      httpClient: MockClient((request) async => http.Response('down', 503)),
    );

    final snapshot = await client.load();

    expect(snapshot.origin, CommunityCatalogOrigin.remoteFellBackToSeed);
    expect(snapshot.note, contains('did not respond'));
    expect(snapshot.works.map((work) => work.id), contains('green-sprout'));
  });

  test('PX1 share codes still round-trip outside the catalog', () {
    const art = SavedPixelArt(
      title: 'MINE',
      source: 'hand-draw',
      width: 2,
      height: 1,
      pixels: [PixelPalette.amberBright, PixelPalette.background],
    );
    final decoded = decodePixelArt(encodePixelArt(art));
    expect(decoded, isNotNull);
    expect(decoded!.pixels, art.pixels);
    expect(decoded.source, 'community');
    expect(decodePixelArt('PX1:2x1:zz'), isNull);
    expect(decodePixelArt('not-a-code'), isNull);
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pixel_things/core/models/app_settings.dart';
import 'package:pixel_things/core/pixel/decode_image_bytes.dart';
import 'package:pixel_things/core/pixel/image_pixelizer.dart';
import 'package:pixel_things/core/pixel/pixel_ai_client.dart';
import 'package:pixel_things/core/pixel/pixel_ai_generator.dart';
import 'package:pixel_things/core/pixel/pixel_ai_types.dart';
import 'package:pixel_things/core/pixel/pixel_art_library.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';
import 'package:pixel_things/platform/pixel_ai_config_store.dart';
import 'package:pixel_things/platform/settings_backup.dart';
import 'package:pixel_things/screens/pixel_ai_screen.dart';
import 'package:pixel_things/screens/pixel_art_studio.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _fixtureKey = 'fixture-api-key';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('image endpoint', () {
    test('resolves a base URL onto images/generations', () {
      expect(
        resolveImagesEndpoint('https://api.openai.com/v1').toString(),
        'https://api.openai.com/v1/images/generations',
      );
      expect(
        resolveImagesEndpoint('https://api.openai.com/v1/').toString(),
        'https://api.openai.com/v1/images/generations',
      );
      expect(
        resolveImagesEndpoint('https://example.test/v1/images/generations').toString(),
        'https://example.test/v1/images/generations',
      );
      expect(
        resolveImagesEndpoint('http://127.0.0.1:8080/v1').toString(),
        'http://127.0.0.1:8080/v1/images/generations',
      );
    });

    test('rejects a base URL that is not http(s) before any request', () async {
      var called = false;
      final api = OpenAiCompatibleImageApi(
        client: MockClient((request) async {
          called = true;
          return http.Response('{}', 500);
        }),
      );

      await expectLater(
        api.generate(
          baseUrl: 'not a url',
          apiKey: _fixtureKey,
          model: 'dall-e-2',
          prompt: 'red square',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.message,
            'message',
            contains('http(s)'),
          ),
        ),
      );
      expect(called, isFalse);
    });

    test('posts the prompt and pixel-ready image bytes', () async {
      final client = MockClient((request) async {
        expect(request.url.toString(), 'https://example.test/v1/images/generations');
        expect(request.headers['authorization'], 'Bearer $_fixtureKey');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['prompt'], 'red square');
        expect(body['model'], 'custom-model');
        expect(body['n'], 1);
        expect(body['size'], '1024x1024');
        expect(body['response_format'], 'b64_json');
        return http.Response(
          jsonEncode({
            'data': [
              {'b64_json': base64Encode([9, 8, 7])},
            ],
          }),
          200,
        );
      });

      final bytes = await OpenAiCompatibleImageApi(client: client).generate(
        baseUrl: 'https://example.test/v1',
        apiKey: _fixtureKey,
        model: 'custom-model',
        prompt: 'red square',
      );
      expect(bytes, [9, 8, 7]);
    });

    test('retries once when the endpoint rejects response_format', () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls += 1;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (calls == 1) {
          expect(body.containsKey('response_format'), isTrue);
          return http.Response(
            jsonEncode({
              'error': {'message': "Unknown parameter: 'response_format'."},
            }),
            400,
          );
        }
        expect(body.containsKey('response_format'), isFalse);
        return http.Response(
          jsonEncode({
            'data': [
              {'b64_json': base64Encode([7, 7, 7])},
            ],
          }),
          200,
        );
      });

      final bytes = await OpenAiCompatibleImageApi(client: client).generate(
        baseUrl: 'https://example.test/v1',
        apiKey: _fixtureKey,
        model: '',
        prompt: 'red square',
      );
      expect(bytes, [7, 7, 7]);
      expect(calls, 2);
    });

    test('downloads a returned image URL without sending the API key', () async {
      var calls = 0;
      final client = MockClient((request) async {
        calls += 1;
        if (calls == 1) {
          return http.Response(
            jsonEncode({
              'data': [
                {'url': 'https://cdn.example.test/pixel.png'},
              ],
            }),
            200,
          );
        }
        expect(request.url.host, 'cdn.example.test');
        expect(request.headers['authorization'], isNull);
        expect(request.headers.values.join(' '), isNot(contains(_fixtureKey)));
        return http.Response.bytes([4, 5, 6], 200);
      });

      final bytes = await OpenAiCompatibleImageApi(client: client).generate(
        baseUrl: 'https://example.test/v1',
        apiKey: _fixtureKey,
        model: 'dall-e-2',
        prompt: 'red square',
      );
      expect(bytes, [4, 5, 6]);
      expect(calls, 2);
    });

    test('HTTP failure redacts the key and does not return an image', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': {'message': 'invalid key $_fixtureKey'},
          }),
          401,
        );
      });

      PixelAiException? failure;
      try {
        await OpenAiCompatibleImageApi(client: client).generate(
          baseUrl: 'https://example.test/v1',
          apiKey: _fixtureKey,
          model: 'dall-e-2',
          prompt: 'red square',
        );
      } on PixelAiException catch (error) {
        failure = error;
      }

      expect(failure, isNotNull);
      expect(failure!.kind, PixelAiFailureKind.requestFailed);
      expect(failure.message, contains('HTTP 401'));
      expect(failure.message, contains('[redacted]'));
      expect(failure.message, isNot(contains(_fixtureKey)));
      expect(failure.message, contains('Nothing was saved'));
    });

    test('a network error is a retryable failure', () async {
      final api = OpenAiCompatibleImageApi(client: _DownClient());
      await expectLater(
        api.generate(
          baseUrl: 'https://example.test/v1',
          apiKey: _fixtureKey,
          model: 'dall-e-2',
          prompt: 'red square',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.message,
            'message',
            allOf(contains('Could not reach'), isNot(contains(_fixtureKey))),
          ),
        ),
      );
    });

    test('a response without an image is a failure', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'data': <Object>[]}), 200);
      });
      await expectLater(
        OpenAiCompatibleImageApi(client: client).generate(
          baseUrl: 'https://example.test/v1',
          apiKey: _fixtureKey,
          model: 'dall-e-2',
          prompt: 'red square',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.message,
            'message',
            contains('did not include an image'),
          ),
        ),
      );
    });
  });

  group('pixelize model output', () {
    test('configured generation uses the upload pixelizer and stays on the palette', () async {
      const width = 2;
      const height = 2;
      final rgba = _solidRgba(width, height, 220, 20, 10);
      final expected = ImagePixelizer.pixelizeRgba(
        rgba: rgba,
        sourceWidth: width,
        sourceHeight: height,
        outWidth: 32,
        outHeight: 16,
      );
      final api = _FakeApi(bytes: Uint8List.fromList([1]));
      final generator = PixelAiGenerator(
        api: api,
        decode: (bytes) async => DecodedRaster(
          width: width,
          height: height,
          rgba: rgba,
        ),
      );

      final result = await generator.generate(
        endpoint: const PixelAiEndpoint(
          baseUrl: 'https://example.test/v1',
          apiKey: _fixtureKey,
          model: 'dall-e-2',
        ),
        prompt: 'red square',
      );

      expect(api.calls, 1);
      expect(api.lastPrompt, 'red square');
      expect(api.lastApiKey, _fixtureKey);
      expect(result.pixels, expected.pixels);
      expect(result.pixels, hasLength(32 * 16));
      expect(result.notes.first, contains('Model image'));
      expect(result.notes.join('\n'), isNot(contains('Demo placeholder')));
      for (final pixel in result.pixels) {
        expect(PixelPalette.fullPalette.contains(pixel), isTrue);
      }
      final art = SavedPixelArt(
        title: 'RED SQUARE',
        source: 'model',
        width: result.width,
        height: result.height,
        pixels: result.pixels,
      );
      expect(encodePixelArt(art), isNot(contains(_fixtureKey)));
      expect(art.source, 'model');
    });

    test('decodeImageBytes feeds the same pixelizer as upload', () async {
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGO4I8IFAALKAPsScyVNAAAAAElFTkSuQmCC',
      );
      final raster = await decodeImageBytes(png);
      final result = ImagePixelizer.pixelizeRgba(
        rgba: raster.rgba,
        sourceWidth: raster.width,
        sourceHeight: raster.height,
        outWidth: 4,
        outHeight: 2,
      );

      expect(raster.width, 1);
      expect(raster.height, 1);
      expect(result.pixels, hasLength(8));
      for (final pixel in result.pixels) {
        expect(PixelPalette.fullPalette.contains(pixel), isTrue);
      }
      expect(result.pixels.toSet(), {PixelPalette.quantize(const Color(0xFFDC140A))});
    });

    test('unconfigured and empty prompts do not call the endpoint', () async {
      final api = _FakeApi();
      final generator = PixelAiGenerator(api: api, decode: _unusedDecode);

      await expectLater(
        generator.generate(
          endpoint: const PixelAiEndpoint(),
          prompt: 'red square',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.kind,
            'kind',
            PixelAiFailureKind.notConfigured,
          ),
        ),
      );
      await expectLater(
        generator.generate(
          endpoint: const PixelAiEndpoint(baseUrl: 'https://example.test/v1'),
          prompt: 'red square',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.message,
            'message',
            contains('No API key'),
          ),
        ),
      );
      await expectLater(
        generator.generate(
          endpoint: const PixelAiEndpoint(
            baseUrl: 'https://example.test/v1',
            apiKey: _fixtureKey,
          ),
          prompt: '   ',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.kind,
            'kind',
            PixelAiFailureKind.emptyPrompt,
          ),
        ),
      );
      expect(api.calls, 0);
    });

    test('a failed request is not replaced with the demo placeholder', () async {
      final api = _FakeApi(
        error: const PixelAiException(
          PixelAiFailureKind.requestFailed,
          'The model request failed (HTTP 500). Check the base URL and API key, then retry. Nothing was saved.',
        ),
      );
      final generator = PixelAiGenerator(api: api, decode: _unusedDecode);

      await expectLater(
        generator.generate(
          endpoint: const PixelAiEndpoint(
            baseUrl: 'https://example.test/v1',
            apiKey: _fixtureKey,
          ),
          prompt: 'red square',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.message,
            'message',
            allOf(
              contains('HTTP 500'),
              contains('Nothing was saved'),
              isNot(contains('Demo placeholder')),
              isNot(contains(_fixtureKey)),
            ),
          ),
        ),
      );
      expect(api.calls, 1);
    });

    test('a bad image is a failure and does not leak the key', () async {
      final generator = PixelAiGenerator(
        api: _FakeApi(),
        decode: (bytes) async => throw StateError('bad image $_fixtureKey'),
      );
      await expectLater(
        generator.generate(
          endpoint: const PixelAiEndpoint(
            baseUrl: 'https://example.test/v1',
            apiKey: _fixtureKey,
          ),
          prompt: 'red square',
        ),
        throwsA(
          isA<PixelAiException>().having(
            (error) => error.message,
            'message',
            allOf(contains('could not be pixelized'), isNot(contains(_fixtureKey))),
          ),
        ),
      );
    });
  });

  group('on-device key storage', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('the key stays out of the endpoint blob, settings backup, and share codes', () async {
      final store = SharedPreferencesPixelAiConfigStore();
      await store.save(
        baseUrl: 'https://example.test/v1',
        model: 'custom-model',
        apiKey: _fixtureKey,
      );

      final endpoint = await store.load();
      expect(endpoint.apiKey, _fixtureKey);
      expect(endpoint.isConfigured, isTrue);
      expect(endpoint.model, 'custom-model');

      final prefs = await SharedPreferences.getInstance();
      final blob = prefs.getString(SharedPreferencesPixelAiConfigStore.configPrefKey)!;
      final saved = jsonDecode(blob) as Map<String, dynamic>;
      expect(saved.keys.toSet(), {'baseUrl', 'model'});
      expect(blob, isNot(contains(_fixtureKey)));
      expect(blob, isNot(contains('apiKey')));
      expect(prefs.getString(SharedPreferencesPixelAiConfigStore.apiKeyPrefKey), _fixtureKey);

      await store.save(baseUrl: 'https://example.test/other', model: '');
      final kept = await store.load();
      expect(kept.apiKey, _fixtureKey);
      expect(kept.baseUrl, 'https://example.test/other');
      expect(kept.model, pixelAiDefaultModel);

      await store.save(
        baseUrl: 'https://example.test/other',
        model: 'dall-e-2',
        clearApiKey: true,
      );
      final cleared = await store.load();
      expect(cleared.apiKey, isEmpty);
      expect(cleared.isConfigured, isFalse);
      expect(
        prefs.getString(SharedPreferencesPixelAiConfigStore.apiKeyPrefKey),
        isNull,
      );

      final settingsJson = const AppSettings().toJsonString();
      expect(settingsJson, isNot(contains(_fixtureKey)));
      expect(settingsJson, isNot(contains('apiKey')));
      final backup = await SettingsBackup.settingsToClipboard(const AppSettings());
      expect(backup, isNot(contains(_fixtureKey)));
      expect(backup, isNot(contains('pixel_ai_api_key')));

      final share = encodePixelArt(
        const SavedPixelArt(
          title: 'MODEL',
          source: 'model',
          width: 1,
          height: 1,
          pixels: [PixelPalette.accentRed],
        ),
      );
      expect(share, isNot(contains(_fixtureKey)));
    });

    test('a key left in the non-secret blob is moved out of it', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesPixelAiConfigStore.configPrefKey: jsonEncode({
          'baseUrl': 'https://example.test/v1',
          'model': 'dall-e-2',
          'apiKey': _fixtureKey,
        }),
      });

      final endpoint = await SharedPreferencesPixelAiConfigStore().load();
      expect(endpoint.apiKey, _fixtureKey);

      final prefs = await SharedPreferences.getInstance();
      final blob = prefs.getString(SharedPreferencesPixelAiConfigStore.configPrefKey)!;
      expect(jsonDecode(blob), {
        'baseUrl': 'https://example.test/v1',
        'model': 'dall-e-2',
      });
      expect(blob, isNot(contains(_fixtureKey)));
      expect(prefs.getString(SharedPreferencesPixelAiConfigStore.apiKeyPrefKey), _fixtureKey);
    });
  });

  group('AI generate screen', () {
    testWidgets('unconfigured generate shows an error and the demo is labeled separately',
        (tester) async {
      final library = PixelArtLibrary.detached();
      final api = _FakeApi();
      await _pumpStudio(tester, library: library, api: api);

      await tester.tap(find.text('AI GENERATE'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(PixelAiGenerateKeys.prompt), 'red square');
      await tester.ensureVisible(find.byKey(PixelAiGenerateKeys.generate));
      await tester.tap(find.byKey(PixelAiGenerateKeys.generate));
      await tester.pumpAndSettle();

      expect(api.calls, 0);
      expect(library.items, isEmpty);
      expect(find.byKey(PixelAiGenerateKeys.error), findsOneWidget);
      expect(find.textContaining('No model endpoint is configured'), findsOneWidget);
      expect(find.textContaining('demo placeholder was not used'), findsOneWidget);
      expect(find.text('MODEL RESULT'), findsNothing);
      expect(find.textContaining(_fixtureKey), findsNothing);

      await tester.ensureVisible(find.byKey(PixelAiGenerateKeys.demo));
      await tester.tap(find.byKey(PixelAiGenerateKeys.demo));
      await tester.pumpAndSettle();

      expect(library.items, hasLength(1));
      expect(library.items.single.source, 'local-stub');
      expect(library.items.single.title, 'DEMO: RED SQUARE');
      expect(find.text('MODEL RESULT'), findsNothing);
      expect(find.textContaining('not a model result'), findsWidgets);
      expect(find.textContaining('Demo placeholder'), findsWidgets);
    });

    testWidgets('a failed model request can be retried and then saved', (tester) async {
      final library = PixelArtLibrary.detached();
      final api = _FakeApi(
        error: const PixelAiException(
          PixelAiFailureKind.requestFailed,
          'The model request failed (HTTP 500). Check the base URL and API key, then retry. Nothing was saved.',
        ),
      );
      final store = _MemoryStore(
        const PixelAiEndpoint(
          baseUrl: 'https://example.test/v1',
          apiKey: _fixtureKey,
          model: 'dall-e-2',
        ),
      );
      await _pumpStudio(tester, library: library, api: api, store: store);

      await tester.tap(find.text('AI GENERATE'));
      await tester.pumpAndSettle();

      expect(find.text(PixelAiGenerateScreen.configuredStatus), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(PixelAiGenerateKeys.apiKey)).controller!.text,
        isEmpty,
      );
      expect(find.textContaining(_fixtureKey), findsNothing);

      await tester.enterText(find.byKey(PixelAiGenerateKeys.prompt), 'red square');
      await tester.ensureVisible(find.byKey(PixelAiGenerateKeys.generate));
      await tester.tap(find.byKey(PixelAiGenerateKeys.generate));
      await tester.pumpAndSettle();

      expect(api.calls, 1);
      expect(api.lastApiKey, _fixtureKey);
      expect(library.items, isEmpty);
      expect(find.textContaining('HTTP 500'), findsOneWidget);
      expect(find.textContaining('Nothing was saved'), findsOneWidget);
      expect(find.text('MODEL RESULT'), findsNothing);
      expect(find.textContaining(_fixtureKey), findsNothing);
      expect(find.text('RETRY'), findsOneWidget);

      api.error = null;
      await tester.tap(find.byKey(PixelAiGenerateKeys.generate));
      await tester.pumpAndSettle();

      expect(api.calls, 2);
      expect(library.items, hasLength(1));
      expect(library.items.single.source, 'model');
      expect(library.items.single.title, 'RED SQUARE');
      expect(library.items.single.pixels, hasLength(32 * 16));
      for (final pixel in library.items.single.pixels) {
        expect(PixelPalette.fullPalette.contains(pixel), isTrue);
      }
      expect(find.text('MODEL RESULT'), findsOneWidget);
      expect(find.textContaining('not a model result'), findsNothing);
      expect(find.textContaining(_fixtureKey), findsNothing);
      expect(encodePixelArt(library.items.single), isNot(contains(_fixtureKey)));
    });
  });
}

class _DownClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw http.ClientException('network down $_fixtureKey');
  }
}

class _FakeApi implements PixelAiImageApi {
  _FakeApi({this.error, Uint8List? bytes}) : bytes = bytes ?? Uint8List.fromList([1]);

  Object? error;
  final Uint8List bytes;
  int calls = 0;
  String? lastPrompt;
  String? lastApiKey;

  @override
  Future<Uint8List> generate({
    required String baseUrl,
    required String apiKey,
    required String model,
    required String prompt,
  }) async {
    calls += 1;
    lastPrompt = prompt;
    lastApiKey = apiKey;
    final failure = error;
    if (failure != null) throw failure;
    return bytes;
  }
}

class _MemoryStore implements PixelAiConfigStore {
  _MemoryStore([this.endpoint = const PixelAiEndpoint()]);

  PixelAiEndpoint endpoint;

  @override
  Future<PixelAiEndpoint> load() async => endpoint;

  @override
  Future<void> save({
    required String baseUrl,
    required String model,
    String? apiKey,
    bool clearApiKey = false,
  }) async {
    final nextKey = clearApiKey
        ? ''
        : (apiKey != null && apiKey.trim().isNotEmpty ? apiKey.trim() : endpoint.apiKey);
    endpoint = PixelAiEndpoint(
      baseUrl: baseUrl.trim(),
      model: model.trim().isEmpty ? pixelAiDefaultModel : model.trim(),
      apiKey: nextKey,
    );
  }
}

Uint8List _solidRgba(int width, int height, int r, int g, int b) {
  final rgba = List<int>.filled(width * height * 4, 0);
  for (var i = 0; i < width * height; i++) {
    rgba[i * 4] = r;
    rgba[i * 4 + 1] = g;
    rgba[i * 4 + 2] = b;
    rgba[i * 4 + 3] = 255;
  }
  return Uint8List.fromList(rgba);
}

Future<DecodedRaster> _unusedDecode(Uint8List bytes) async {
  throw StateError('decoder should not run');
}

Future<DecodedRaster> _redRaster(Uint8List bytes) async {
  return DecodedRaster(
    width: 2,
    height: 2,
    rgba: _solidRgba(2, 2, 220, 20, 10),
  );
}

Future<void> _pumpStudio(
  WidgetTester tester, {
  required PixelArtLibrary library,
  required _FakeApi api,
  PixelAiConfigStore? store,
}) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pixelArtLibraryProvider.overrideWith((ref) => library),
        pixelAiConfigStoreProvider.overrideWithValue(store ?? _MemoryStore()),
        pixelAiGeneratorProvider.overrideWithValue(
          PixelAiGenerator(api: api, decode: _redRaster),
        ),
      ],
      child: MaterialApp(
        home: PixelArtStudio(onBack: () {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

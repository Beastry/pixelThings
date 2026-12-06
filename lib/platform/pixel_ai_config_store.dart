import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/pixel_ai_types.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// On-device endpoint settings.
///
/// The API key is stored in its own preference, not in app settings export.
/// Settings export and share codes read [AppSettings] and pixel indices only,
/// so the key is not copied into a plaintext backup or a share code.
abstract class PixelAiConfigStore {
  Future<PixelAiEndpoint> load();

  /// Persists the base URL and model.
  ///
  /// A null or empty [apiKey] leaves the saved key as it is.
  /// [clearApiKey] removes it.
  Future<void> save({
    required String baseUrl,
    required String model,
    String? apiKey,
    bool clearApiKey = false,
  });
}

class SharedPreferencesPixelAiConfigStore implements PixelAiConfigStore {
  static const configPrefKey = 'pixel_ai_endpoint_config';
  static const apiKeyPrefKey = 'pixel_ai_api_key';

  @override
  Future<PixelAiEndpoint> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(configPrefKey);
    var baseUrl = '';
    var model = pixelAiDefaultModel;
    String? leakedKey;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final storedUrl = decoded['baseUrl'];
          final storedModel = decoded['model'];
          final storedKey = decoded['apiKey'];
          if (storedUrl is String) baseUrl = storedUrl;
          if (storedModel is String && storedModel.trim().isNotEmpty) {
            model = storedModel;
          }
          if (storedKey is String && storedKey.isNotEmpty) leakedKey = storedKey;
        }
      } catch (_) {
        baseUrl = '';
        model = pixelAiDefaultModel;
      }
    }

    var apiKey = prefs.getString(apiKeyPrefKey) ?? '';
    if (leakedKey != null) {
      if (apiKey.isEmpty) {
        apiKey = leakedKey;
        await prefs.setString(apiKeyPrefKey, leakedKey);
      }
      await _writeConfig(prefs, baseUrl, model);
    }

    return PixelAiEndpoint(
      baseUrl: baseUrl.trim(),
      apiKey: apiKey,
      model: model.trim().isEmpty ? pixelAiDefaultModel : model.trim(),
    );
  }

  @override
  Future<void> save({
    required String baseUrl,
    required String model,
    String? apiKey,
    bool clearApiKey = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await _writeConfig(prefs, baseUrl, model);
    if (clearApiKey) {
      await prefs.remove(apiKeyPrefKey);
    } else if (apiKey != null && apiKey.trim().isNotEmpty) {
      await prefs.setString(apiKeyPrefKey, apiKey.trim());
    }
  }

  Future<void> _writeConfig(
    SharedPreferences prefs,
    String baseUrl,
    String model,
  ) {
    final storedModel = model.trim().isEmpty ? pixelAiDefaultModel : model.trim();
    return prefs.setString(
      configPrefKey,
      jsonEncode({
        'baseUrl': baseUrl.trim(),
        'model': storedModel,
      }),
    );
  }
}

final pixelAiConfigStoreProvider = Provider<PixelAiConfigStore>(
  (ref) => SharedPreferencesPixelAiConfigStore(),
);

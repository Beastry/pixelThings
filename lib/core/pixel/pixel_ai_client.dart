import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:pixel_things/core/pixel/pixel_ai_types.dart';

/// Fetches one image from an OpenAI-compatible `images/generations` endpoint.
abstract class PixelAiImageApi {
  Future<Uint8List> generate({
    required String baseUrl,
    required String apiKey,
    required String model,
    required String prompt,
  });
}

/// OpenAI Images API client.
///
/// Upload-to-pixel already quantizes an RGBA image, so generation uses an
/// image endpoint and the caller pixelizes those bytes. No API key is built in.
class OpenAiCompatibleImageApi implements PixelAiImageApi {
  final http.Client? _client;

  OpenAiCompatibleImageApi({http.Client? client}) : _client = client;

  @override
  Future<Uint8List> generate({
    required String baseUrl,
    required String apiKey,
    required String model,
    required String prompt,
  }) async {
    final endpoint = resolveImagesEndpoint(baseUrl);
    final client = _client ?? http.Client();
    final ownsClient = _client == null;
    try {
      var response = await _post(
        client,
        endpoint,
        apiKey,
        _requestBody(model: model, prompt: prompt, includeResponseFormat: true),
      );
      if (response.statusCode == 400 && _rejectsResponseFormat(response.body)) {
        response = await _post(
          client,
          endpoint,
          apiKey,
          _requestBody(
            model: model,
            prompt: prompt,
            includeResponseFormat: false,
          ),
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PixelAiException(
          PixelAiFailureKind.requestFailed,
          httpFailureMessage(response.statusCode, response.body, apiKey),
        );
      }
      return await _imageBytesFromResponse(client, response);
    } on PixelAiException {
      rethrow;
    } on TimeoutException {
      throw const PixelAiException(
        PixelAiFailureKind.requestFailed,
        'The model request timed out. Check the endpoint, then retry. Nothing was saved.',
      );
    } catch (_) {
      throw const PixelAiException(
        PixelAiFailureKind.requestFailed,
        'Could not reach the model endpoint. Check the base URL and connection, then retry. Nothing was saved.',
      );
    } finally {
      if (ownsClient) client.close();
    }
  }
}

/// Builds the images endpoint from a user base URL.
///
/// `https://host/v1` and `https://host/v1/images/generations` are both accepted.
Uri resolveImagesEndpoint(String baseUrl) {
  final trimmed = baseUrl.trim();
  final uri = Uri.tryParse(trimmed);
  final scheme = uri?.scheme;
  if (uri == null ||
      !uri.hasScheme ||
      (scheme != 'http' && scheme != 'https') ||
      uri.host.isEmpty) {
    throw const PixelAiException(
      PixelAiFailureKind.requestFailed,
      'The base URL must be an http(s) address, such as https://api.openai.com/v1. Fix it and retry. Nothing was saved.',
    );
  }
  var path = uri.path;
  if (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  if (!path.endsWith('/images/generations')) {
    path = '$path/images/generations';
  }
  return uri.replace(path: path);
}

/// Removes [secret] so a server error cannot echo the key into the UI.
String redactSecret(String text, String secret) {
  if (secret.isEmpty || text.isEmpty) return text;
  return text.replaceAll(secret, '[redacted]');
}

String httpFailureMessage(int status, String body, String apiKey) {
  final detail = redactSecret(_errorDetail(body), apiKey);
  final clipped = detail.length > 160 ? '${detail.substring(0, 160)}...' : detail;
  final extra = clipped.isEmpty ? '' : ' $clipped';
  if (status == 401 || status == 403) {
    return 'The model rejected the API key (HTTP $status).$extra Check the key, then retry. Nothing was saved.';
  }
  if (status == 404) {
    return 'The model endpoint was not found (HTTP 404).$extra Check the base URL, then retry. Nothing was saved.';
  }
  return 'The model request failed (HTTP $status).$extra Check the base URL and API key, then retry. Nothing was saved.';
}

Map<String, Object> _requestBody({
  required String model,
  required String prompt,
  required bool includeResponseFormat,
}) {
  final resolvedModel = model.trim().isEmpty ? pixelAiDefaultModel : model.trim();
  final body = <String, Object>{
    'model': resolvedModel,
    'prompt': prompt,
    'n': 1,
    'size': '1024x1024',
  };
  if (includeResponseFormat) {
    body['response_format'] = 'b64_json';
  }
  return body;
}

Future<http.Response> _post(
  http.Client client,
  Uri endpoint,
  String apiKey,
  Map<String, Object> body,
) {
  return client
      .post(
        endpoint,
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      )
      .timeout(const Duration(seconds: 60));
}

bool _rejectsResponseFormat(String body) {
  return body.toLowerCase().contains('response_format');
}

String _errorDetail(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['error'] is Map) {
      final message = (decoded['error'] as Map)['message'];
      if (message is String) return message.trim();
    }
  } catch (_) {
    return '';
  }
  return '';
}

Future<Uint8List> _imageBytesFromResponse(
  http.Client client,
  http.Response response,
) async {
  final Map<dynamic, dynamic> item;
  try {
    final decoded = jsonDecode(response.body);
    if (decoded is! Map || decoded['data'] is! List || (decoded['data'] as List).isEmpty) {
      throw const FormatException('missing data');
    }
    final first = (decoded['data'] as List).first;
    if (first is! Map) throw const FormatException('missing image');
    item = first;
  } catch (error) {
    if (error is PixelAiException) rethrow;
    throw const PixelAiException(
      PixelAiFailureKind.requestFailed,
      'The model response did not include an image. Nothing was saved.',
    );
  }

  final b64 = item['b64_json'];
  if (b64 is String && b64.trim().isNotEmpty) {
    try {
      return Uint8List.fromList(base64Decode(_stripDataUrl(b64)));
    } catch (_) {
      throw const PixelAiException(
        PixelAiFailureKind.requestFailed,
        'The model image could not be decoded. Nothing was saved.',
      );
    }
  }

  final url = item['url'];
  if (url is String && url.trim().isNotEmpty) {
    return _downloadImage(client, url.trim());
  }
  throw const PixelAiException(
    PixelAiFailureKind.requestFailed,
    'The model response did not include an image. Nothing was saved.',
  );
}

String _stripDataUrl(String value) {
  final trimmed = value.trim();
  final comma = trimmed.indexOf(',');
  final payload = trimmed.startsWith('data:') && comma != -1
      ? trimmed.substring(comma + 1)
      : trimmed;
  return payload.replaceAll(RegExp(r'\s+'), '');
}

Future<Uint8List> _downloadImage(http.Client client, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
    throw const PixelAiException(
      PixelAiFailureKind.requestFailed,
      'The model returned an image link that is not http(s). Nothing was saved.',
    );
  }
  try {
    final response = await client.get(uri).timeout(const Duration(seconds: 60));
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        response.bodyBytes.isEmpty) {
      throw PixelAiException(
        PixelAiFailureKind.requestFailed,
        'The model image could not be downloaded (HTTP ${response.statusCode}). Nothing was saved.',
      );
    }
    return response.bodyBytes;
  } on PixelAiException {
    rethrow;
  } catch (_) {
    throw const PixelAiException(
      PixelAiFailureKind.requestFailed,
      'The model image could not be downloaded. Retry when ready. Nothing was saved.',
    );
  }
}

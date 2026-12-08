/// Model name sent when the user leaves the model field blank.
/// This is a protocol default, not an API key.
const String pixelAiDefaultModel = 'dall-e-2';

/// User-owned OpenAI-compatible image endpoint.
///
/// [apiKey] is held in memory only for a request. It is not part of
/// app settings export, share codes, or settings backups.
class PixelAiEndpoint {
  final String baseUrl;
  final String apiKey;
  final String model;

  const PixelAiEndpoint({
    this.baseUrl = '',
    this.apiKey = '',
    this.model = pixelAiDefaultModel,
  });

  bool get isConfigured =>
      baseUrl.trim().isNotEmpty && apiKey.trim().isNotEmpty;
}

enum PixelAiFailureKind { notConfigured, emptyPrompt, requestFailed }

/// Failure the AI screen can show. [message] must not contain the API key.
class PixelAiException implements Exception {
  final PixelAiFailureKind kind;
  final String message;

  const PixelAiException(this.kind, this.message);

  @override
  String toString() => message;
}

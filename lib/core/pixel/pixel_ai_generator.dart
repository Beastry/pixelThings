import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixel_things/core/pixel/decode_image_bytes.dart';
import 'package:pixel_things/core/pixel/image_pixelizer.dart';
import 'package:pixel_things/core/pixel/pixel_ai_client.dart';
import 'package:pixel_things/core/pixel/pixel_ai_types.dart';
import 'package:pixel_things/core/theme/pixel_palette.dart';

/// Calls a configured image model, then pixelizes with [ImagePixelizer].
///
/// This never substitutes [ImagePixelizer.fromPrompt]. That demo is a separate,
/// explicitly labeled action.
class PixelAiGenerator {
  final PixelAiImageApi api;
  final Future<DecodedRaster> Function(Uint8List bytes) decode;

  PixelAiGenerator({
    required this.api,
    Future<DecodedRaster> Function(Uint8List bytes)? decode,
  }) : decode = decode ?? decodeImageBytes;

  Future<PixelizeResult> generate({
    required PixelAiEndpoint endpoint,
    required String prompt,
    int outWidth = 32,
    int outHeight = 16,
    int colorCount = PixelPalette.maxColors,
  }) async {
    final baseUrl = endpoint.baseUrl.trim();
    final apiKey = endpoint.apiKey.trim();
    if (baseUrl.isEmpty || apiKey.isEmpty) {
      final String message;
      if (baseUrl.isEmpty && apiKey.isEmpty) {
        message =
            'No model endpoint is configured. Add your own base URL and API key, then try again. The demo placeholder was not used.';
      } else if (baseUrl.isEmpty) {
        message =
            'No base URL is configured. Add the OpenAI-compatible endpoint, then try again. The demo placeholder was not used.';
      } else {
        message =
            'No API key is configured. Add your own key, then try again. The demo placeholder was not used.';
      }
      throw PixelAiException(PixelAiFailureKind.notConfigured, message);
    }
    if (prompt.trim().isEmpty) {
      throw const PixelAiException(
        PixelAiFailureKind.emptyPrompt,
        'Enter a prompt before generating. Nothing was sent.',
      );
    }

    final bytes = await api.generate(
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: endpoint.model,
      prompt: prompt.trim(),
    );
    final DecodedRaster raster;
    try {
      raster = await decode(bytes);
    } on PixelAiException {
      rethrow;
    } catch (_) {
      throw const PixelAiException(
        PixelAiFailureKind.requestFailed,
        'The model image could not be pixelized. Nothing was saved.',
      );
    }
    if (raster.width <= 0 ||
        raster.height <= 0 ||
        raster.rgba.length < raster.width * raster.height * 4) {
      throw const PixelAiException(
        PixelAiFailureKind.requestFailed,
        'The model image could not be pixelized. Nothing was saved.',
      );
    }

    final pixelized = ImagePixelizer.pixelizeRgba(
      rgba: raster.rgba,
      sourceWidth: raster.width,
      sourceHeight: raster.height,
      outWidth: outWidth,
      outHeight: outHeight,
      colorCount: colorCount,
    );
    return PixelizeResult(
      width: pixelized.width,
      height: pixelized.height,
      pixels: pixelized.pixels,
      notes: [
        'Model image pixelized onto the ${pixelized.width}x${pixelized.height} grid and the app palette.',
        ...pixelized.notes,
      ],
    );
  }
}

final pixelAiGeneratorProvider = Provider<PixelAiGenerator>(
  (ref) => PixelAiGenerator(api: OpenAiCompatibleImageApi()),
);

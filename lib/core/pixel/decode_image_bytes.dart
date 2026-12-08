import 'dart:typed_data';
import 'dart:ui' as ui;

/// Raw pixels from an encoded image (PNG, JPEG, GIF, or WebP).
class DecodedRaster {
  final int width;
  final int height;
  final Uint8List rgba;

  const DecodedRaster({
    required this.width,
    required this.height,
    required this.rgba,
  });
}

/// Decodes image bytes the same way Upload Image does, before palette quantization.
Future<DecodedRaster> decodeImageBytes(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final width = image.width;
  final height = image.height;
  image.dispose();
  codec.dispose();
  if (data == null) {
    throw StateError('Image had no pixels');
  }
  return DecodedRaster(
    width: width,
    height: height,
    rgba: data.buffer.asUint8List(),
  );
}

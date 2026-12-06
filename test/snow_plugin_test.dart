import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_things/core/models/pixel_matrix.dart';
import 'package:pixel_things/plugins/snow_plugin.dart';

void main() {
  test('snow can leave the effect after the ground list is filled', () {
    final plugin = SnowPlugin();
    final matrix = PixelMatrix(width: 20, height: 10);

    plugin.onActivate();
    plugin.update(matrix, 16);

    expect(() => plugin.onDeactivate(), returnsNormally);

    plugin.onActivate();
    plugin.update(matrix, 16);
  });
}

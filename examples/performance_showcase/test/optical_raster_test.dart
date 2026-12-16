import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cached substrate retains the bundled grain texture', () async {
    const material = LcdMaterial(grain: .9, illumination: .65);
    const config = ImageConfiguration(size: Size(151, 89), devicePixelRatio: 1);
    final initial = LcdMaterial.rasterStats;
    final ready = Completer<void>();
    final cached = material.cachedSubstrate.createBoxPainter(() {
      // Loading the fallback texture can also trigger a paint request.
      if (LcdMaterial.rasterStats.completed > initial.completed &&
          !ready.isCompleted) {
        ready.complete();
      }
    });
    final warmup = ui.PictureRecorder();
    cached.paint(Canvas(warmup), Offset.zero, config);
    warmup.endRecording().dispose();

    try {
      await ready.future.timeout(const Duration(seconds: 10));
      expect(LcdMaterial.rasterStats.builds - initial.builds, 1);
      expect(LcdMaterial.rasterStats.failures - initial.failures, 0);

      // The cached bitmap should contain actual varying grain pixels, not
      // merely the smooth gradient visible before the asset finishes loading.
      final recorder = ui.PictureRecorder();
      cached.paint(Canvas(recorder), Offset.zero, config);
      final picture = recorder.endRecording();
      final image = await picture.toImage(151, 89);
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      final samples = [
        for (var x = 60; x < 90; x++) bytes.getUint8((44 * 151 + x) * 4),
      ]..sort();
      expect(samples.last - samples.first, greaterThan(8));
      image.dispose();
      picture.dispose();
    } finally {
      cached.dispose();
    }
  });
}

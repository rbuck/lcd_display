import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'equal optical layers share a raster and resizing selects a new one',
    () async {
      const material = LcdMaterial(edgeShadow: .57, reflection: .13);
      const configuration = ImageConfiguration(
        size: Size(91, 73),
        devicePixelRatio: 1,
      );
      final initial = LcdMaterial.rasterStats;
      final firstReady = Completer<void>();
      final secondReady = Completer<void>();
      final first = material.cachedForeground!.createBoxPainter(() {
        if (!firstReady.isCompleted) firstReady.complete();
      });
      final second = material.cachedForeground!.createBoxPainter(() {
        if (!secondReady.isCompleted) secondReady.complete();
      });

      void record(BoxPainter painter, ImageConfiguration config) {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), Offset.zero, config);
        recorder.endRecording().dispose();
      }

      try {
        record(first, configuration);
        record(second, configuration);
        await Future.wait([
          firstReady.future,
          secondReady.future,
        ]).timeout(const Duration(seconds: 10));
        final shared = LcdMaterial.rasterStats;
        expect(shared.requests - initial.requests, 2);
        expect(shared.builds - initial.builds, 1);
        expect(shared.completed - initial.completed, 1);
        expect(shared.bytes - initial.bytes, 91 * 73 * 4);

        // Once warmed, recording the same geometry does not resolve or build.
        record(first, configuration);
        record(second, configuration);
        expect(LcdMaterial.rasterStats, shared);

        // Compare actual vector and bitmap pixels at representative locations.
        final vector = material.foreground!.createBoxPainter();
        try {
          Future<List<int>> pixels(BoxPainter painter) async {
            final recorder = ui.PictureRecorder();
            final canvas = Canvas(recorder);
            canvas.drawColor(const Color(0xffffffff), BlendMode.src);
            painter.paint(canvas, Offset.zero, configuration);
            final picture = recorder.endRecording();
            final image = await picture.toImage(91, 73);
            final bytes = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final values = [
              for (final (x, y) in [(45, 1), (1, 36), (45, 36), (45, 71)])
                bytes.getUint8((y * 91 + x) * 4),
            ];
            image.dispose();
            picture.dispose();
            return values;
          }

          final before = await pixels(vector);
          final after = await pixels(first);
          for (var i = 0; i < before.length; i++) {
            expect(after[i], closeTo(before[i], 2));
          }
        } finally {
          vector.dispose();
        }

        // A different size resolves a new key. A new painter observes its
        // completion; the old bitmap must never stretch to the new geometry.
        final resizedReady = Completer<void>();
        final resized = material.cachedForeground!.createBoxPainter(() {
          if (!resizedReady.isCompleted) resizedReady.complete();
        });
        try {
          record(first, configuration.copyWith(size: const Size(93, 73)));
          record(resized, configuration.copyWith(size: const Size(93, 73)));
          await resizedReady.future.timeout(const Duration(seconds: 10));
          expect(LcdMaterial.rasterStats.builds - shared.builds, 1);
          expect(LcdMaterial.rasterStats.completed - shared.completed, 1);
        } finally {
          resized.dispose();
        }
      } finally {
        first.dispose();
        second.dispose();
      }
    },
  );

  test('oversized optics use the original vector fallback', () {
    const material = LcdMaterial(edgeShadow: .51);
    final before = LcdMaterial.rasterStats;
    final painter = material.cachedForeground!.createBoxPainter();
    final recorder = ui.PictureRecorder();
    painter.paint(
      Canvas(recorder),
      Offset.zero,
      const ImageConfiguration(size: Size(3000, 500), devicePixelRatio: 1),
    );
    recorder.endRecording().dispose();
    painter.dispose();
    expect(LcdMaterial.rasterStats, before);
  });
}

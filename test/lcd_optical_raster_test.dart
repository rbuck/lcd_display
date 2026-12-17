import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';
import 'package:lcd_display/src/lcd_optical_raster.dart';

/// Verifies the optical bitmap cache and vector fallback.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'equal optical layers share a raster and resizing selects a new one',
    () async {
      const material = LcdMaterial(
        edgeShadow: .57,
        reflection: .13,
        perimeterLine: LcdPerimeterLine(),
      );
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

      try {
        _record(first, configuration);
        _record(second, configuration);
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
        _record(first, configuration);
        _record(second, configuration);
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
              for (final (x, y) in [
                (45, 1),
                (1, 36),
                (45, 12),
                (12, 36),
                (45, 36),
                (45, 71),
              ])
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
          _record(first, configuration.copyWith(size: const Size(93, 73)));
          _record(resized, configuration.copyWith(size: const Size(93, 73)));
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

  test('pixel density and material changes select distinct rasters', () async {
    const first = LcdMaterial(edgeShadow: .61, reflection: .15);
    const second = LcdMaterial(edgeShadow: .62, reflection: .15);
    const config = ImageConfiguration(size: Size(83, 67), devicePixelRatio: 1);
    final initial = LcdMaterial.rasterStats;
    var ready = Completer<void>();
    void onReady() {
      if (!ready.isCompleted) ready.complete();
    }

    final painter = first.cachedForeground!.createBoxPainter(onReady);
    final replacement = second.cachedForeground!.createBoxPainter(onReady);
    try {
      await _recordAndWait(painter, config, ready);
      ready = Completer<void>();
      final dense = config.copyWith(devicePixelRatio: 2);
      await _recordAndWait(painter, dense, ready);
      ready = Completer<void>();
      await _recordAndWait(replacement, dense, ready);
    } finally {
      painter.dispose();
      replacement.dispose();
    }
    final result = LcdMaterial.rasterStats;
    expect(result.requests - initial.requests, 3);
    expect(result.builds - initial.builds, 3);
    expect(result.completed - initial.completed, 3);
    expect(result.bytes - initial.bytes, 83 * 67 * 4 * (1 + 4 + 4));
  });

  test('changing only the perimeter line resolves a new bitmap', () async {
    const first = LcdMaterial(perimeterLine: LcdPerimeterLine());
    const second = LcdMaterial(perimeterLine: LcdPerimeterLine(width: 2));
    const config = ImageConfiguration(size: Size(97, 79), devicePixelRatio: 1);
    final initial = LcdMaterial.rasterStats;
    var ready = Completer<void>();
    void onReady() {
      if (!ready.isCompleted) ready.complete();
    }

    final painter = first.cachedForeground!.createBoxPainter(onReady);
    final replacement = second.cachedForeground!.createBoxPainter(onReady);
    try {
      await _recordAndWait(painter, config, ready);
      ready = Completer<void>();
      await _recordAndWait(replacement, config, ready);
    } finally {
      painter.dispose();
      replacement.dispose();
    }
    final result = LcdMaterial.rasterStats;
    expect(result.requests - initial.requests, 2);
    expect(result.builds - initial.builds, 2);
    expect(result.completed - initial.completed, 2);
  });

  test('superseded and disposed painters ignore pending images', () async {
    const material = LcdMaterial(edgeShadow: .59);
    final decoration = material.cachedForeground!;
    const oldConfig = ImageConfiguration(
      size: Size(97, 53),
      devicePixelRatio: 1,
    );
    final newConfig = oldConfig.copyWith(size: const Size(99, 53));
    final initial = LcdMaterial.rasterStats;
    final oldReady = Completer<void>();
    final newReady = Completer<void>();
    var changed = 0;
    var disposedChanges = 0;
    final changing = decoration.createBoxPainter(() {
      changed++;
      if (!newReady.isCompleted) newReady.complete();
    });
    final disposed = decoration.createBoxPainter(() => disposedChanges++);
    final observer = decoration.createBoxPainter(() {
      if (!oldReady.isCompleted) oldReady.complete();
    });
    try {
      // The original generation is kept alive by the observer, even after
      // the other two painters cease listening to its stream.
      try {
        _record(observer, oldConfig);
        _record(disposed, oldConfig);
        _record(changing, oldConfig);
      } finally {
        disposed.dispose();
      }
      _record(changing, newConfig);
      await Future.wait([oldReady.future, newReady.future]).timeout(_timeout);
      expect(changed, 1);
      expect(disposedChanges, 0);
      final warmed = LcdMaterial.rasterStats;
      expect(warmed.requests - initial.requests, 4);
      expect(warmed.builds - initial.builds, 2);
      expect(warmed.completed - initial.completed, 2);
      _record(changing, newConfig);
      expect(LcdMaterial.rasterStats, warmed);
    } finally {
      changing.dispose();
      observer.dispose();
    }
  });

  test(
    'failed bitmap generation keeps vector fallback without retry',
    () async {
      var creations = 0;
      final decoration = OpticalRasterDecoration(
        _TestDecoration(() {
          if (++creations == 1) {
            throw StateError('Intentional raster generation failure');
          }
          return const BoxDecoration(
            color: Color(0xffff0000),
          ).createBoxPainter();
        }),
      );
      const config = ImageConfiguration(
        size: Size(17, 13),
        devicePixelRatio: 1,
      );
      final before = LcdMaterial.rasterStats;
      final painter = decoration.createBoxPainter();
      try {
        _record(painter, config);
        // Let the failed provider future deliver its error to the listener.
        await Future<void>.delayed(Duration.zero);
        final failed = LcdMaterial.rasterStats;
        expect(failed.requests - before.requests, 1);
        expect(failed.builds - before.builds, 1);
        expect(failed.failures - before.failures, 1);
        expect(failed.completed, before.completed);
        expect(creations, 2);

        // The fallback is the original decoration, not a blank surface.
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), Offset.zero, config);
        final picture = recorder.endRecording();
        final image = await picture.toImage(17, 13);
        try {
          final data = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          expect(
            [for (var i = 0; i < 4; i++) data.getUint8(i)],
            [255, 0, 0, 255],
          );
        } finally {
          image.dispose();
          picture.dispose();
        }
        expect(LcdMaterial.rasterStats, failed);
        expect(creations, 2);
      } finally {
        painter.dispose();
      }
    },
  );

  test(
    'reference canvas rasterizes at its displayed device dimensions',
    () async {
      const material = LcdMaterial(edgeShadow: .64);
      final decoration = material.cachedForeground! as OpticalRasterDecoration;
      const config = ImageConfiguration(
        size: Size(689, 324),
        devicePixelRatio: 3,
      );
      final initial = LcdMaterial.rasterStats;
      final full = decoration.createBoxPainter();
      final ready = Completer<void>();
      final scaled = decoration.atScale(.5).createBoxPainter(() {
        if (!ready.isCompleted) ready.complete();
      });
      try {
        // The unscaled reference exceeds the 2048-pixel width limit.
        _record(full, config);
        expect(LcdMaterial.rasterStats, initial);

        // The same vector geometry fits the budget at half display scale.
        await _recordAndWait(scaled, config, ready);
        final result = LcdMaterial.rasterStats;
        expect(result.builds - initial.builds, 1);
        expect(result.completed - initial.completed, 1);
        expect(result.bytes - initial.bytes, 1034 * 486 * 4);
      } finally {
        full.dispose();
        scaled.dispose();
      }
    },
  );

  testWidgets('nested canvases pass cumulative scale to optical layers', (
    tester,
  ) async {
    // A deliberately high device density keeps this widget test on the
    // vector fallback. The separate image test above exercises generation.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(devicePixelRatio: 128),
          child: Center(
            child: SizedBox(
              width: 344.5,
              height: 202,
              child: LcdTheme(
                data: LcdThemeData.material(
                  material: const LcdMaterial(edgeShadow: .65),
                ),
                child: const LcdCanvas(
                  referenceSize: Size(689, 324),
                  showSurface: false,
                  children: [
                    LcdSlot(
                      rect: Rect.fromLTWH(20, 20, 100, 50),
                      child: LcdCanvas(
                        referenceSize: Size(200, 100),
                        children: [],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final decoration = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<OpticalRasterDecoration>()
        .single;
    expect(decoration.rasterScale, .25);
    expect(tester.takeException(), isNull);
  });

  test('empty optics bypass the cache, subpixel optics round up', () async {
    const material = LcdMaterial(edgeShadow: .63);
    const empty = ImageConfiguration(size: Size.zero, devicePixelRatio: 2);
    const tiny = ImageConfiguration(size: Size(.2, .3), devicePixelRatio: 2);
    final initial = LcdMaterial.rasterStats;
    final ready = Completer<void>();
    final painter = material.cachedForeground!.createBoxPainter(() {
      if (!ready.isCompleted) ready.complete();
    });
    try {
      _record(painter, empty);
      expect(LcdMaterial.rasterStats, initial);
      _record(painter, tiny);
      await ready.future.timeout(_timeout);
      final result = LcdMaterial.rasterStats;
      expect(result.builds - initial.builds, 1);
      expect(result.completed - initial.completed, 1);
      expect(result.bytes - initial.bytes, 4);
    } finally {
      painter.dispose();
    }
  });
}

const _timeout = Duration(seconds: 10);

void _record(BoxPainter painter, ImageConfiguration config) {
  final recorder = ui.PictureRecorder();
  try {
    painter.paint(Canvas(recorder), Offset.zero, config);
  } finally {
    recorder.endRecording().dispose();
  }
}

Future<void> _recordAndWait(
  BoxPainter painter,
  ImageConfiguration config,
  Completer<void> ready,
) async {
  _record(painter, config);
  await ready.future.timeout(_timeout);
  final warmed = LcdMaterial.rasterStats;
  _record(painter, config);
  expect(LcdMaterial.rasterStats, warmed);
}

// Inject a raster-only failure without depending on missing assets or the GPU.
class _TestDecoration extends Decoration {
  const _TestDecoration(this.create);

  final BoxPainter Function() create;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => create();
}

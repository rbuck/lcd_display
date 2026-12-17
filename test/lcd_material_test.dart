import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';
import 'package:lcd_display/src/lcd_palette.dart';

/// Verifies optical material parameters and rendering.
void main() {
  test('flat material preserves the original surface', () {
    expect(LcdMaterial.flat.substrate, const LcdThemeData().surface);
    expect(LcdMaterial.flat.foreground, isNull);
  });

  test('default palette preserves the published colors', () {
    const material = LcdMaterial.flat;
    const theme = LcdThemeData();
    expect(material.lightColor, const Color(0xffa6b08f));
    expect(material.darkColor, const Color(0xff8f9b7e));
    expect(material.borderColor, const Color(0xff536047));
    expect(theme.activeColor, const Color(0xff172016));
    expect(theme.inactiveColor, const Color(0xff69765c));
    expect(theme.ghostColor, const Color(0x00000000));
    expect(theme.annunciatorHighlightTextColor, material.lightColor);
    expect(const LcdPerimeterLine().color, const Color(0x66536047));
  });

  test(
    'internal palette presets keep green defaults and distinct silver ink',
    () {
      const green = LcdPalette.classicGreen;
      const silver = LcdPalette.neutralSilver;
      expect(green.substrateLight, LcdMaterial.flat.lightColor);
      expect(green.substrateDark, LcdMaterial.flat.darkColor);
      expect(green.activeInk, const LcdThemeData().activeColor);
      expect(green.inactiveInk, const LcdThemeData().inactiveColor);
      expect(green.border, LcdMaterial.flat.borderColor);
      expect(green.perimeterLine, const LcdPerimeterLine().color);
      expect(silver, isNot(green));
      expect(
        silver.substrateLight.computeLuminance(),
        greaterThan(silver.substrateDark.computeLuminance()),
      );
      expect(
        silver.activeInk.computeLuminance(),
        lessThan(silver.inactiveInk.computeLuminance()),
      );
      expect(silver.ghostSegment.a, green.ghostSegment.a);
      expect(silver.subtleGhostSegment.a, green.subtleGhostSegment.a);
    },
  );

  test('grain is an optional shared repeating image', () {
    const material = LcdMaterial(grain: .45);
    final image = material.substrate.image!;
    expect(image.opacity, .45);
    expect(image.repeat, ImageRepeat.repeat);
    expect(image.image, isA<AssetImage>());
    expect(image.image, material.substrate.image!.image);
    expect(material.foreground, isNull);
  });

  test('directional illumination changes substrate only', () {
    const material = LcdMaterial(illumination: .65);
    expect(material.substrate.gradient, isA<LinearGradient>());
    expect(material.substrate.image, isNull);
    expect(material.foreground, isNull);
  });

  test('foreground decoration compares by optical configuration', () {
    const first = LcdMaterial(edgeShadow: .35, reflection: .18);
    const second = LcdMaterial(edgeShadow: .35, reflection: .18);
    expect(first.foreground, second.foreground);
    expect(first.foreground.hashCode, second.foreground.hashCode);
    expect(
      first.foreground,
      isNot(const LcdMaterial(reflection: .18).foreground),
    );
    expect(first.substrate, LcdMaterial.flat.substrate);
  });

  test('perimeter line is opt-in and part of the foreground cache key', () {
    const line = LcdPerimeterLine();
    const material = LcdMaterial(perimeterLine: line);
    const equal = LcdMaterial(perimeterLine: LcdPerimeterLine());
    expect(material.substrate, LcdMaterial.flat.substrate);
    expect(LcdMaterial.flat.perimeterLine, isNull);
    expect(LcdMaterial.reflective.perimeterLine, isNull);
    expect(material.foreground, equal.foreground);
    expect(material.foreground.hashCode, equal.foreground.hashCode);
    expect(material.cachedForeground, equal.cachedForeground);
    expect(material.cachedForeground, isNot(material.foreground));
    for (final changed in [
      const LcdPerimeterLine(inset: 13),
      const LcdPerimeterLine(width: 2),
      const LcdPerimeterLine(color: Color(0xff000000)),
    ]) {
      expect(changed, isNot(line));
      final replacement = LcdMaterial(perimeterLine: changed);
      expect(replacement.foreground, isNot(material.foreground));
      expect(replacement.cachedForeground, isNot(material.cachedForeground));
    }
  });

  test(
    'perimeter stroke follows the inset and skips undersized areas',
    () async {
      const material = LcdMaterial(
        perimeterLine: LcdPerimeterLine(width: 2, color: Color(0xff000000)),
      );
      Future<void> inspect(
        Size size,
        void Function(int Function(int, int)) check,
      ) async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawColor(const Color(0xffffffff), BlendMode.src);
        final painter = material.foreground!.createBoxPainter();
        painter.paint(canvas, Offset.zero, ImageConfiguration(size: size));
        painter.dispose();
        final picture = recorder.endRecording();
        final image = await picture.toImage(
          size.width.toInt(),
          size.height.toInt(),
        );
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          check((x, y) => bytes.getUint8((y * image.width + x) * 4));
        } finally {
          image.dispose();
          picture.dispose();
        }
      }

      await inspect(const Size(96, 72), (red) {
        expect(red(48, 12), 0);
        expect(red(12, 36), 0);
        expect(red(83, 36), 0);
        expect(red(48, 59), 0);
        expect(red(48, 11), 255);
        expect(red(48, 14), 255);
        expect(red(48, 36), 255);
        expect(red(12, 12), 255);
      });
      await inspect(const Size(20, 20), (red) {
        for (var y = 0; y < 20; y++) {
          for (var x = 0; x < 20; x++) {
            expect(red(x, y), 255);
          }
        }
      });
    },
  );

  test('reflective preset uses the approved optical strengths', () {
    const material = LcdMaterial.reflective;
    expect(material.grain, .45);
    expect(material.illumination, .65);
    expect(material.edgeShadow, .65);
    expect(material.reflection, .20);
    expect(material.lightAngle, 245);
  });

  test(
    'edge shadow follows the light angle and retains ambient shading',
    () async {
      // Render the foreground onto white, with neither grain nor reflection.
      // Sample edge midpoints, away from the rounded corners and other strips.
      Future<List<int>> edges(double angle) async {
        const size = Size(96, 96);
        final material = LcdMaterial(edgeShadow: .65, lightAngle: angle);
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawColor(const Color(0xffffffff), BlendMode.src);
        final painter = material.foreground!.createBoxPainter();
        painter.paint(
          canvas,
          Offset.zero,
          const ImageConfiguration(size: size),
        );
        painter.dispose();
        final picture = recorder.endRecording();
        final image = await picture.toImage(96, 96);
        final bytes = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        int darkness(int x, int y) => 255 - bytes.getUint8((y * 96 + x) * 4);
        final result = [
          darkness(48, 1), // Top
          darkness(1, 48), // Left
          darkness(48, 94), // Bottom
          darkness(94, 48), // Right
        ];
        expect(darkness(48, 48), 0);
        image.dispose();
        picture.dispose();
        return result;
      }

      final upperLeft = await edges(225);
      expect(upperLeft[0], closeTo(upperLeft[1], 1));
      expect(upperLeft[2], closeTo(upperLeft[3], 1));
      expect(upperLeft[2], greaterThan(0));
      expect(upperLeft[2] / upperLeft[0], closeTo(.25, .05));

      final lowerRight = await edges(45);
      expect(lowerRight[0], closeTo(upperLeft[2], 1));
      expect(lowerRight[1], closeTo(upperLeft[3], 1));
      expect(lowerRight[2], closeTo(upperLeft[0], 1));
      expect(lowerRight[3], closeTo(upperLeft[1], 1));

      // A cardinal light direction leaves only one strongly shaded edge.
      final right = await edges(0);
      expect(right[3], greaterThan(right[0]));
      expect(right[0], closeTo(right[1], 1));
      expect(right[0], closeTo(right[2], 1));

      // At an intermediate angle, the secondary wall has intermediate strength.
      final oblique = await edges(210);
      expect(oblique[1], greaterThan(oblique[0]));
      expect(oblique[0], greaterThan(oblique[2]));
      expect(oblique[2], closeTo(oblique[3], 1));
    },
  );

  test('simple optics bypass the bitmap cache', () {
    const flat = LcdMaterial.flat;
    expect(flat.cachedSubstrate, flat.substrate);
    expect(flat.cachedForeground, isNull);
    const glass = LcdMaterial(reflection: .20);
    expect(glass.cachedForeground, glass.foreground);
    const material = LcdMaterial.reflective;
    expect(material.cachedSubstrate, material.cachedSubstrate);
    expect(material.cachedForeground, material.cachedForeground);
    expect(material.cachedSubstrate, isNot(material.substrate));
    expect(material.cachedForeground, isNot(material.foreground));
  });

  test('material themes select cached optics and preserve theme options', () {
    const material = LcdMaterial.reflective;
    final diagnostics = LcdDiagnostics();
    const active = Color(0xff123456);
    const inactive = Color(0xff654321);
    const ghost = Color(0x22654321);
    const label = TextStyle(fontSize: 14);
    const annunciator = TextStyle(fontSize: 12);
    final cached = LcdThemeData.material(
      material: material,
      font: LcdFonts.retro,
      activeColor: active,
      inactiveColor: inactive,
      ghostColor: ghost,
      diagnostics: diagnostics,
      labelStyle: label,
      annunciatorStyle: annunciator,
      annunciatorHighlightTextColor: active,
    );
    expect(cached.surface, material.cachedSubstrate);
    expect(cached.foreground, material.cachedForeground);
    expect(cached.font, same(LcdFonts.retro));
    expect(cached.activeColor, active);
    expect(cached.inactiveColor, inactive);
    expect(cached.ghostColor, ghost);
    expect(cached.diagnostics, same(diagnostics));
    expect(cached.labelStyle, label);
    expect(cached.annunciatorStyle, annunciator);
    expect(cached.annunciatorHighlightTextColor, active);

    final vector = LcdThemeData.material(
      material: material,
      cacheOptics: false,
    );
    expect(vector.surface, material.substrate);
    expect(vector.foreground, material.foreground);
    expect(vector.annunciatorHighlightTextColor, material.lightColor);
    final flat = LcdThemeData.material(material: LcdMaterial.flat);
    const defaults = LcdThemeData();
    expect(flat.surface, defaults.surface);
    expect(flat.foreground, defaults.foreground);
    expect(flat.font, defaults.font);
    expect(flat.activeColor, defaults.activeColor);
    expect(flat.inactiveColor, defaults.inactiveColor);
    expect(flat.ghostColor, defaults.ghostColor);
    expect(flat.labelStyle, defaults.labelStyle);
    expect(flat.annunciatorStyle, defaults.annunciatorStyle);
    expect(
      flat.annunciatorHighlightTextColor,
      defaults.annunciatorHighlightTextColor,
    );
    expect(flat.diagnostics, defaults.diagnostics);
  });

  testWidgets('optical gradients stay static while digits change', (
    tester,
  ) async {
    const material = LcdMaterial(
      illumination: .65,
      edgeShadow: .35,
      reflection: .18,
      perimeterLine: LcdPerimeterLine(),
    );
    final diagnostics = LcdDiagnostics();
    final value = ValueNotifier('123');
    addTearDown(value.dispose);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: ValueListenableBuilder<String>(
            valueListenable: value,
            builder: (context, digits, child) => LcdTheme(
              data: LcdThemeData(
                surface: material.substrate,
                foreground: material.foreground,
                diagnostics: diagnostics,
              ),
              child: SizedBox(
                width: 280,
                height: 100,
                child: LcdSurface(child: LcdText(digits)),
              ),
            ),
          ),
        ),
      ),
    );
    expect(diagnostics.snapshot.substratePaints, greaterThan(0));
    expect(diagnostics.snapshot.foregroundPaints, greaterThan(0));
    diagnostics.reset();
    value.value = '456';
    await tester.pump();
    expect(diagnostics.snapshot.substratePaints, 0);
    expect(diagnostics.snapshot.foregroundPaints, 0);
    expect(diagnostics.snapshot.textPaints, greaterThan(0));
    expect(tester.takeException(), isNull);
  });
}

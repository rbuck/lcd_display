import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

/// Verifies optical material parameters and rendering.
void main() {
  test('flat material preserves the original surface', () {
    expect(LcdMaterial.flat.substrate, const LcdThemeData().surface);
    expect(LcdMaterial.flat.foreground, isNull);
  });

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

    final vector = LcdThemeData.material(
      material: material,
      cacheOptics: false,
    );
    expect(vector.surface, material.substrate);
    expect(vector.foreground, material.foreground);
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
    expect(flat.diagnostics, defaults.diagnostics);
  });

  testWidgets('optical gradients stay static while digits change', (
    tester,
  ) async {
    const material = LcdMaterial(
      illumination: .65,
      edgeShadow: .35,
      reflection: .18,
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

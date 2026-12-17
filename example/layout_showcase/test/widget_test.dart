import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';
// First-party test of the internal palette preview.
// ignore: implementation_imports
import 'package:lcd_display/src/lcd_palette.dart';
import 'package:lcd_display_layout_showcase_example/main.dart';
import 'package:material_ui/material_ui.dart';

/// Registers widget tests for this example.
void main() {
  testWidgets('example renders', (tester) async {
    await tester.pumpWidget(const LayoutShowcaseApp());
    expect(find.text('LCD layout showcase'), findsOneWidget);
    for (final theme in tester.widgetList<LcdTheme>(find.byType(LcdTheme))) {
      expect(theme.data.foreground, isNull);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('reflective material applies to stock and custom layouts', (
    tester,
  ) async {
    const material = LcdMaterial.reflective;
    await tester.pumpWidget(const LayoutShowcaseApp(material: material));
    void expectReflective() {
      final themes = tester.widgetList<LcdTheme>(find.byType(LcdTheme));
      expect(themes, isNotEmpty);
      for (final theme in themes) {
        expect(theme.data.surface, material.cachedSubstrate);
        expect(theme.data.foreground, material.cachedForeground);
      }
    }

    expectReflective();
    final dropdown = tester.widget<DropdownButton<int>>(
      find.byType(DropdownButton<int>).at(1),
    );
    dropdown.onChanged!(LcdLayout.values.length);
    await tester.pump();
    expect(find.byType(LcdInstrumentLayout), findsNothing);
    expectReflective();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('silver palette preserves geometry and optical settings', (
    tester,
  ) async {
    const palette = LcdPalette.neutralSilver;
    const insetLine = LcdPerimeterLine(inset: 15, width: 2);
    for (final material in [
      LcdMaterial.flat,
      LcdMaterial.reflective,
      const LcdMaterial(reflection: .2, perimeterLine: insetLine),
    ]) {
      final expected = LcdMaterial(
        lightColor: palette.substrateLight,
        darkColor: palette.substrateDark,
        borderColor: palette.border,
        cornerRadius: material.cornerRadius,
        grain: material.grain,
        illumination: material.illumination,
        edgeShadow: material.edgeShadow,
        reflection: material.reflection,
        lightAngle: material.lightAngle,
        perimeterLine: material.perimeterLine == null
            ? null
            : const LcdPerimeterLine(
                inset: 15,
                width: 2,
                color: Color(0x66777e76),
              ),
      );
      await tester.pumpWidget(LayoutShowcaseApp(material: material));
      final bounds = tester.getRect(find.byType(LcdInstrumentLayout).first);

      await tester.pumpWidget(
        LayoutShowcaseApp(material: material, palette: palette),
      );
      expect(tester.getRect(find.byType(LcdInstrumentLayout).first), bounds);
      final themes = tester.widgetList<LcdTheme>(find.byType(LcdTheme));
      expect(themes, isNotEmpty);
      for (final theme in themes) {
        expect(theme.data.surface, expected.cachedSubstrate);
        expect(theme.data.foreground, expected.cachedForeground);
        expect(theme.data.activeColor, const Color(0xff222822));
        expect(theme.data.inactiveColor, palette.inactiveInk);
        expect(
          theme.data.annunciatorHighlightTextColor,
          palette.substrateLight,
        );
        expect(theme.data.ghostColor, LcdPalette.transparent);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('font selection uses a stable preset index', (tester) async {
    await tester.pumpWidget(const LayoutShowcaseApp());
    final finder = find.byType(DropdownButton<int>).first;
    final dropdown = tester.widget<DropdownButton<int>>(finder);
    expect(dropdown.value, 2);
    dropdown.onChanged!(1);
    await tester.pump();
    final selected = tester.widget<DropdownButton<int>>(finder);
    expect(selected.value, 1);
    expect(selected.items!.where((item) => item.value == 1).length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom canvas can be selected independently of presets', (
    tester,
  ) async {
    await tester.pumpWidget(const LayoutShowcaseApp());
    final dropdown = tester.widget<DropdownButton<int>>(
      find.byType(DropdownButton<int>).at(1),
    );
    dropdown.onChanged!(LcdLayout.values.length);
    await tester.pump();
    expect(find.byType(LcdInstrumentLayout), findsNothing);
    expect(find.byType(LcdCanvas), findsOneWidget);
    expect(find.byType(LcdReadout), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });
}

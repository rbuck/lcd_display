import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';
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

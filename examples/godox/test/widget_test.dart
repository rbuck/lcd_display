import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display_godox_example/main.dart';
import 'package:material_ui/material_ui.dart';

/// Registers widget tests for this example.
void main() {
  testWidgets('example renders', (tester) async {
    await tester.pumpWidget(const GodoxExampleApp());
    expect(find.text('Photographic readout'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('font selection uses a stable preset index', (tester) async {
    await tester.pumpWidget(const GodoxExampleApp());
    final finder = find.byType(DropdownButton<int>);
    await tester.scrollUntilVisible(finder, 150);
    final dropdown = tester.widget<DropdownButton<int>>(finder);
    expect(dropdown.value, 2);
    dropdown.onChanged!(1);
    await tester.pump();
    final selected = tester.widget<DropdownButton<int>>(finder);
    expect(selected.value, 1);
    expect(selected.items!.where((item) => item.value == 1).length, 1);
    expect(tester.takeException(), isNull);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display_layout_showcase_example/main.dart';
import 'package:material_ui/material_ui.dart';

/// Registers widget tests for this example.
void main() {
  testWidgets('example renders', (tester) async {
    await tester.pumpWidget(const LayoutShowcaseApp());
    expect(find.text('LCD layout showcase'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
}

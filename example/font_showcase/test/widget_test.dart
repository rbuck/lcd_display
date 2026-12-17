import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display_font_showcase_example/main.dart';

/// Registers widget tests for this example.
void main() {
  testWidgets('example renders', (tester) async {
    await tester.pumpWidget(const FontShowcaseApp());
    expect(find.text('LCD font showcase'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

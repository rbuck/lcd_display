import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display_layout_showcase_example/main.dart';

void main() {
  testWidgets('example renders', (tester) async {
    await tester.pumpWidget(const LayoutShowcaseApp());
    expect(find.text('LCD layout showcase'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

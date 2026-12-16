import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display_godox_example/main.dart';

void main() {
  testWidgets('example renders', (tester) async {
    await tester.pumpWidget(const GodoxExampleApp());
    expect(find.text('Photographic readout'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

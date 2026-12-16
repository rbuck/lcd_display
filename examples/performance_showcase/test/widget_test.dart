import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';
import 'package:lcd_display_performance_showcase_example/main.dart';
import 'package:material_ui/material_ui.dart';

/// Verifies the default workload renders without beginning a timed run.
void main() {
  testWidgets('performance showcase renders six readouts', (tester) async {
    await tester.pumpWidget(const PerformanceShowcaseApp());
    expect(find.text('LCD performance'), findsOneWidget);
    expect(find.text('Start benchmark'), findsOneWidget);
    expect(find.byType(LcdReadout), findsNWidgets(6));
    expect(tester.takeException(), isNull);
  });

  testWidgets('isolated lighting is selectable without starting a run', (
    tester,
  ) async {
    await tester.pumpWidget(const PerformanceShowcaseApp());
    await tester.tap(find.text('Flat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lighting').last);
    await tester.pumpAndSettle();
    final theme = tester.widget<LcdTheme>(find.byType(LcdTheme)).data;
    final surface = theme.surface as BoxDecoration;
    expect(surface.gradient, isA<LinearGradient>());
    expect(surface.image, isNull);
    expect(theme.foreground, isNull);
    expect(find.byType(LcdReadout), findsNWidgets(6));
    expect(tester.takeException(), isNull);
  });
}

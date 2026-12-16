import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

Widget host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(child: SizedBox(width: 344.5, height: 162, child: child)),
);

Finder readout(String value) => find.byWidgetPredicate(
  (widget) => widget is LcdText && widget.value == value,
);

void main() {
  testWidgets('all layouts render and mode labels remain actionable', (
    tester,
  ) async {
    var selections = 0;
    for (final layout in LcdLayout.values) {
      await tester.pumpWidget(
        host(
          LcdInstrumentLayout(
            layout: layout,
            annunciators: [
              const LcdAnnunciator('LENS'),
              LcdAnnunciator('DRAW', selected: true, onTap: () => selections++),
              const LcdAnnunciator('XTNS'),
              const LcdAnnunciator('INCR'),
            ],
            input: const LcdReadout(value: '1000', unit: 'mm'),
            result: const LcdReadout(
              value: '13',
              secondary: '+0.3',
              unit: 'STOPS',
            ),
          ),
        ),
      );
      expect(readout('1000'), findsOneWidget);
      expect(readout('13'), findsOneWidget);
      expect(readout('+0.3'), findsOneWidget);
      await tester.tap(find.text('DRAW'));
      expect(tester.takeException(), isNull);
    }
    expect(selections, LcdLayout.values.length);
  });

  testWidgets('reserved prefix and secondary hold the primary field in place', (
    tester,
  ) async {
    Widget frame(String value, String? prefix, String? secondary) => host(
      LcdReadout(
        value: value,
        prefix: prefix,
        secondary: secondary,
        reservePrefix: true,
        reserveSecondary: true,
        referenceText: '888',
      ),
    );
    await tester.pumpWidget(frame('125', '1/', '+0.3'));
    final first = tester.getRect(readout('125'));
    await tester.pumpWidget(frame('2', null, null));
    final second = tester.getRect(readout('2'));
    expect(second, first);
    expect(tester.takeException(), isNull);
  });

  testWidgets('readout exposes an accessible combined description', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        host(
          const LcdReadout(
            value: '13',
            secondary: '+0.3',
            unit: 'STOPS',
            semanticLabel: 'Thirteen and one third stops',
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('Thirteen and one third stops'),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('a custom renderer can replace the default renderer', (
    tester,
  ) async {
    final renderer = _CountingRenderer();
    await tester.pumpWidget(host(LcdText('40', renderer: renderer)));
    expect(renderer.paints, greaterThan(0));
  });
}

class _CountingRenderer extends LcdRenderer {
  int paints = 0;

  @override
  void paint(Canvas canvas, LcdRun run, LcdThemeData theme) {
    paints++;
  }
}

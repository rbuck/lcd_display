import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

/// Hosts a widget in a bounded test display.
Widget host(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(child: SizedBox(width: 344.5, height: 162, child: child)),
);

/// Finds a segmented readout displaying the given string.
Finder readout(String value) => find.byWidgetPredicate(
  (widget) => widget is LcdText && widget.value == value,
);

/// Registers the LCD widget regression tests.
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
    // Creates a readout with stable reserved fields for comparison.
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

  testWidgets('unit reservation keeps the primary digit slot stable', (
    tester,
  ) async {
    Widget frame(String? unit) =>
        host(LcdReadout(value: '125', unit: unit, reserveUnit: true));
    await tester.pumpWidget(frame('mm'));
    final before = tester.getRect(readout('125'));
    await tester.pumpWidget(frame(null));
    expect(tester.getRect(readout('125')), before);
    expect(find.text('mm'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('custom canvas positions multiple arbitrary fields', (
    tester,
  ) async {
    var taps = 0;
    const first = ValueKey('first');
    const second = ValueKey('second');
    const third = ValueKey('third');
    await tester.pumpWidget(
      host(
        LcdCanvas(
          referenceSize: const Size(689, 324),
          showSurface: false,
          children: [
            const LcdSlot(
              rect: Rect.fromLTWH(20, 40, 200, 80),
              child: LcdText('123', key: first),
            ),
            const LcdSlot(
              rect: Rect.fromLTWH(240, 40, 400, 80),
              child: LcdReadout(value: '456', key: second),
            ),
            const LcdDivider(rect: Rect.fromLTWH(20, 130, 620, 2)),
            LcdSlot(
              rect: const Rect.fromLTWH(40, 150, 600, 130),
              child: GestureDetector(
                key: third,
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
              ),
            ),
          ],
        ),
      ),
    );
    final origin = tester.getTopLeft(find.byType(LcdCanvas));
    expect(
      tester.getRect(find.byKey(first)),
      (origin + const Offset(10, 20)) & const Size(100, 40),
    );
    expect(
      tester.getRect(find.byKey(second)),
      (origin + const Offset(120, 20)) & const Size(200, 40),
    );
    expect(
      tester.getRect(find.byKey(third)),
      (origin + const Offset(20, 75)) & const Size(300, 65),
    );
    expect(find.byType(LcdSurface), findsNothing);
    await tester.tap(find.byKey(third));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stock layouts preserve the calibrated slot geometry', (
    tester,
  ) async {
    const input = ValueKey('input');
    const result = ValueKey('result');
    const slots = [
      (Rect.fromLTWH(171, 172, 347, 144), Rect.fromLTWH(30, 10, 629, 144)),
      (Rect.fromLTWH(148, 32, 233, 260), Rect.fromLTWH(405, 32, 255, 260)),
      (Rect.fromLTWH(160, 170, 500, 144), Rect.fromLTWH(160, 10, 500, 144)),
      (Rect.fromLTWH(20, 76, 314, 228), Rect.fromLTWH(355, 76, 314, 228)),
      (Rect.fromLTWH(20, 20, 306, 198), Rect.fromLTWH(353, 24, 318, 276)),
    ];
    for (final layout in LcdLayout.values) {
      await tester.pumpWidget(
        host(
          LcdInstrumentLayout(
            layout: layout,
            annunciators: const [],
            input: const SizedBox(key: input),
            result: const SizedBox(key: result),
          ),
        ),
      );
      final origin = tester.getTopLeft(find.byType(LcdCanvas));
      final (i, r) = slots[layout.index];
      Rect scaled(Rect rect) =>
          (origin + rect.topLeft * .5) &
          Size(rect.width * .5, rect.height * .5);
      expect(tester.getRect(find.byKey(input)), scaled(i));
      expect(tester.getRect(find.byKey(result)), scaled(r));
      expect(find.byType(LcdSurface), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('annunciator selection preserves label bounds', (tester) async {
    Widget frame(bool selected) => host(
      LcdTheme(
        data: const LcdThemeData(
          annunciatorStyle: TextStyle(fontSize: 24, fontFamily: 'sans-serif'),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: LcdAnnunciatorLabel(
            annunciator: LcdAnnunciator('Proportional', selected: selected),
          ),
        ),
      ),
    );
    await tester.pumpWidget(frame(false));
    final before = tester.getRect(find.byType(LcdAnnunciatorLabel));
    await tester.pumpWidget(frame(true));
    expect(tester.getRect(find.byType(LcdAnnunciatorLabel)), before);
    expect(find.text('Proportional'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('annunciator groups support application-defined counts', (
    tester,
  ) async {
    var taps = 0;
    for (final arrangement in LcdAnnunciatorArrangement.values) {
      await tester.pumpWidget(
        host(
          LcdAnnunciatorGroup(
            arrangement: arrangement,
            columns: 3,
            annunciators: [
              for (var i = 0; i < 7; i++)
                LcdAnnunciator('M$i', selected: i == 2, onTap: () => taps++),
            ],
          ),
        ),
      );
      expect(find.byType(LcdAnnunciatorLabel), findsNWidgets(7));
      await tester.tap(find.text('M2'));
      expect(tester.takeException(), isNull);
    }
    expect(taps, 3);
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

  testWidgets('all presets render numeric and fractional readouts', (
    tester,
  ) async {
    for (final font in LcdFonts.all) {
      await tester.pumpWidget(
        host(
          LcdTheme(
            data: LcdThemeData(font: font, ghostColor: const Color(0x24707a5d)),
            child: const LcdReadout(
              prefix: '1/',
              value: '125',
              secondary: '⅓',
              unit: 's',
            ),
          ),
        ),
      );
      expect(readout('125'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: font.name);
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

/// Test renderer that counts its paint invocations.
class _CountingRenderer extends LcdRenderer {
  /// Number of times the renderer has been called.
  int paints = 0;

  /// Records a paint call without drawing.
  @override
  void paint(Canvas canvas, LcdRun run, LcdThemeData theme) {
    paints++;
  }
}

import 'dart:math' as math;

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

  testWidgets('trailing digits share a baseline and combined unit center', (
    tester,
  ) async {
    for (final font in LcdFonts.all) {
      await tester.pumpWidget(
        host(
          LcdReadout(
            value: '13',
            secondary: '+0.3',
            secondaryPlacement: LcdSecondaryPlacement.trailing,
            unit: 'STOPS',
            font: font,
          ),
        ),
      );
      final primary = tester.getRect(readout('13'));
      final secondary = tester.getRect(readout('+0.3'));
      final combined = primary.expandToInclude(secondary);
      expect(primary.bottom, closeTo(secondary.bottom, 1e-8));
      expect(secondary.height, closeTo(primary.height * .4, 1e-8));
      expect(
        secondary.left - primary.right,
        closeTo(primary.height * font.segmentThickness / font.height, 1e-8),
      );
      expect(
        tester.getCenter(find.text('STOPS')).dx,
        closeTo(combined.center.dx, 1e-8),
      );
      expect(tester.takeException(), isNull, reason: font.name);
    }
  });

  testWidgets('reserved trailing field remains stable when extinguished', (
    tester,
  ) async {
    Widget frame(String value, String? secondary) => host(
      LcdReadout(
        value: value,
        referenceText: '88',
        secondary: secondary,
        secondaryPlacement: LcdSecondaryPlacement.trailing,
        reserveSecondary: true,
        reserveUnit: true,
        unit: 'STOPS',
      ),
    );
    // Start blank so the reservation cannot depend on a previous value.
    await tester.pumpWidget(frame('1', null));
    final primary = tester.getRect(readout('1'));
    final blank = tester.getRect(readout(''));
    await tester.pumpWidget(frame('13', '+0.3'));
    expect(tester.getRect(readout('13')), primary);
    expect(tester.getRect(readout('+0.3')), blank);
    await tester.pumpWidget(frame('2', null));
    expect(tester.getRect(readout('2')), primary);
    expect(tester.getRect(readout('')), blank);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reference envelope keeps digit height across notation changes', (
    tester,
  ) async {
    for (final font in LcdFonts.all) {
      for (final layout in LcdLayout.values) {
        final placement =
            layout == LcdLayout.classic || layout == LcdLayout.stacked
            ? LcdSecondaryPlacement.trailing
            : LcdSecondaryPlacement.below;
        Widget frame(String value, String? secondary) => host(
          LcdInstrumentLayout(
            layout: layout,
            annunciators: const [],
            input: const LcdReadout(value: '1000', unit: 'mm'),
            result: LcdReadout(
              value: value,
              secondary: secondary,
              referenceText: '88⅔',
              secondaryReferenceText: '+8.8',
              secondaryPlacement: placement,
              font: font,
              unit: 'STOPS',
            ),
          ),
        );

        // Start with a whole value: no previously visible field is needed
        // to establish the reference size.
        await tester.pumpWidget(frame('2', null));
        final whole = tester.getRect(readout('2'));
        expect(readout(''), findsNothing);
        final canvas = tester.getRect(find.byType(LcdCanvas));
        expect(whole.top, greaterThanOrEqualTo(canvas.top + 12 - 1e-8));
        expect(
          tester.getCenter(find.text('STOPS')).dy - whole.bottom,
          lessThan(24),
        );
        for (final (value, secondary) in [
          ('13', '+0.3'),
          ('13⅓', null),
          ('1', '+0.5'),
          ('1½', null),
          ('2', null),
        ]) {
          await tester.pumpWidget(frame(value, secondary));
          expect(
            tester.getRect(readout(value)).height,
            closeTo(whole.height, 1e-8),
            reason: '${font.name} ${layout.name} $value',
          );
          if (secondary == null) {
            expect(readout(''), findsNothing);
            expect(find.byType(LcdText), findsNWidgets(2));
          } else {
            expect(readout(secondary), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
      }
    }
  });

  testWidgets('trailing field fits oversized values in narrow slots', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(
        const Center(
          child: SizedBox(
            width: 80,
            height: 35,
            child: LcdReadout(
              value: '123456',
              secondary: '+123.456',
              secondaryReferenceText: '+8.8',
              secondaryPlacement: LcdSecondaryPlacement.trailing,
              prefix: '1/',
              unit: 's',
            ),
          ),
        ),
      ),
    );
    final primary = tester.getRect(readout('123456'));
    final secondary = tester.getRect(readout('+123.456'));
    expect(primary.bottom, closeTo(secondary.bottom, 1e-8));
    expect(primary.right, lessThan(secondary.left));
    expect(primary.expandToInclude(secondary).width, lessThanOrEqualTo(80));
    expect(tester.takeException(), isNull);
  });

  testWidgets('unit alignment is independent of primary digit alignment', (
    tester,
  ) async {
    for (final placement in LcdSecondaryPlacement.values) {
      for (final alignment in [
        Alignment.centerLeft,
        Alignment.center,
        Alignment.centerRight,
      ]) {
        Widget frame(String value) => host(
          LcdReadout(
            value: value,
            referenceText: '8888',
            valueAlignment: Alignment.centerRight,
            unit: 'mm',
            unitAlignment: alignment,
            prefix: '1/',
            reservePrefix: true,
            secondary: '+0.3',
            secondaryReferenceText: '+8.8',
            secondaryPlacement: placement,
          ),
        );

        await tester.pumpWidget(frame('9'));
        final region = tester.getRect(find.byType(LcdReadout));
        final bodyLeft = region.left + region.width * .23;
        final label = tester.getRect(find.text('mm'));
        final available = region.right - bodyLeft - label.width;
        final expectedLeft = bodyLeft + available * (alignment.x + 1) / 2;
        expect(label.left, closeTo(expectedLeft, 1e-8));
        final primary = tester.getRect(readout('9'));
        expect(
          tester.widget<LcdText>(readout('9')).alignment,
          Alignment.centerRight,
        );

        for (final value in ['99', '100', '1000']) {
          await tester.pumpWidget(frame(value));
          expect(tester.getRect(find.text('mm')), label);
          expect(tester.getRect(readout(value)), primary);
          expect(tester.takeException(), isNull);
        }
      }
    }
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

  testWidgets('stock layouts share gaps without accumulating padding', (
    tester,
  ) async {
    const input = ValueKey('input');
    const result = ValueKey('result');
    for (final layout in LcdLayout.values) {
      await tester.pumpWidget(
        host(
          LcdInstrumentLayout(
            layout: layout,
            annunciators: const [],
            input: const SizedBox(key: input),
            result: const SizedBox(key: result),
            showSurface: false,
          ),
        ),
      );
      final canvas = tester.getRect(find.byType(LcdCanvas));
      final i = tester.getRect(find.byKey(input));
      final r = tester.getRect(find.byKey(result));
      final d = tester.getRect(find.byType(ColoredBox));
      final modes = tester.getRect(find.byType(LcdAnnunciatorGroup));
      // The host fits the reference canvas at half scale.
      const margin = 12.0;
      const gap = 12.0;
      const clearance = 12.0;
      final usable = canvas.deflate(margin);
      final regions = [i, r, d, modes];
      for (var index = 0; index < regions.length; index++) {
        final rect = regions[index];
        expect(rect.isEmpty, isFalse);
        expect(rect.left, greaterThanOrEqualTo(usable.left - 1e-8));
        expect(rect.top, greaterThanOrEqualTo(usable.top - 1e-8));
        expect(rect.right, lessThanOrEqualTo(usable.right + 1e-8));
        expect(rect.bottom, lessThanOrEqualTo(usable.bottom + 1e-8));
        for (final other in regions.skip(index + 1)) {
          expect(rect.overlaps(other), isFalse, reason: layout.name);
        }
      }

      if (layout == LcdLayout.classic || layout == LcdLayout.stacked) {
        expect(d.height, closeTo(.7, 1e-8));
        expect(d.top - r.bottom, closeTo(clearance, 1e-8));
        expect(i.top - d.bottom, closeTo(clearance, 1e-8));
        expect(canvas.bottom - i.bottom, closeTo(margin, 1e-8));
        expect(i.height, closeTo(r.height, 1e-8));
        expect(i.left - modes.right, closeTo(gap, 1e-8));
        if (layout == LcdLayout.stacked) {
          expect(i.center.dx, closeTo(r.center.dx, 1e-8));
        }
      } else {
        expect(d.width, closeTo(.7, 1e-8));
        expect(d.left - i.right, closeTo(clearance, 1e-8));
        expect(r.left - d.right, closeTo(clearance, 1e-8));
        expect(canvas.right - r.right, closeTo(margin, 1e-8));
        expect(i.width, closeTo(r.width, 1e-8));
        if (layout == LcdLayout.sideBySide) {
          expect(i.left - modes.right, closeTo(gap, 1e-8));
        } else {
          expect(i.left - canvas.left, closeTo(margin, 1e-8));
        }
        if (layout == LcdLayout.resultPriority) {
          expect(r.height, greaterThan(i.height));
          expect(modes.top - i.bottom, closeTo(gap, 1e-8));
        }
        if (layout == LcdLayout.annunciatorStrip) {
          expect(i.top - modes.bottom, closeTo(gap, 1e-8));
        }
      }
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('linear tracks distinguish shared gaps and divider clearance', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    const c = ValueKey('c');
    for (final axis in Axis.values) {
      await tester.pumpWidget(
        host(
          LcdLinearLayout(
            axis: axis,
            gap: 10,
            dividerClearance: 7,
            dividerThickness: 2,
            tracks: const [
              LcdTrack.fixed(extent: 30, child: SizedBox(key: a)),
              LcdTrack.flex(child: SizedBox(key: b)),
              LcdTrack.divider(),
              LcdTrack.flex(weight: 2, child: SizedBox(key: c)),
            ],
          ),
        ),
      );
      final first = tester.getRect(find.byKey(a));
      final second = tester.getRect(find.byKey(b));
      final third = tester.getRect(find.byKey(c));
      final rule = tester.getRect(find.byType(ColoredBox));
      double start(Rect rect) => axis == Axis.horizontal ? rect.left : rect.top;
      double end(Rect rect) =>
          axis == Axis.horizontal ? rect.right : rect.bottom;
      double extent(Rect rect) => end(rect) - start(rect);
      expect(extent(first), closeTo(30, 1e-8));
      expect(start(second) - end(first), closeTo(10, 1e-8));
      expect(start(rule) - end(second), closeTo(7, 1e-8));
      expect(start(third) - end(rule), closeTo(7, 1e-8));
      expect(extent(rule), closeTo(2, 1e-8));
      expect(extent(third), closeTo(2 * extent(second), 1e-8));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('slot padding is separate from parent-owned gaps', (
    tester,
  ) async {
    const a = ValueKey('a');
    const b = ValueKey('b');
    await tester.pumpWidget(
      host(
        const LcdRow(
          gap: 10,
          tracks: [
            LcdTrack.flex(
              padding: EdgeInsets.all(5),
              child: SizedBox(key: a),
            ),
            LcdTrack.flex(child: SizedBox(key: b)),
          ],
        ),
      ),
    );
    final first = tester.getRect(find.byKey(a));
    final second = tester.getRect(find.byKey(b));
    expect(second.left - first.right, closeTo(15, 1e-8));
    expect(second.width - first.width, closeTo(10, 1e-8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('readout and unit are centered within their allocated region', (
    tester,
  ) async {
    const input = ValueKey('input');
    for (final layout in LcdLayout.values) {
      await tester.pumpWidget(
        host(
          LcdInstrumentLayout(
            layout: layout,
            annunciators: const [],
            input: const LcdReadout(
              key: input,
              value: '500',
              referenceText: '888',
              unit: 'mm',
              font: LcdFonts.flash,
            ),
            result: const LcdReadout(value: '13', secondary: '+0.3'),
          ),
        ),
      );
      final region = tester.getRect(find.byKey(input));
      final digits = tester.getRect(readout('500'));
      final unit = tester.getCenter(find.text('mm'));
      final unitHeight = math.min(16.0, region.height * .15);
      final groupBottom = unit.dy + unitHeight / 2;
      expect(digits.center.dx, closeTo(region.center.dx, 1e-8));
      expect(unit.dx, closeTo(region.center.dx, 1e-8));
      expect((digits.top + groupBottom) / 2, closeTo(region.center.dy, 1e-8));
      expect(tester.takeException(), isNull, reason: layout.name);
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

  testWidgets('annunciator highlighting is independent and stable', (
    tester,
  ) async {
    const theme = LcdThemeData(
      annunciatorHighlightTextColor: Color(0xffe0eacb),
    );
    var taps = 0;
    Rect? bounds;
    Rect? labelBounds;
    for (final selected in [false, true]) {
      for (final highlighted in [false, true]) {
        await tester.pumpWidget(
          host(
            LcdTheme(
              data: theme,
              child: Align(
                alignment: Alignment.centerLeft,
                child: LcdAnnunciatorLabel(
                  annunciator: LcdAnnunciator(
                    'DRAW',
                    selected: selected,
                    highlighted: highlighted,
                    onTap: () => taps++,
                  ),
                ),
              ),
            ),
          ),
        );
        final label = find.byType(LcdAnnunciatorLabel);
        final box = find.descendant(
          of: label,
          matching: find.byType(DecoratedBox),
        );
        bounds ??= tester.getRect(label);
        labelBounds ??= tester.getRect(box);
        expect(tester.getRect(label), bounds);
        expect(tester.getRect(box), labelBounds);
        final decoration =
            tester.widget<DecoratedBox>(box).decoration as BoxDecoration;
        expect(decoration.color, highlighted ? theme.activeColor : null);
        final text = tester.widget<Text>(find.text('DRAW'));
        expect(
          text.style!.color,
          highlighted
              ? theme.annunciatorHighlightTextColor
              : selected
              ? theme.activeColor
              : theme.inactiveColor,
        );
        expect(
          find.descendant(of: label, matching: find.byType(CustomPaint)),
          selected ? findsOneWidget : findsNothing,
        );
        final semantics = tester.widget<Semantics>(
          find.descendant(of: label, matching: find.byType(Semantics)),
        );
        expect(semantics.properties.selected, selected);
        await tester.tap(find.text('DRAW'));
        expect(tester.takeException(), isNull);
      }
    }
    expect(taps, 4);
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

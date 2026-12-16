import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

/// Verifies independent static layers and the existing stroke-path cache.
void main() {
  testWidgets('changing readings leaves both static layers unpainted', (
    tester,
  ) async {
    final diagnostics = LcdDiagnostics();
    final theme = LcdThemeData(
      diagnostics: diagnostics,
      foreground: const BoxDecoration(color: Color(0x08000000)),
    );
    final value = ValueNotifier('8888');
    addTearDown(value.dispose);

    // Rebuild the entire surface, not merely the text, on each reading.
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: LcdTheme(
          data: theme,
          child: Center(
            child: ValueListenableBuilder<String>(
              valueListenable: value,
              builder: (context, reading, child) => SizedBox(
                width: 300,
                height: 100,
                child: LcdSurface(
                  child: Center(child: LcdText(reading, referenceText: '8888')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(diagnostics.snapshot.substratePaints, greaterThan(0));
    expect(diagnostics.snapshot.foregroundPaints, greaterThan(0));

    diagnostics.reset();
    for (final reading in ['8888', '1234', '9999', '0123']) {
      value.value = reading;
      await tester.pump();
    }
    final totals = diagnostics.snapshot;
    expect(totals.substratePaints, 0);
    expect(totals.foregroundPaints, 0);
    expect(totals.textPaints, greaterThan(0));
    expect(totals.runMeasurements, greaterThan(0));
    expect(totals.pathHits, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('warming stroke paths avoids later cache misses', (tester) async {
    final diagnostics = LcdDiagnostics();
    final theme = LcdThemeData(diagnostics: diagnostics);
    final value = ValueNotifier('0123456789');
    addTearDown(value.dispose);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: LcdTheme(
          data: theme,
          child: Center(
            child: ValueListenableBuilder<String>(
              valueListenable: value,
              builder: (context, reading, child) => LcdText(reading),
            ),
          ),
        ),
      ),
    );
    diagnostics.reset();
    value.value = '9876543210';
    await tester.pump();
    final totals = diagnostics.snapshot;
    expect(totals.textPaints, greaterThan(0));
    expect(totals.pathHits, greaterThan(0));
    expect(totals.pathMisses, 0);
    expect(totals.foregroundPaints, 0);
  });

  testWidgets('readout measures each distinct text field only once', (
    tester,
  ) async {
    final diagnostics = LcdDiagnostics();
    Widget screen(
      String value,
      String? reference, {
      LcdFont font = LcdFonts.flash,
      double? spacing,
    }) => Directionality(
      textDirection: TextDirection.ltr,
      child: LcdTheme(
        data: LcdThemeData(diagnostics: diagnostics),
        child: Center(
          child: SizedBox(
            width: 300,
            height: 100,
            child: LcdReadout(
              value: value,
              referenceText: reference,
              secondary: '+0.3',
              font: font,
              letterSpacing: spacing,
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(screen('1234', '8888'));
    expect(diagnostics.snapshot.runMeasurements, 3);
    diagnostics.reset();
    await tester.pumpWidget(screen('4321', '8888'));
    expect(diagnostics.snapshot.runMeasurements, 2);
    diagnostics.reset();
    await tester.pumpWidget(screen('8888', '8888'));
    expect(diagnostics.snapshot.runMeasurements, 2);
    diagnostics.reset();
    await tester.pumpWidget(screen('42', '8888', font: LcdFonts.classic));
    expect(diagnostics.snapshot.runMeasurements, 3);
    diagnostics.reset();
    await tester.pumpWidget(
      screen('42', '8888', font: LcdFonts.classic, spacing: 2),
    );
    expect(diagnostics.snapshot.runMeasurements, 3);
    diagnostics.reset();
    await tester.pumpWidget(screen('42', '888'));
    expect(diagnostics.snapshot.runMeasurements, 3);
    diagnostics.reset();
    await tester.pumpWidget(screen('42', null));
    expect(diagnostics.snapshot.runMeasurements, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('trailing reference runs are cached independently', (
    tester,
  ) async {
    final diagnostics = LcdDiagnostics();
    Widget screen(String value, String? secondary, String reference) =>
        Directionality(
          textDirection: TextDirection.ltr,
          child: LcdTheme(
            data: LcdThemeData(diagnostics: diagnostics),
            child: Center(
              child: SizedBox(
                width: 300,
                height: 100,
                child: LcdReadout(
                  value: value,
                  referenceText: '8888',
                  secondary: secondary,
                  secondaryReferenceText: reference,
                  reserveSecondary: true,
                  secondaryPlacement: LcdSecondaryPlacement.trailing,
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(screen('1234', '+0.3', '+8.8'));
    expect(diagnostics.snapshot.runMeasurements, 4);
    diagnostics.reset();
    await tester.pumpWidget(screen('4321', null, '+8.8'));
    expect(diagnostics.snapshot.runMeasurements, 2);
    diagnostics.reset();
    await tester.pumpWidget(screen('42', '+0.5', '+88.8'));
    expect(diagnostics.snapshot.runMeasurements, 3);
    diagnostics.reset();
    await tester.pumpWidget(screen('43', '+0.7', '+88.8'));
    expect(diagnostics.snapshot.runMeasurements, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('premeasured runs are painted without remeasurement', (
    tester,
  ) async {
    final diagnostics = LcdDiagnostics();
    final run = LcdRun('123', LcdFonts.classic);
    final reference = LcdRun('8888', LcdFonts.classic);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: LcdTheme(
          data: LcdThemeData(diagnostics: diagnostics),
          child: Center(child: LcdText.measured(run, referenceRun: reference)),
        ),
      ),
    );
    expect(diagnostics.snapshot.runMeasurements, 0);
    expect(diagnostics.snapshot.textPaints, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('resizing or changing a decoration repaints its layer', (
    tester,
  ) async {
    final diagnostics = LcdDiagnostics();
    Widget screen(double width, Color color) => Directionality(
      textDirection: TextDirection.ltr,
      child: LcdTheme(
        data: LcdThemeData(
          diagnostics: diagnostics,
          surface: BoxDecoration(color: color),
          foreground: const BoxDecoration(color: Color(0x08000000)),
        ),
        child: Center(
          child: SizedBox(
            width: width,
            height: 80,
            child: const LcdSurface(child: LcdText('88')),
          ),
        ),
      ),
    );

    await tester.pumpWidget(screen(200, const Color(0xffa6b08f)));
    diagnostics.reset();
    await tester.pumpWidget(screen(240, const Color(0xffa6b08f)));
    expect(diagnostics.snapshot.substratePaints, greaterThan(0));
    expect(diagnostics.snapshot.foregroundPaints, greaterThan(0));

    diagnostics.reset();
    await tester.pumpWidget(screen(240, const Color(0xff8f9b7e)));
    expect(diagnostics.snapshot.substratePaints, greaterThan(0));
    expect(diagnostics.snapshot.foregroundPaints, 0);
  });

  testWidgets('foreground glass does not intercept interactions', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: LcdTheme(
          data: const LcdThemeData(
            foreground: BoxDecoration(color: Color(0x08000000)),
          ),
          child: Center(
            child: LcdSurface(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox(width: 200, height: 100),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(GestureDetector));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });
}

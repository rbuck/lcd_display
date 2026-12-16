import 'package:flutter/widgets.dart';

import 'lcd_theme.dart';

/// Alternative arrangements of mode annunciators and two independent readouts.
enum LcdLayout {
  classic,
  sideBySide,
  stacked,
  annunciatorStrip,
  resultPriority,
}

/// Presentation-only mode label, optionally interactive.
@immutable
class LcdAnnunciator {
  const LcdAnnunciator(this.label, {this.selected = false, this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;
}

/// Shows an annunciator without altering its size when selected.
class LcdAnnunciatorLabel extends StatelessWidget {
  const LcdAnnunciatorLabel({super.key, required this.annunciator});

  final LcdAnnunciator annunciator;

  @override
  Widget build(BuildContext context) {
    final theme = LcdTheme.of(context);
    final color = annunciator.selected
        ? theme.activeColor
        : theme.inactiveColor;
    return Semantics(
      label: annunciator.label,
      selected: annunciator.selected,
      button: annunciator.onTap != null,
      onTap: annunciator.onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: annunciator.onTap,
        excludeFromSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              child: annunciator.selected
                  ? CustomPaint(size: const Size(9, 11), painter: _Arrow(color))
                  : null,
            ),
            Flexible(
              child: Text(
                annunciator.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.annunciatorStyle.copyWith(
                  color: color,
                  fontWeight: annunciator.selected
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Arrow extends CustomPainter {
  const _Arrow(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()..addPolygon([
      const Offset(0, 0),
      Offset(size.width * .55, size.height / 2),
      Offset(0, size.height),
    ], true),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Arrow oldDelegate) => oldDelegate.color != color;
}

/// Layout-only component for a wide instrument LCD.
///
/// The 689×324 reference canvas is scaled uniformly, retaining the calibrated
/// proportions. The caller supplies arbitrary widgets for input and result;
/// there is no dependency on numeric model, units, or operating modes.
class LcdInstrumentLayout extends StatelessWidget {
  const LcdInstrumentLayout({
    super.key,
    required this.input,
    required this.result,
    required this.annunciators,
    this.layout = LcdLayout.sideBySide,
    this.showSurface = true,
  });

  static const referenceSize = Size(689, 324);
  final Widget input;
  final Widget result;
  final List<LcdAnnunciator> annunciators;
  final LcdLayout layout;
  final bool showSurface;

  @override
  Widget build(BuildContext context) {
    final ink = LcdTheme.of(context).inactiveColor;
    Widget slot(double x, double y, double w, double h, Widget child) =>
        Positioned(left: x, top: y, width: w, height: h, child: child);
    Widget line(double x, double y, double w, double h) =>
        slot(x, y, w, h, ColoredBox(color: ink));

    Widget column() => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final a in annunciators)
          Flexible(
            child: SizedBox(
              height: 36,
              child: Align(
                alignment: Alignment.centerLeft,
                child: LcdAnnunciatorLabel(annunciator: a),
              ),
            ),
          ),
      ],
    );
    Widget strip() => Row(
      children: [
        for (final a in annunciators)
          Expanded(
            child: Center(child: LcdAnnunciatorLabel(annunciator: a)),
          ),
      ],
    );
    Widget cluster() => LayoutBuilder(
      builder: (context, constraints) => Wrap(
        children: [
          for (final a in annunciators)
            SizedBox(
              width: constraints.maxWidth / 2,
              height: 34,
              child: LcdAnnunciatorLabel(annunciator: a),
            ),
        ],
      ),
    );

    final children = switch (layout) {
      LcdLayout.classic => <Widget>[
        slot(30, 10, 629, 144, result),
        line(32, 162, 625, 1.4),
        slot(28, 172, 128, 144, column()),
        slot(171, 172, 347, 144, input),
      ],
      LcdLayout.sideBySide => <Widget>[
        slot(26, 18, 115, 288, column()),
        slot(148, 32, 233, 260, input),
        line(392, 37, 1.4, 250),
        slot(405, 32, 255, 260, result),
      ],
      LcdLayout.stacked => <Widget>[
        slot(26, 18, 120, 288, column()),
        slot(160, 10, 500, 144, result),
        line(153, 162, 502, 1.4),
        slot(160, 170, 500, 144, input),
      ],
      LcdLayout.annunciatorStrip => <Widget>[
        slot(20, 12, 649, 50, strip()),
        slot(20, 76, 314, 228, input),
        line(344, 83, 1.4, 203),
        slot(355, 76, 314, 228, result),
      ],
      LcdLayout.resultPriority => <Widget>[
        slot(20, 20, 306, 198, input),
        slot(26, 235, 306, 72, cluster()),
        line(340, 35, 1.4, 254),
        slot(353, 24, 318, 276, result),
      ],
    };
    final content = SizedBox.fromSize(
      size: referenceSize,
      child: Stack(children: children),
    );
    return FittedBox(
      fit: BoxFit.contain,
      child: showSurface ? LcdSurface(child: content) : content,
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_theme.dart';

/// Presentation-only mode label, optionally interactive.
@immutable
class LcdAnnunciator {
  /// Creates a mode label with independent selection, highlighting and taps.
  const LcdAnnunciator(
    this.label, {
    this.selected = false,
    this.highlighted = false,
    this.onTap,
  });

  /// Text shown on the instrument.
  final String label;

  /// Whether the mode is currently selected.
  final bool selected;

  /// Whether to illuminate a rectangular background behind the label.
  ///
  /// Independent of [selected], which controls the arrow and bold text.
  /// Highlighting is visual only and does not change the selected state.
  final bool highlighted;

  /// Optional callback invoked when the label is tapped.
  final VoidCallback? onTap;
}

/// Shows an annunciator without altering its size when selected or highlighted.
class LcdAnnunciatorLabel extends StatefulWidget {
  /// Creates a label for the supplied annunciator.
  const LcdAnnunciatorLabel({super.key, required this.annunciator});

  /// Mode label and interaction state to display.
  final LcdAnnunciator annunciator;

  @override
  State<LcdAnnunciatorLabel> createState() => _LcdAnnunciatorLabelState();
}

class _LcdAnnunciatorLabelState extends State<LcdAnnunciatorLabel> {
  (String, TextStyle, TextDirection, TextScaler, Locale?, TextHeightBehavior?)?
  _metricsKey;
  Size _reserved = Size.zero;

  // A proportional font can have different advance widths and line heights
  // in normal and bold. Measure both only when typography or text changes.
  Size _measure(BuildContext context, TextStyle style, String label) {
    final defaults = DefaultTextStyle.of(context);
    final effective = defaults.style.merge(style);
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final locale = Localizations.maybeLocaleOf(context);
    final heightBehavior = defaults.textHeightBehavior;
    final key = (label, effective, direction, scaler, locale, heightBehavior);
    if (key == _metricsKey) return _reserved;

    var width = 0.0;
    var height = 0.0;
    for (final weight in [FontWeight.normal, FontWeight.bold]) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: effective.copyWith(fontWeight: weight),
        ),
        textDirection: direction,
        textScaler: scaler,
        locale: locale,
        textHeightBehavior: heightBehavior,
        maxLines: 1,
      );
      try {
        painter.layout();
        width = math.max(width, painter.width);
        height = math.max(height, painter.height);
      } finally {
        painter.dispose();
      }
    }
    _metricsKey = key;
    _reserved = Size(width.ceilToDouble(), height.ceilToDouble());
    return _reserved;
  }

  @override
  Widget build(BuildContext context) {
    final annunciator = widget.annunciator;
    final theme = LcdTheme.of(context);
    final color = annunciator.selected
        ? theme.activeColor
        : theme.inactiveColor;
    final reserved = _measure(
      context,
      theme.annunciatorStyle,
      annunciator.label,
    );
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
              height: 11,
              child: annunciator.selected
                  ? CustomPaint(size: const Size(9, 11), painter: _Arrow(color))
                  : null,
            ),
            Flexible(
              child: SizedBox(
                width: reserved.width,
                height: reserved.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: annunciator.highlighted ? theme.activeColor : null,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      annunciator.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.annunciatorStyle.copyWith(
                        color: annunciator.highlighted
                            ? theme.annunciatorHighlightTextColor
                            : color,
                        fontWeight: annunciator.selected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paints the selected-mode arrow.
class _Arrow extends CustomPainter {
  /// Creates an arrow painter with the supplied ink color.
  const _Arrow(this.color);

  /// Arrow ink color.
  final Color color;

  /// Draws the triangular selection marker.
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()..addPolygon([
      const Offset(0, 0),
      Offset(size.width * .55, size.height / 2),
      Offset(0, size.height),
    ], true),
    Paint()..color = color,
  );

  /// Repaints only when the marker color changes.
  @override
  bool shouldRepaint(_Arrow oldDelegate) => oldDelegate.color != color;
}

/// Arrangements of a group of individually selectable annunciators.
enum LcdAnnunciatorArrangement {
  /// Vertically centered labels, aligned to the left.
  column,

  /// Equal-width horizontal cells with centered labels.
  strip,

  /// A compact grid, starting at the upper left.
  cluster,
}

/// Reusable annunciator arrangement independent of the numeric readouts.
///
/// Selection and callbacks belong to the application. Use in a bounded
/// LCD slot (or an ordinary Flutter layout with equivalent constraints).
class LcdAnnunciatorGroup extends StatelessWidget {
  /// Creates a mode group in the specified arrangement.
  const LcdAnnunciatorGroup({
    super.key,
    required this.annunciators,
    this.arrangement = LcdAnnunciatorArrangement.column,
    this.columns = 2,
    this.itemHeight,
  }) : assert(columns > 0),
       assert(itemHeight == null || itemHeight > 0);

  /// Labels in visual order.
  final List<LcdAnnunciator> annunciators;

  /// Visual arrangement of the labels.
  final LcdAnnunciatorArrangement arrangement;

  /// Number of grid columns when using the cluster arrangement.
  final int columns;

  /// Desired row height in reference units (36 for columns, 34 for clusters).
  /// Bounded rows may shrink to fit; strips use the available height.
  final double? itemHeight;

  @override
  Widget build(BuildContext context) {
    if (annunciators.isEmpty) return const SizedBox.shrink();
    Widget label(LcdAnnunciator a) => LcdAnnunciatorLabel(annunciator: a);
    return switch (arrangement) {
      LcdAnnunciatorArrangement.column => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final a in annunciators)
            Flexible(
              child: SizedBox(
                height: itemHeight ?? 36,
                child: Align(alignment: Alignment.centerLeft, child: label(a)),
              ),
            ),
        ],
      ),
      LcdAnnunciatorArrangement.strip => Row(
        children: [
          for (final a in annunciators)
            Expanded(child: Center(child: label(a))),
        ],
      ),
      LcdAnnunciatorArrangement.cluster => LayoutBuilder(
        builder: (context, constraints) {
          final rows = (annunciators.length + columns - 1) ~/ columns;
          final desired = itemHeight ?? 34.0;
          final height = constraints.hasBoundedHeight
              ? math.min(desired, constraints.maxHeight / rows)
              : desired;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var row = 0; row < rows; row++)
                SizedBox(
                  height: height,
                  child: Row(
                    children: [
                      for (var col = 0; col < columns; col++)
                        Expanded(
                          child: row * columns + col < annunciators.length
                              ? label(annunciators[row * columns + col])
                              : const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    };
  }
}

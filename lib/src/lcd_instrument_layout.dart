import 'package:flutter/widgets.dart';

import 'lcd_annunciator.dart';
import 'lcd_canvas.dart';

/// Alternative arrangements of mode annunciators and two independent readouts.
enum LcdLayout {
  /// Result above input, with annunciators in the lower row.
  classic,

  /// Annunciators, input and result in adjacent columns.
  sideBySide,

  /// Full-height annunciators beside vertically stacked readouts.
  stacked,

  /// Horizontal annunciators above adjacent readouts.
  annunciatorStrip,

  /// Prominent result beside input and a compact mode cluster.
  resultPriority,
}

/// Layout-only component for a wide instrument LCD.
///
/// The 689×324 reference canvas is scaled uniformly, retaining the calibrated
/// proportions. The caller supplies arbitrary widgets for input and result;
/// there is no dependency on numeric model, units, or operating modes.
class LcdInstrumentLayout extends StatelessWidget {
  /// Creates a layout for two readouts and their mode labels.
  const LcdInstrumentLayout({
    super.key,
    required this.input,
    required this.result,
    required this.annunciators,
    this.layout = LcdLayout.sideBySide,
    this.showSurface = true,
  });

  /// Reference canvas size used to preserve display proportions.
  static const referenceSize = Size(689, 324);

  /// Widget presenting the active input value.
  final Widget input;

  /// Widget presenting the calculated result.
  final Widget result;

  /// Mode labels in their intended display order.
  final List<LcdAnnunciator> annunciators;

  /// Selected arrangement of readouts and mode labels.
  final LcdLayout layout;

  /// Whether to paint the LCD substrate behind the content.
  final bool showSurface;

  /// Builds the themed display content and its layout.
  @override
  Widget build(BuildContext context) {
    Widget slot(double x, double y, double w, double h, Widget child) =>
        LcdSlot(rect: Rect.fromLTWH(x, y, w, h), child: child);
    Widget line(double x, double y, double w, double h) =>
        LcdDivider(rect: Rect.fromLTWH(x, y, w, h));

    Widget group(LcdAnnunciatorArrangement arrangement) => LcdAnnunciatorGroup(
      annunciators: annunciators,
      arrangement: arrangement,
    );

    final children = switch (layout) {
      LcdLayout.classic => <Widget>[
        slot(30, 10, 629, 144, result),
        line(32, 162, 625, 1.4),
        slot(28, 172, 128, 144, group(LcdAnnunciatorArrangement.column)),
        slot(171, 172, 347, 144, input),
      ],
      LcdLayout.sideBySide => <Widget>[
        slot(26, 18, 115, 288, group(LcdAnnunciatorArrangement.column)),
        slot(148, 32, 233, 260, input),
        line(392, 37, 1.4, 250),
        slot(405, 32, 255, 260, result),
      ],
      LcdLayout.stacked => <Widget>[
        slot(26, 18, 120, 288, group(LcdAnnunciatorArrangement.column)),
        slot(160, 10, 500, 144, result),
        line(153, 162, 502, 1.4),
        slot(160, 170, 500, 144, input),
      ],
      LcdLayout.annunciatorStrip => <Widget>[
        slot(20, 12, 649, 50, group(LcdAnnunciatorArrangement.strip)),
        slot(20, 76, 314, 228, input),
        line(344, 83, 1.4, 203),
        slot(355, 76, 314, 228, result),
      ],
      LcdLayout.resultPriority => <Widget>[
        slot(20, 20, 306, 198, input),
        slot(26, 235, 306, 72, group(LcdAnnunciatorArrangement.cluster)),
        line(340, 35, 1.4, 254),
        slot(353, 24, 318, 276, result),
      ],
    };
    return LcdCanvas(
      referenceSize: referenceSize,
      showSurface: showSurface,
      children: children,
    );
  }
}

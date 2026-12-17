import 'package:flutter/widgets.dart';

import 'lcd_annunciator.dart';
import 'lcd_canvas.dart';
import 'lcd_linear_layout.dart';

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
/// The 689×324 reference canvas is scaled uniformly. All stock arrangements
/// share exterior margins, parent-owned gaps and divider clearance. The caller
/// supplies arbitrary input and result widgets; the layout has no dependency
/// on numeric model, units, or operating modes.
class LcdInstrumentLayout extends StatelessWidget {
  /// Creates a layout for two readouts and their mode labels.
  const LcdInstrumentLayout({
    super.key,
    required this.input,
    required this.result,
    required this.annunciators,
    this.layout = LcdLayout.sideBySide,
    this.showSurface = true,
    this.margin = const EdgeInsets.all(24),
    this.horizontalGap = 24,
    this.verticalGap = 24,
    this.dividerClearance = 24,
    this.dividerThickness = 1.4,
  }) : assert(horizontalGap >= 0),
       assert(verticalGap >= 0),
       assert(dividerClearance >= 0),
       assert(dividerThickness > 0);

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

  /// Exterior clearance applied once to the entire reference canvas.
  final EdgeInsets margin;

  /// Shared gap between horizontally adjacent fields without a divider.
  final double horizontalGap;

  /// Shared gap between vertically adjacent fields without a divider.
  final double verticalGap;

  /// Clearance on either side of a divider, replacing the ordinary gap.
  final double dividerClearance;

  /// Visible rule thickness in reference units.
  final double dividerThickness;

  /// Builds the themed display content and its layout.
  @override
  Widget build(BuildContext context) {
    assert(margin.isNonNegative);
    final bounds = margin.deflateRect(Offset.zero & referenceSize);
    assert(!bounds.isEmpty);
    final modeWidth = bounds.width / 5;

    Widget modes(LcdAnnunciatorArrangement arrangement) => LcdAnnunciatorGroup(
      annunciators: annunciators,
      arrangement: arrangement,
    );
    LcdRow row(List<LcdTrack> tracks) => LcdRow(
      tracks: tracks,
      gap: horizontalGap,
      dividerClearance: dividerClearance,
      dividerThickness: dividerThickness,
    );
    LcdColumn column(List<LcdTrack> tracks) => LcdColumn(
      tracks: tracks,
      gap: verticalGap,
      dividerClearance: dividerClearance,
      dividerThickness: dividerThickness,
    );
    LcdTrack modeColumn() => LcdTrack.fixed(
      extent: modeWidth,
      child: modes(LcdAnnunciatorArrangement.column),
    );
    final i = LcdTrack.flex(child: input);
    final r = LcdTrack.flex(child: result);
    const divider = LcdTrack.divider();

    final content = switch (layout) {
      LcdLayout.classic => column([
        r,
        divider,
        LcdTrack.flex(child: row([modeColumn(), i])),
      ]),
      LcdLayout.sideBySide => row([modeColumn(), i, divider, r]),
      LcdLayout.stacked => row([
        modeColumn(),
        LcdTrack.flex(child: column([r, divider, i])),
      ]),
      LcdLayout.annunciatorStrip => column([
        LcdTrack.fixed(
          extent: bounds.height / 6,
          child: modes(LcdAnnunciatorArrangement.strip),
        ),
        LcdTrack.flex(child: row([i, divider, r])),
      ]),
      LcdLayout.resultPriority => row([
        LcdTrack.flex(
          child: column([
            i,
            LcdTrack.fixed(
              extent: bounds.height / 4,
              child: modes(LcdAnnunciatorArrangement.cluster),
            ),
          ]),
        ),
        divider,
        r,
      ]),
    };
    return LcdCanvas(
      referenceSize: referenceSize,
      showSurface: showSurface,
      children: [LcdSlot(rect: bounds, child: content)],
    );
  }
}

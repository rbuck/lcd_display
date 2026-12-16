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
/// The 689×324 reference canvas is scaled uniformly. All stock arrangements
/// share exterior margins, a field gutter and divider thickness. The caller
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

  // Stock reference rectangles are immutable and shared across readouts.
  static final _geometry = _stockGeometry();

  /// Builds the themed display content and its layout.
  @override
  Widget build(BuildContext context) {
    final geometry = _geometry[layout]!;
    final modes = LcdSlot(
      rect: geometry.modes,
      child: LcdAnnunciatorGroup(
        annunciators: annunciators,
        arrangement: geometry.arrangement,
      ),
    );
    final inputSlot = LcdSlot(rect: geometry.input, child: input);
    final resultSlot = LcdSlot(rect: geometry.result, child: result);
    final divider = LcdDivider(rect: geometry.divider);
    return LcdCanvas(
      referenceSize: referenceSize,
      showSurface: showSurface,
      children: switch (layout) {
        LcdLayout.classic => [resultSlot, divider, modes, inputSlot],
        LcdLayout.stacked => [modes, resultSlot, divider, inputSlot],
        LcdLayout.resultPriority => [inputSlot, modes, divider, resultSlot],
        _ => [modes, inputSlot, divider, resultSlot],
      },
    );
  }
}

typedef _StockGeometry = ({
  Rect input,
  Rect result,
  Rect modes,
  Rect divider,
  LcdAnnunciatorArrangement arrangement,
});

// Geometry is constructed once, independently of widget rebuilds.
Map<LcdLayout, _StockGeometry> _stockGeometry() {
  // Shared construction guides in reference units. All other positions
  // derive from the usable rectangle and proportional partitions.
  const horizontalMargin = 24.0;
  const verticalMargin = 12.0;
  const gutter = 8.0;
  const dividerThickness = 1.4;
  final bounds = Rect.fromLTRB(
    horizontalMargin,
    verticalMargin,
    LcdInstrumentLayout.referenceSize.width - horizontalMargin,
    LcdInstrumentLayout.referenceSize.height - verticalMargin,
  );
  final modeWidth = bounds.width / 5;
  final modeColumn = Rect.fromLTWH(
    bounds.left,
    bounds.top,
    modeWidth,
    bounds.height,
  );
  final body = Rect.fromLTRB(
    modeColumn.right + gutter,
    bounds.top,
    bounds.right,
    bounds.bottom,
  );

  // Each partition reserves identical clearance on either side of its
  // divider. Equal weights share the remaining extent equally.
  ({Rect first, Rect divider, Rect second}) split(Rect rect, Axis axis) {
    final horizontal = axis == Axis.horizontal;
    final extent = horizontal ? rect.width : rect.height;
    final half = (extent - 2 * gutter - dividerThickness) / 2;
    Rect along(double start, double length) => horizontal
        ? Rect.fromLTWH(rect.left + start, rect.top, length, rect.height)
        : Rect.fromLTWH(rect.left, rect.top + start, rect.width, length);
    return (
      first: along(0, half),
      divider: along(half + gutter, dividerThickness),
      second: along(half + 2 * gutter + dividerThickness, half),
    );
  }

  final rows = split(bounds, Axis.vertical);
  final bodyRows = split(body, Axis.vertical);
  final bodyColumns = split(body, Axis.horizontal);

  final strip = Rect.fromLTWH(
    bounds.left,
    bounds.top,
    bounds.width,
    bounds.height / 6,
  );
  final stripColumns = split(
    Rect.fromLTRB(
      bounds.left,
      strip.bottom + gutter,
      bounds.right,
      bounds.bottom,
    ),
    Axis.horizontal,
  );

  final priorityColumns = split(bounds, Axis.horizontal);
  final left = priorityColumns.first;
  final cluster = Rect.fromLTRB(
    left.left,
    left.bottom - bounds.height / 4,
    left.right,
    left.bottom,
  );

  return {
    LcdLayout.classic: (
      result: rows.first,
      divider: rows.divider,
      modes: Rect.fromLTWH(
        rows.second.left,
        rows.second.top,
        modeWidth,
        rows.second.height,
      ),
      // Center the lower reading on the same axis as the upper one.
      input: Rect.fromLTRB(
        rows.second.left + modeWidth + gutter,
        rows.second.top,
        rows.second.right - modeWidth - gutter,
        rows.second.bottom,
      ),
      arrangement: LcdAnnunciatorArrangement.column,
    ),
    LcdLayout.sideBySide: (
      modes: modeColumn,
      input: bodyColumns.first,
      divider: bodyColumns.divider,
      result: bodyColumns.second,
      arrangement: LcdAnnunciatorArrangement.column,
    ),
    LcdLayout.stacked: (
      modes: modeColumn,
      result: bodyRows.first,
      divider: bodyRows.divider,
      input: bodyRows.second,
      arrangement: LcdAnnunciatorArrangement.column,
    ),
    LcdLayout.annunciatorStrip: (
      modes: strip,
      input: stripColumns.first,
      divider: stripColumns.divider,
      result: stripColumns.second,
      arrangement: LcdAnnunciatorArrangement.strip,
    ),
    LcdLayout.resultPriority: (
      input: Rect.fromLTRB(
        left.left,
        left.top,
        left.right,
        cluster.top - gutter,
      ),
      modes: cluster,
      divider: priorityColumns.divider,
      result: priorityColumns.second,
      arrangement: LcdAnnunciatorArrangement.cluster,
    ),
  };
}

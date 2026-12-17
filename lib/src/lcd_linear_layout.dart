import 'package:flutter/widgets.dart';

import 'lcd_theme.dart';

/// A fixed or proportional field, or a separator, in an LCD row or column.
///
/// Extents and padding are expressed in the surrounding canvas reference
/// units. A proportional field shares the space remaining after fixed
/// fields, gaps and separators have been allocated.
@immutable
class LcdTrack {
  /// A field with a positive relative share of the remaining space.
  const LcdTrack.flex({
    required Widget this.child,
    this.weight = 1,
    this.padding = EdgeInsets.zero,
  }) : assert(weight > 0),
       extent = null,
       color = null;

  /// A field with a fixed extent along its parent's main axis.
  const LcdTrack.fixed({
    required Widget this.child,
    required double extent,
    this.padding = EdgeInsets.zero,
  }) : assert(extent > 0),
       extent = extent,
       weight = 0,
       color = null;

  /// A rule between two fields, with clearance supplied by the parent.
  const LcdTrack.divider({this.color})
    : child = null,
      extent = null,
      weight = 0,
      padding = EdgeInsets.zero;

  /// Content of this field, or null for a divider.
  final Widget? child;

  /// Fixed main-axis extent, or null if proportional or a divider.
  final double? extent;

  /// Relative share of remaining space for a proportional field.
  final int weight;

  /// Optional additional inset, independent of shared inter-field gaps.
  final EdgeInsets padding;

  /// Divider ink override, otherwise the theme's inactive color.
  final Color? color;

  /// Whether this track is a divider rather than a content field.
  bool get isDivider => child == null;
}

/// A bounded linear LCD layout with parent-owned inter-field spacing.
///
/// Ordinary neighbors share one gap. A divider replaces that gap with
/// its thickness and clearance on both sides. Opposing fields never
/// contribute duplicate spacing unless explicit extra padding is supplied.
/// Like a Flutter Flex, the layout needs sufficient bounded space for its
/// fixed extents and gaps; the remaining extent is shared by flex tracks.
class LcdLinearLayout extends StatelessWidget {
  /// Creates a row or column with fixed and proportional tracks.
  const LcdLinearLayout({
    super.key,
    required this.axis,
    required this.tracks,
    this.gap = 24,
    this.dividerClearance = 24,
    this.dividerThickness = 1.4,
  }) : assert(gap >= 0),
       assert(dividerClearance >= 0),
       assert(dividerThickness > 0);

  /// Direction of the track sequence.
  final Axis axis;

  /// Content tracks and optional intervening dividers, in visual order.
  final List<LcdTrack> tracks;

  /// Shared space between ordinary neighboring content tracks.
  final double gap;

  /// Clearance on each side of a divider.
  final double dividerClearance;

  /// Main-axis thickness of each divider.
  final double dividerThickness;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    Widget fixed(double extent, [Widget? child]) => SizedBox(
      width: axis == Axis.horizontal ? extent : null,
      height: axis == Axis.vertical ? extent : null,
      child: child,
    );

    for (var i = 0; i < tracks.length; i++) {
      final track = tracks[i];
      if (track.isDivider) {
        assert(
          i > 0 &&
              i < tracks.length - 1 &&
              !tracks[i - 1].isDivider &&
              !tracks[i + 1].isDivider,
          'A divider must sit between two content tracks.',
        );
        children.addAll([
          fixed(dividerClearance),
          fixed(
            dividerThickness,
            ColoredBox(
              color: track.color ?? LcdTheme.of(context).inactiveColor,
            ),
          ),
          fixed(dividerClearance),
        ]);
      } else {
        if (i > 0 && !tracks[i - 1].isDivider) children.add(fixed(gap));
        final child = track.padding == EdgeInsets.zero
            ? track.child!
            : Padding(padding: track.padding, child: track.child);
        final extent = track.extent;
        children.add(
          extent == null
              ? Expanded(flex: track.weight, child: child)
              : fixed(extent, child),
        );
      }
    }

    return Flex(
      direction: axis,
      textDirection: TextDirection.ltr,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// Horizontal variant of [LcdLinearLayout].
class LcdRow extends LcdLinearLayout {
  /// Creates a left-to-right sequence of LCD tracks.
  const LcdRow({
    super.key,
    required super.tracks,
    super.gap,
    super.dividerClearance,
    super.dividerThickness,
  }) : super(axis: Axis.horizontal);
}

/// Vertical variant of [LcdLinearLayout].
class LcdColumn extends LcdLinearLayout {
  /// Creates a top-to-bottom sequence of LCD tracks.
  const LcdColumn({
    super.key,
    required super.tracks,
    super.gap,
    super.dividerClearance,
    super.dividerThickness,
  }) : super(axis: Axis.vertical);
}

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_optical_raster.dart';
import 'lcd_theme.dart';

/// Uniformly scales an application-defined display in reference coordinates.
///
/// Use [LcdSlot] and [LcdDivider] to position fields, or ordinary Flutter
/// stack children. The reference size must be finite and strictly positive.
/// The same scale applies to content, optical effects and touch coordinates.
class LcdCanvas extends StatelessWidget {
  /// Creates a reference-coordinate canvas with an optional optical surface.
  const LcdCanvas({
    super.key,
    required this.referenceSize,
    required this.children,
    this.showSurface = true,
  });

  /// Unscaled width and height in application-selected reference units.
  final Size referenceSize;

  /// Stack children in paint order, normally [LcdSlot]s and [LcdDivider]s.
  final List<Widget> children;

  /// Whether to paint the themed substrate and foreground.
  final bool showSurface;

  @override
  Widget build(BuildContext context) {
    assert(referenceSize.isFinite && !referenceSize.isEmpty);
    final parentScale = OpticalRasterScale.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Match FittedBox's contain layout, including tight, loose and
        // unbounded constraints. Preserve the reference geometry even when
        // the actual raster is much smaller (e.g. a phone in portrait).
        final size = constraints.constrainSizeAndAttemptToPreserveAspectRatio(
          referenceSize,
        );
        final scale = math.min(
          size.width / referenceSize.width,
          size.height / referenceSize.height,
        );
        final content = SizedBox.fromSize(
          size: referenceSize,
          child: Stack(children: children),
        );
        return FittedBox(
          fit: BoxFit.contain,
          child: OpticalRasterScale(
            scale: parentScale * scale,
            child: showSurface ? LcdSurface(child: content) : content,
          ),
        );
      },
    );
  }
}

/// Positions any widget in an LCD canvas using a reference-coordinate rect.
///
/// Place directly in [LcdCanvas.children] or a Flutter [Stack].
class LcdSlot extends StatelessWidget {
  /// Creates a bounded, positioned display field.
  const LcdSlot({
    super.key,
    required this.rect,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  /// Bounds in reference units, before uniform scale.
  final Rect rect;

  /// Arbitrary content for this field.
  final Widget child;

  /// Additional inset within the rectangle, in reference units.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Positioned.fromRect(
    rect: rect,
    child: padding == EdgeInsets.zero
        ? child
        : Padding(padding: padding, child: child),
  );
}

/// A horizontal or vertical LCD separator in reference coordinates.
class LcdDivider extends StatelessWidget {
  /// Creates a separator painted using inactive ink unless overridden.
  const LcdDivider({super.key, required this.rect, this.color});

  /// Bounds of the separator; its narrower dimension is its thickness.
  final Rect rect;

  /// Optional override of the inherited inactive ink color.
  final Color? color;

  @override
  Widget build(BuildContext context) => LcdSlot(
    rect: rect,
    child: ColoredBox(color: color ?? LcdTheme.of(context).inactiveColor),
  );
}

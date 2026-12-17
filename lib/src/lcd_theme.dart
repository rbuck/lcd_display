import 'package:flutter/widgets.dart';

import 'lcd_diagnostics.dart';
import 'lcd_font.dart';
import 'lcd_material.dart';
import 'lcd_optical_raster.dart';
import 'lcd_palette.dart';

/// Optical appearance independent of the font and readout layout.
@immutable
class LcdThemeData {
  /// Creates the optical theme and default font for an LCD.
  const LcdThemeData({
    this.font = LcdFonts.flash,
    this.activeColor = LcdPalette.activeInk,
    this.inactiveColor = LcdPalette.inactiveInk,
    this.ghostColor = LcdPalette.transparent,
    this.surface = const BoxDecoration(
      gradient: RadialGradient(
        radius: .85,
        colors: [LcdPalette.substrateLight, LcdPalette.substrateDark],
      ),
      borderRadius: BorderRadius.all(Radius.circular(10)),
      border: Border.fromBorderSide(BorderSide(color: LcdPalette.border)),
    ),
    this.foreground,
    this.diagnostics,
    this.labelStyle = _defaultLabelStyle,
    this.annunciatorStyle = _defaultAnnunciatorStyle,
    this.annunciatorHighlightTextColor = LcdPalette.substrateLight,
  });

  /// Creates a theme from a material, using cached optics by default.
  ///
  /// Set [cacheOptics] to false while interactively tuning a material.
  /// The original constructor remains available for arbitrary decorations.
  /// Font, segment colors and label styles are independent of the material.
  LcdThemeData.material({
    required LcdMaterial material,
    bool cacheOptics = true,
    this.font = LcdFonts.flash,
    this.activeColor = LcdPalette.activeInk,
    this.inactiveColor = LcdPalette.inactiveInk,
    this.ghostColor = LcdPalette.transparent,
    this.diagnostics,
    this.labelStyle = _defaultLabelStyle,
    this.annunciatorStyle = _defaultAnnunciatorStyle,
    Color? annunciatorHighlightTextColor,
  }) : annunciatorHighlightTextColor =
           annunciatorHighlightTextColor ?? material.lightColor,
       surface = cacheOptics ? material.cachedSubstrate : material.substrate,
       foreground = cacheOptics
           ? material.cachedForeground
           : material.foreground;

  static const _defaultLabelStyle = TextStyle(
    fontSize: 20,
    letterSpacing: 2,
    fontWeight: FontWeight.w500,
  );
  static const _defaultAnnunciatorStyle = TextStyle(
    fontSize: 21,
    fontFamily: 'monospace',
  );

  /// Default segmented font for descendant readouts.
  final LcdFont font;

  /// Ink color of energized segments and selected labels.
  final Color activeColor;

  /// Ink color of unselected labels and separators.
  final Color inactiveColor;

  /// Ink color of unenergized segments; transparent hides them.
  final Color ghostColor;

  /// Replace with an image, shader-backed decoration or any Flutter decoration.
  final Decoration surface;

  /// Optional glass or optical decoration above the display content.
  ///
  /// Use translucent decoration for reflections; it never intercepts touches.
  /// A null value allocates no foreground layer.
  final Decoration? foreground;

  /// Optional Dart-side performance counters, disabled by default.
  final LcdDiagnostics? diagnostics;

  /// Typography for field units and other labels.
  final TextStyle labelStyle;

  /// Typography for mode annunciators.
  final TextStyle annunciatorStyle;

  /// Text color on a highlighted annunciator's [activeColor] background.
  ///
  /// Material themes default to the material's light substrate color.
  /// Override for custom decorations or negative-display palettes.
  final Color annunciatorHighlightTextColor;
}

/// Supplies font and optics to descendant LCD widgets.
class LcdTheme extends InheritedWidget {
  /// Provides optical theme data to descendant widgets.
  const LcdTheme({super.key, required this.data, required super.child});

  /// Theme inherited by descendants.
  final LcdThemeData data;

  /// Returns the nearest LCD theme, or the default theme.
  static LcdThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LcdTheme>()?.data ??
      const LcdThemeData();

  /// Notifies descendants when the optical theme changes.
  @override
  bool updateShouldNotify(LcdTheme oldWidget) => data != oldWidget.data;
}

/// LCD substrate and optional foreground, independently of the screen layout.
class LcdSurface extends StatelessWidget {
  /// Creates a substrate behind arbitrary LCD content.
  const LcdSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  /// Readout content placed above the substrate.
  final Widget child;

  /// Insets between the substrate and its content.
  final EdgeInsetsGeometry padding;

  /// Builds one static decoration in an independent repaint boundary.
  Widget _layer(
    Decoration decoration,
    LcdDiagnostics? diagnostics, {
    required bool foreground,
  }) {
    final box = DecoratedBox(decoration: decoration);
    return RepaintBoundary(
      child: diagnostics == null
          ? box
          : CustomPaint(
              painter: _LayerPaintProbe(diagnostics, foreground),
              child: box,
            ),
    );
  }

  /// Positions the optical layers without constraining the content layout.
  @override
  Widget build(BuildContext context) {
    final theme = LcdTheme.of(context);
    final foreground = theme.foreground;
    final scale = OpticalRasterScale.of(context);
    // Keep all logical geometry and custom decorations intact. Only the
    // package's opt-in bitmap wrapper needs the final display scale.
    Decoration optical(Decoration decoration) =>
        decoration is OpticalRasterDecoration
        ? decoration.atScale(scale)
        : decoration;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: _layer(
            optical(theme.surface),
            theme.diagnostics,
            foreground: false,
          ),
        ),
        Padding(padding: padding, child: child),
        if (foreground != null)
          Positioned.fill(
            child: IgnorePointer(
              child: _layer(
                optical(foreground),
                theme.diagnostics,
                foreground: true,
              ),
            ),
          ),
      ],
    );
  }
}

/// Counts actual paint calls inside a static repaint boundary.
class _LayerPaintProbe extends CustomPainter {
  /// Creates a probe that draws nothing and does not request repaints.
  const _LayerPaintProbe(this.diagnostics, this.foreground);

  /// Counter target.
  final LcdDiagnostics diagnostics;

  /// Whether the recorded layer is the foreground.
  final bool foreground;

  /// Counts the display-list recording, not GPU rasterization.
  @override
  void paint(Canvas canvas, Size size) =>
      diagnostics.recordSurfacePaint(foreground: foreground);

  /// Repaints only when the target diagnostics or layer changes.
  @override
  bool shouldRepaint(_LayerPaintProbe oldDelegate) =>
      diagnostics != oldDelegate.diagnostics ||
      foreground != oldDelegate.foreground;
}

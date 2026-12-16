import 'package:flutter/widgets.dart';

import 'lcd_font.dart';

/// Optical appearance independent of the font and readout layout.
@immutable
class LcdThemeData {
  /// Creates the optical theme and default font for an LCD.
  const LcdThemeData({
    this.font = LcdFonts.flash,
    this.activeColor = const Color(0xff172016),
    this.inactiveColor = const Color(0xff69765c),
    this.ghostColor = const Color(0x00000000),
    this.surface = const BoxDecoration(
      gradient: RadialGradient(
        radius: .85,
        colors: [Color(0xffa6b08f), Color(0xff8f9b7e)],
      ),
      borderRadius: BorderRadius.all(Radius.circular(10)),
      border: Border.fromBorderSide(BorderSide(color: Color(0xff536047))),
    ),
    this.labelStyle = const TextStyle(
      fontSize: 20,
      letterSpacing: 2,
      fontWeight: FontWeight.w500,
    ),
    this.annunciatorStyle = const TextStyle(
      fontSize: 21,
      fontFamily: 'monospace',
    ),
  });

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

  /// Typography for field units and other labels.
  final TextStyle labelStyle;

  /// Typography for mode annunciators.
  final TextStyle annunciatorStyle;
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

/// Static glass substrate, kept separate from changing numerical content.
class LcdSurface extends StatelessWidget {
  /// Creates a static substrate behind LCD content.
  const LcdSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  /// Readout content placed above the substrate.
  final Widget child;

  /// Insets between the substrate and its content.
  final EdgeInsetsGeometry padding;

  /// Builds the static decoration in a separate repaint boundary.
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: DecoratedBox(decoration: LcdTheme.of(context).surface),
        ),
      ),
      Padding(padding: padding, child: child),
    ],
  );
}

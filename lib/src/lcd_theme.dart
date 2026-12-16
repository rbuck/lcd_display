import 'package:flutter/widgets.dart';

import 'lcd_font.dart';

/// Optical appearance independent of the font and readout layout.
@immutable
class LcdThemeData {
  const LcdThemeData({
    this.font = LcdFonts.instrument,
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

  final LcdFont font;
  final Color activeColor;
  final Color inactiveColor;
  final Color ghostColor;

  /// Replace with an image, shader-backed decoration or any Flutter decoration.
  final Decoration surface;
  final TextStyle labelStyle;
  final TextStyle annunciatorStyle;
}

/// Supplies font and optics to descendant LCD widgets.
class LcdTheme extends InheritedWidget {
  const LcdTheme({super.key, required this.data, required super.child});

  final LcdThemeData data;

  static LcdThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LcdTheme>()?.data ??
      const LcdThemeData();

  @override
  bool updateShouldNotify(LcdTheme oldWidget) => data != oldWidget.data;
}

/// Static glass substrate, kept separate from changing numerical content.
class LcdSurface extends StatelessWidget {
  const LcdSurface({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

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

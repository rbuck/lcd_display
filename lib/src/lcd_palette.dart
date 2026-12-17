import 'dart:ui';

/// Complete set of LCD appearance colors, independent of its optical material.
typedef LcdPaletteColors = ({
  Color substrateLight,
  Color substrateDark,
  Color activeInk,
  Color inactiveInk,
  Color border,
  Color perimeterLine,
  Color ghostSegment,
  Color subtleGhostSegment,
});

/// Shared LCD colors; internal to the package and its showcases.
///
/// Keep the existing theme and material constructors as the public
/// customization interface. These constants do not allocate a new theme.
abstract final class LcdPalette {
  /// The lighter end of the default substrate gradient.
  static const substrateLight = Color(0xffa6b08f);

  /// The darker end of the default substrate gradient.
  static const substrateDark = Color(0xff8f9b7e);

  /// Energized segments, selected labels and highlight backgrounds.
  static const activeInk = Color(0xff172016);

  /// Inactive labels and separators.
  static const inactiveInk = Color(0xff69765c);

  /// Outer substrate border.
  static const border = Color(0xff536047);

  /// Optional inset perimeter outline.
  static const perimeterLine = Color(0x66536047);

  /// Visible unenergized segments used in the performance showcase.
  static const ghostSegment = Color(0x30707a5d);

  /// Faint unenergized segments used in the font and readout showcases.
  static const subtleGhostSegment = Color(0x24707a5d);

  /// Original green palette, retaining all published default colors.
  static const LcdPaletteColors classicGreen = (
    substrateLight: substrateLight,
    substrateDark: substrateDark,
    activeInk: activeInk,
    inactiveInk: inactiveInk,
    border: border,
    perimeterLine: perimeterLine,
    ghostSegment: ghostSegment,
    subtleGhostSegment: subtleGhostSegment,
  );

  /// Neutral silver LCD with a restrained gray-green tint.
  static const LcdPaletteColors neutralSilver = (
    substrateLight: Color(0xffc8cdc8),
    substrateDark: Color(0xffb4bab4),
    activeInk: Color(0xff222822),
    inactiveInk: Color(0xff737b73),
    border: Color(0xff777e76),
    perimeterLine: Color(0x66777e76),
    ghostSegment: Color(0x30818982),
    subtleGhostSegment: Color(0x24818982),
  );

  /// Transparent ink, also the unlit endpoint of black shadow gradients.
  static const transparent = Color(0x00000000);

  /// Transparent white endpoint of cover-glass reflection gradients.
  static const transparentWhite = Color(0x00ffffff);
}

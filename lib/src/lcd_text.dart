import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_font.dart';
import 'lcd_theme.dart';

/// A measured glyph and its horizontal offset in a text run.
@immutable
class LcdPlacedGlyph {
  const LcdPlacedGlyph(this.glyph, this.x);
  final LcdGlyph glyph;
  final double x;
}

/// Immutable text measurement, independent of screen size.
///
/// Default clearance is one segment thickness, measured between complete
/// sheared glyph cells. Explicit spacing overrides are in font units.
@immutable
class LcdRun {
  factory LcdRun(String text, LcdFont font, {double? letterSpacing}) {
    assert(letterSpacing == null || letterSpacing >= 0);
    final gap = letterSpacing ?? font.segmentThickness;
    final placements = <LcdPlacedGlyph>[];
    var width = 0.0;
    String? previous;
    for (final rune in text.runes) {
      final character = String.fromCharCode(rune);
      final glyph = font.glyphFor(character);
      // Punctuation is deliberately compact; adjacent digits retain full gap.
      if (placements.isNotEmpty) {
        final punctuation =
            character == '.' ||
            character == ':' ||
            previous == '.' ||
            previous == ':';
        width += punctuation ? gap / 3 : gap;
      }
      placements.add(LcdPlacedGlyph(glyph, width));
      width += glyph.width;
      previous = character;
    }
    return LcdRun._(List.unmodifiable(placements), width, font.height);
  }

  const LcdRun._(this.glyphs, this.width, this.height);

  final List<LcdPlacedGlyph> glyphs;
  final double width;
  final double height;
}

/// Injectable segment renderer. Coordinates are normalized to the font run.
/// The widget performs fitting, alignment and clipping before calling it.
abstract class LcdRenderer {
  const LcdRenderer();

  void paint(Canvas canvas, LcdRun run, LcdThemeData theme);
}

/// Paints the default flat LCD optics with optional unenergized segments.
class SegmentLcdRenderer extends LcdRenderer {
  const SegmentLcdRenderer();

  static final _paths = Expando<Path>();

  @override
  void paint(Canvas canvas, LcdRun run, LcdThemeData theme) {
    final active = Paint()..color = theme.activeColor;
    final ghost = Paint()..color = theme.ghostColor;
    for (final placement in run.glyphs) {
      canvas.save();
      canvas.translate(placement.x, 0);
      for (final stroke in placement.glyph.strokes) {
        if (!stroke.active && theme.ghostColor.a == 0) continue;
        final path = _paths[stroke] ??= (Path()
          ..addPolygon(stroke.points, true));
        canvas.drawPath(path, stroke.active ? active : ghost);
      }
      canvas.restore();
    }
  }
}

/// Paints segmented text using a fixed cap height and optional reserved width.
/// A reference string (e.g. '888') prevents resizing across shorter readings.
class LcdText extends StatelessWidget {
  const LcdText(
    this.value, {
    super.key,
    this.font,
    this.renderer = const SegmentLcdRenderer(),
    this.height = 72,
    this.width,
    this.referenceText,
    this.letterSpacing,
    this.alignment = Alignment.center,
    this.semanticLabel,
    this.excludeSemantics = false,
  }) : assert(height >= 0),
       assert(width == null || width >= 0),
       assert(letterSpacing == null || letterSpacing >= 0);

  final String value;
  final LcdFont? font;
  final LcdRenderer renderer;
  final double height;
  final double? width;
  final String? referenceText;
  final double? letterSpacing;
  final Alignment alignment;
  final String? semanticLabel;
  final bool excludeSemantics;

  @override
  Widget build(BuildContext context) {
    final theme = LcdTheme.of(context);
    final effectiveFont = font ?? theme.font;
    final run = LcdRun(value, effectiveFont, letterSpacing: letterSpacing);
    final reserve = referenceText == null
        ? run.width
        : math.max(
            run.width,
            LcdRun(
              referenceText!,
              effectiveFont,
              letterSpacing: letterSpacing,
            ).width,
          );
    final paint = SizedBox(
      width: width ?? reserve / run.height * height,
      height: height,
      child: CustomPaint(
        painter: _LcdPainter(run, reserve, theme, renderer, alignment, height),
      ),
    );
    return excludeSemantics
        ? paint
        : Semantics(label: semanticLabel ?? value, child: paint);
  }
}

class _LcdPainter extends CustomPainter {
  const _LcdPainter(
    this.run,
    this.reserve,
    this.theme,
    this.renderer,
    this.alignment,
    this.height,
  );

  final LcdRun run;
  final double reserve;
  final LcdThemeData theme;
  final LcdRenderer renderer;
  final Alignment alignment;
  final double height;

  @override
  void paint(Canvas canvas, Size size) {
    if (run.width <= 0 || size.isEmpty || height <= 0) return;
    final scale = math.min(
      math.min(size.height, height) / run.height,
      size.width / reserve,
    );
    if (scale <= 0) return;
    final freeW = size.width - run.width * scale;
    final freeH = size.height - run.height * scale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(
      freeW * (alignment.x + 1) / 2,
      freeH * (alignment.y + 1) / 2,
    );
    canvas.scale(scale);
    renderer.paint(canvas, run, theme);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LcdPainter oldDelegate) =>
      run != oldDelegate.run ||
      reserve != oldDelegate.reserve ||
      theme != oldDelegate.theme ||
      renderer != oldDelegate.renderer ||
      alignment != oldDelegate.alignment ||
      height != oldDelegate.height;
}

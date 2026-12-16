import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_diagnostics.dart';
import 'lcd_font.dart';
import 'lcd_theme.dart';

/// A measured glyph and its horizontal offset in a text run.
@immutable
class LcdPlacedGlyph {
  /// Creates a positioned glyph in a measured run.
  const LcdPlacedGlyph(this.glyph, this.x);

  /// Immutable geometry for the placed glyph.
  final LcdGlyph glyph;

  /// Horizontal glyph origin in font units.
  final double x;
}

/// Immutable text measurement, independent of screen size.
///
/// Default clearance is one segment thickness, measured between complete
/// sheared glyph cells. Explicit spacing overrides are in font units.
@immutable
class LcdRun {
  /// Measures text using the selected font and intercharacter clearance.
  factory LcdRun(
    String text,
    LcdFont font, {
    double? letterSpacing,
    LcdDiagnostics? diagnostics,
  }) {
    diagnostics?.recordRunMeasurement();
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
    return LcdRun._(
      text,
      font,
      letterSpacing,
      List.unmodifiable(placements),
      width,
      font.height,
    );
  }

  /// Stores the measured run and immutable placements.
  const LcdRun._(
    this.text,
    this.font,
    this.letterSpacing,
    this.glyphs,
    this.width,
    this.height,
  );

  /// Original text from which these immutable placements were measured.
  final String text;

  /// Font used to measure this run.
  final LcdFont font;

  /// Explicit clearance override; null uses the font's default.
  final double? letterSpacing;

  /// Glyph placements in text order.
  final List<LcdPlacedGlyph> glyphs;

  /// Total run width in font units.
  final double width;

  /// Run cap height in font units.
  final double height;
}

/// Injectable segment renderer. Coordinates are normalized to the font run.
/// The widget performs fitting, alignment and clipping before calling it.
abstract class LcdRenderer {
  /// Creates a renderer for normalized LCD geometry.
  const LcdRenderer();

  /// Paints a measured run using the supplied optical theme.
  void paint(Canvas canvas, LcdRun run, LcdThemeData theme);
}

/// Paints the default flat LCD optics with optional unenergized segments.
class SegmentLcdRenderer extends LcdRenderer {
  /// Creates the default segment renderer.
  const SegmentLcdRenderer();

  /// Caches paths by immutable stroke identity for reuse across frames.
  static final _paths = Expando<Path>();

  /// Builds one nonzero-winding path, including connected contours and apertures.
  static Path _strokePath(LcdStroke stroke) {
    final path = Path()..addPolygon(stroke.points, true);
    for (final contour in stroke.additionalContours) {
      path.addPolygon(contour, true);
    }
    return path;
  }

  /// Paints active and visible inactive strokes using cached paths.
  @override
  void paint(Canvas canvas, LcdRun run, LcdThemeData theme) {
    final active = Paint()..color = theme.activeColor;
    final ghost = Paint()..color = theme.ghostColor;
    final diagnostics = theme.diagnostics;
    for (final placement in run.glyphs) {
      canvas.save();
      canvas.translate(placement.x, 0);
      for (final stroke in placement.glyph.strokes) {
        if (!stroke.active && theme.ghostColor.a == 0) continue;
        final cached = _paths[stroke];
        diagnostics?.recordPathLookup(hit: cached != null);
        final path = cached ?? (_paths[stroke] = _strokePath(stroke));
        canvas.drawPath(path, stroke.active ? active : ghost);
      }
      canvas.restore();
    }
  }
}

/// Paints segmented text using a fixed cap height and optional reserved width.
/// A reference string (e.g. '888') prevents resizing across shorter readings.
class LcdText extends StatelessWidget {
  /// Creates segmented text with optional width reservation and customization.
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
       assert(letterSpacing == null || letterSpacing >= 0),
       _measuredRun = null,
       _measuredReference = null;

  /// Paints already measured geometry without measuring it again.
  ///
  /// Both runs must use the same font and letter spacing. Font geometry is
  /// taken from the runs; the inherited theme still controls optical colors.
  LcdText.measured(
    LcdRun run, {
    super.key,
    LcdRun? referenceRun,
    this.renderer = const SegmentLcdRenderer(),
    this.height = 72,
    this.width,
    this.alignment = Alignment.center,
    this.semanticLabel,
    this.excludeSemantics = false,
  }) : value = run.text,
       referenceText = referenceRun?.text,
       font = run.font,
       letterSpacing = run.letterSpacing,
       _measuredRun = run,
       _measuredReference = referenceRun,
       assert(height >= 0),
       assert(width == null || width >= 0),
       assert(
         referenceRun == null ||
             (referenceRun.font == run.font &&
                 (referenceRun.letterSpacing ?? run.font.segmentThickness) ==
                     (run.letterSpacing ?? run.font.segmentThickness)),
       );

  final LcdRun? _measuredRun;
  final LcdRun? _measuredReference;

  /// Text to render as LCD glyphs.
  final String value;

  /// Optional font override; otherwise uses the inherited theme.
  final LcdFont? font;

  /// Renderer used to paint the measured run.
  final LcdRenderer renderer;

  /// Requested cap height in logical pixels.
  final double height;

  /// Optional logical-pixel width constraint.
  final double? width;

  /// Reference string used to reserve width and stabilize scaling.
  final String? referenceText;

  /// Optional intercharacter clearance in font units.
  final double? letterSpacing;

  /// Alignment of the painted run within its available space.
  final Alignment alignment;

  /// Optional accessible description replacing the raw value.
  final String? semanticLabel;

  /// Whether a parent supplies the accessible reading instead.
  final bool excludeSemantics;

  /// Measures text and builds its fitted custom painter.
  @override
  Widget build(BuildContext context) {
    final theme = LcdTheme.of(context);
    final effectiveFont = font ?? theme.font;
    final run =
        _measuredRun ??
        LcdRun(
          value,
          effectiveFont,
          letterSpacing: letterSpacing,
          diagnostics: theme.diagnostics,
        );
    final reference =
        _measuredReference ??
        (referenceText == null || referenceText == value
            ? run
            : LcdRun(
                referenceText!,
                effectiveFont,
                letterSpacing: letterSpacing,
                diagnostics: theme.diagnostics,
              ));
    final reserve = math.max(run.width, reference.width);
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

/// Fits and aligns a measured run before delegating rendering.
class _LcdPainter extends CustomPainter {
  /// Creates a painter for a measured run and its reserved dimensions.
  const _LcdPainter(
    this.run,
    this.reserve,
    this.theme,
    this.renderer,
    this.alignment,
    this.height,
  );

  /// Measured glyph run to render.
  final LcdRun run;

  /// Reserved run width in font units.
  final double reserve;

  /// Optical theme used by the renderer.
  final LcdThemeData theme;

  /// Renderer used to paint the measured run.
  final LcdRenderer renderer;

  /// Alignment of the painted run within its available space.
  final Alignment alignment;

  /// Requested cap height in logical pixels.
  final double height;

  /// Clips, scales and aligns the run before rendering it.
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
    theme.diagnostics?.recordTextPaint();
    renderer.paint(canvas, run, theme);
    canvas.restore();
  }

  /// Reports whether the geometry, appearance or placement has changed.
  @override
  bool shouldRepaint(_LcdPainter oldDelegate) =>
      run != oldDelegate.run ||
      reserve != oldDelegate.reserve ||
      theme != oldDelegate.theme ||
      renderer != oldDelegate.renderer ||
      alignment != oldDelegate.alignment ||
      height != oldDelegate.height;
}

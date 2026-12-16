import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// One independently energizable part of a glyph, in font coordinates.
@immutable
class LcdStroke {
  LcdStroke({required Iterable<Offset> points, required this.active})
    : points = List.unmodifiable(points);

  final List<Offset> points;
  final bool active;
}

/// A glyph's complete cell width (including shear), and segment geometry.
@immutable
class LcdGlyph {
  LcdGlyph({required this.width, required Iterable<LcdStroke> strokes})
    : strokes = List.unmodifiable(strokes);

  final double width;
  final List<LcdStroke> strokes;
}

/// A font supplies geometry independently of its renderer and colors.
///
/// Every stroke must fit inside [LcdGlyph.width] by [height]. Widths include
/// slant overhang, so a separate letter spacing can guarantee ink clearance.
abstract class LcdFont {
  const LcdFont();

  String get name;
  double get height;
  double get segmentThickness;

  /// Returns a glyph, or the font's replacement glyph for unknown characters.
  LcdGlyph glyphFor(String character);

  /// True when [character] has an expressly defined glyph.
  bool supports(String character);
}

/// Geometry used for the seven primary segments.
enum LcdSegmentShape { mitered, beveled, squared, legacy }

/// Configurable seven-segment font. All dimensions use a 72-unit cap height.
///
/// [gap] separates adjoining segments; intercharacter clearance is independent.
/// [slant] is the horizontal displacement per vertical unit.
@immutable
class SevenSegmentFont extends LcdFont {
  const SevenSegmentFont({
    required this.name,
    this.digitWidth = 42,
    this.segmentThickness = 8,
    this.gap = 1.2,
    this.slant = 0.14,
    this.cornerEase = 0.0,
    this.shape = LcdSegmentShape.mitered,
  }) : assert(digitWidth >= 28),
       assert(segmentThickness > 0 && segmentThickness < digitWidth / 3),
       assert(segmentThickness < 18),
       assert(gap >= 0 && gap < segmentThickness / 2),
       assert(cornerEase >= 0 && cornerEase <= segmentThickness / 2),
       assert(slant >= -0.3 && slant <= 0.3);

  @override
  final String name;
  final double digitWidth;
  @override
  final double segmentThickness;
  final double gap;
  final double slant;
  final LcdSegmentShape shape;

  /// Distance along adjoining segment edges used to ease each vertex,
  /// expressed in font coordinate units. Zero preserves sharp corners.
  final double cornerEase;

  @override
  double get height => 72;

  // Masks: top, upper right, lower right, bottom, lower left, upper left,
  // middle. Letters are approximations inherent to seven-segment displays.
  static const _masks = <String, int>{
    '0': 63,
    '1': 6,
    '2': 91,
    '3': 79,
    '4': 102,
    '5': 109,
    '6': 125,
    '7': 7,
    '8': 127,
    '9': 111,
    'A': 119,
    'B': 124,
    'b': 124,
    'C': 57,
    'c': 88,
    'D': 94,
    'd': 94,
    'E': 121,
    'F': 113,
    'G': 61,
    'H': 118,
    'h': 116,
    'I': 6,
    'J': 30,
    'L': 56,
    'N': 84,
    'n': 84,
    'O': 63,
    'o': 92,
    'P': 115,
    'Q': 103,
    'q': 103,
    'R': 80,
    'r': 80,
    'S': 109,
    'T': 120,
    't': 120,
    'U': 62,
    'u': 28,
    'Y': 110,
    '-': 64,
    '−': 64,
    '_': 8,
    '?': 83,
  };
  static const _symbols = {' ', '+', '/', '.', ':', '½', '⅓', '⅔'};

  @override
  bool supports(String character) =>
      _masks.containsKey(character) || _symbols.contains(character);

  // Reuse immutable glyphs for repeated values (including digits during a drag).
  static final _cache = Expando<Map<String, LcdGlyph>>();

  @override
  LcdGlyph glyphFor(String character) {
    final cache = _cache[this] ??= <String, LcdGlyph>{};
    final key = supports(character) ? character : '?';
    return cache.putIfAbsent(key, () => _buildGlyph(key));
  }

  LcdGlyph _buildGlyph(String character) {
    final w = digitWidth;
    final h = height;
    final t = segmentThickness;
    final m = h / 2;
    if (character == ' ') return LcdGlyph(width: w / 2, strokes: []);
    if (character == '.') {
      return _symbol(t, [_rect(0, h - t, t, h)], compact: true);
    }
    if (character == ':') {
      return _symbol(t, [
        _rect(0, h * .28, t, h * .28 + t),
        _rect(0, h * .62, t, h * .62 + t),
      ], compact: true);
    }
    if (character == '+') {
      final s = w * .6;
      return _symbol(s, [
        _rect(0, m - t / 2, s, m + t / 2),
        _rect((s - t) / 2, m - s / 2, (s + t) / 2, m + s / 2),
      ], compact: true);
    }
    if (character == '/') {
      return _symbol(w * .55, [
        [
          Offset(0, h),
          Offset(t, h),
          Offset(w * .55, 0),
          Offset(w * .55 - t, 0),
        ],
      ], compact: true);
    }
    if (character == '½' || character == '⅓' || character == '⅔') {
      return _fraction(character);
    }
    final mask = _masks[character]!;
    final polygons = shape == LcdSegmentShape.mitered
        ? _mitered(w, h, t)
        : _separate(w, h, t);
    return _symbol(w, polygons, mask: mask);
  }

  /// Shared diagonal boundaries give the manufactured, closely fitted look.
  List<List<Offset>> _mitered(double w, double h, double t) {
    final m = h / 2;
    final polygons = <List<Offset>>[
      [Offset.zero, Offset(w, 0), Offset(w - t, t), Offset(t, t)],
      [Offset(w, 0), Offset(w, m), Offset(w - t, m - t / 2), Offset(w - t, t)],
      [
        Offset(w, m),
        Offset(w, h),
        Offset(w - t, h - t),
        Offset(w - t, m + t / 2),
      ],
      [Offset(0, h), Offset(t, h - t), Offset(w - t, h - t), Offset(w, h)],
      [Offset(0, m), Offset(t, m + t / 2), Offset(t, h - t), Offset(0, h)],
      [Offset.zero, Offset(t, t), Offset(t, m - t / 2), Offset(0, m)],
      [
        Offset(0, m),
        Offset(t, m - t / 2),
        Offset(w - t, m - t / 2),
        Offset(w, m),
        Offset(w - t, m + t / 2),
        Offset(t, m + t / 2),
      ],
    ];
    return polygons.map((p) => _inset(p, gap / 2)).toList();
  }

  /// Independent beveled bars for classic, contemporary and legacy styles.
  List<List<Offset>> _separate(double w, double h, double t) {
    final m = h / 2;
    final clearance = gap + t * (shape == LcdSegmentShape.legacy ? .30 : .15);
    final tip = switch (shape) {
      LcdSegmentShape.squared => t * .12,
      LcdSegmentShape.legacy => t * .50,
      _ => t * .38,
    };
    List<Offset> horizontal(double y) {
      final l = t / 2;
      final r = w - l;
      return [
        Offset(l, y + t / 2),
        Offset(l + tip, y),
        Offset(r - tip, y),
        Offset(r, y + t / 2),
        Offset(r - tip, y + t),
        Offset(l + tip, y + t),
      ];
    }

    List<Offset> vertical(double x, double top, double bottom) => [
      Offset(x + t / 2, top),
      Offset(x + t, top + tip),
      Offset(x + t, bottom - tip),
      Offset(x + t / 2, bottom),
      Offset(x, bottom - tip),
      Offset(x, top + tip),
    ];
    return [
      horizontal(0),
      vertical(w - t, t / 2 + clearance, m - t / 2 - clearance),
      vertical(w - t, m + t / 2 + clearance, h - t / 2 - clearance),
      horizontal(h - t),
      vertical(0, m + t / 2 + clearance, h - t / 2 - clearance),
      vertical(0, t / 2 + clearance, m - t / 2 - clearance),
      horizontal(m - t / 2),
    ];
  }

  /// Offsets each clockwise polygon edge inwards by [amount].
  static List<Offset> _inset(List<Offset> points, double amount) {
    if (amount == 0) return points;
    final out = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final a = p - points[(i + points.length - 1) % points.length];
      final b = points[(i + 1) % points.length] - p;
      final na = Offset(-a.dy, a.dx) / a.distance;
      final nb = Offset(-b.dy, b.dx) / b.distance;
      final sum = na + nb;
      final denominator = 1 + na.dx * nb.dx + na.dy * nb.dy;
      out.add(p + sum * (amount / denominator));
    }
    return out;
  }

  List<Offset> _rect(double l, double t, double r, double b) => [
    Offset(l, t),
    Offset(r, t),
    Offset(r, b),
    Offset(l, b),
  ];

  // Shear keeps the whole cell in positive coordinates, including overhang.
  LcdGlyph _symbol(
    double width,
    List<List<Offset>> polygons, {
    int? mask,
    bool compact = false,
  }) {
    final overhang = slant.abs() * height;
    final offset = math.max(0.0, slant * height);
    final transformed = [
      for (final polygon in polygons)
        [for (final p in polygon) Offset(p.dx - slant * p.dy + offset, p.dy)],
    ];
    final xs = transformed.expand((p) => p).map((p) => p.dx);
    final left = compact ? xs.reduce((a, b) => math.min(a, b)) : 0.0;
    final right = compact
        ? xs.reduce((a, b) => math.max(a, b))
        : width + overhang;
    return LcdGlyph(
      width: right - left,
      strokes: [
        for (var i = 0; i < polygons.length; i++)
          LcdStroke(
            active: mask == null || (mask & (1 << i)) != 0,
            points: _easeCorners(
              transformed[i].map((p) => p - Offset(left, 0)).toList(),
            ),
          ),
      ],
    );
  }

  // Composition remains in the same font; fractions are not separate fonts.
  LcdGlyph _fraction(String character) {
    final numerator = glyphFor(character == '⅔' ? '2' : '1');
    final denominator = glyphFor(character == '½' ? '2' : '3');
    final slash = glyphFor('/');
    const scale = .46;
    final w = numerator.width * scale;
    final width = w * 2 + segmentThickness * .7;
    return LcdGlyph(
      width: width,
      strokes: [
        for (final s in numerator.strokes)
          LcdStroke(active: s.active, points: s.points.map((p) => p * scale)),
        for (final s in denominator.strokes)
          LcdStroke(
            active: s.active,
            points: s.points.map(
              (p) => p * scale + Offset(width - w, height * (1 - scale)),
            ),
          ),
        for (final s in slash.strokes)
          LcdStroke(
            active: s.active,
            points: s.points.map(
              (p) =>
                  Offset(width * .18 + p.dx / slash.width * width * .58, p.dy),
            ),
          ),
      ],
    );
  }

  /// Eases polygon vertices using sampled quadratic Bézier curves.
  ///
  /// The easing distance is constrained by adjacent edge lengths,
  /// preventing overlaps or distortion of short segment edges.
  List<Offset> _easeCorners(List<Offset> points) {
    if (cornerEase == 0) return points;

    final result = <Offset>[];

    for (var i = 0; i < points.length; i++) {
      final previous = points[(i + points.length - 1) % points.length];
      final current = points[i];
      final next = points[(i + 1) % points.length];

      final incoming = previous - current;
      final outgoing = next - current;

      if (incoming.distance == 0 || outgoing.distance == 0) {
        result.add(current);
        continue;
      }

      final distance = math.min(
        cornerEase,
        math.min(incoming.distance, outgoing.distance) / 2,
      );

      final entry = current + incoming / incoming.distance * distance;
      final exit = current + outgoing / outgoing.distance * distance;

      const subdivisions = 4;

      for (var step = 0; step <= subdivisions; step++) {
        final t = step / subdivisions;
        final u = 1.0 - t;

        result.add(entry * (u * u) + current * (2.0 * u * t) + exit * (t * t));
      }
    }

    return result;
  }
}

/// Original reusable font geometries; no external font asset is required.
abstract final class LcdFonts {
  static const classic = SevenSegmentFont(
    name: 'Classic',
    digitWidth: 42,
    segmentThickness: 7.5,
    gap: 1.3,
    slant: .09,
    shape: LcdSegmentShape.beveled,
  );
  static const voyager = SevenSegmentFont(
    name: 'Voyager-inspired',
    digitWidth: 44,
    segmentThickness: 9,
    gap: 1.25,
    slant: 0.13,
    cornerEase: 0.45,
  );

  static const instrument = SevenSegmentFont(
    name: 'Photographic instrument',
    digitWidth: 44,
    segmentThickness: 9,
    gap: 1.25,
    slant: 0.13,
    cornerEase: 1.30,
  );
  static const contemporary = SevenSegmentFont(
    name: 'Contemporary',
    digitWidth: 43,
    segmentThickness: 8,
    gap: 1.5,
    slant: 0,
    shape: LcdSegmentShape.squared,
  );
  static const bellows = SevenSegmentFont(
    name: 'Bellows',
    digitWidth: 40,
    segmentThickness: 9.2,
    gap: 1.2,
    slant: .1584,
    shape: LcdSegmentShape.legacy,
  );

  static const all = <SevenSegmentFont>[
    classic,
    voyager,
    instrument,
    contemporary,
    bellows,
  ];
}

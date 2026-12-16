import 'dart:math' as math;

import 'package:flutter/widgets.dart';

part 'countdown_font.dart';

/// One independently energizable part of a glyph, in font coordinates.
@immutable
class LcdStroke {
  /// Creates an immutable segment polygon and its energization state.
  LcdStroke({
    required Iterable<Offset> points,
    required this.active,
    Iterable<Iterable<Offset>> additionalContours = const [],
  }) : points = List.unmodifiable(points),
       additionalContours = List<List<Offset>>.unmodifiable(
         additionalContours.map(
           (contour) => List<Offset>.unmodifiable(contour),
         ),
       );

  /// Ordered polygon vertices in font coordinates.
  final List<Offset> points;

  /// Additional closed contours painted with the primary polygon using
  /// nonzero winding. Same-winding overlaps form one continuous filled shape;
  /// opposite-winding contours can define apertures.
  final List<List<Offset>> additionalContours;

  /// Whether the segment is energized for this glyph.
  final bool active;
}

/// A glyph's complete cell width (including shear), and segment geometry.
@immutable
class LcdGlyph {
  /// Creates an immutable glyph from its cell width and strokes.
  LcdGlyph({required this.width, required Iterable<LcdStroke> strokes})
    : strokes = List.unmodifiable(strokes);

  /// Full horizontal cell extent, including slant overhang.
  final double width;

  /// All segment polygons, including inactive segments.
  final List<LcdStroke> strokes;
}

/// A font supplies geometry independently of its renderer and colors.
///
/// Every stroke must fit inside [LcdGlyph.width] by [height]. Widths include
/// slant overhang, so a separate letter spacing can guarantee ink clearance.
abstract class LcdFont {
  /// Creates a font geometry provider.
  const LcdFont();

  /// Human-readable font name.
  String get name;

  /// Nominal cap height in font units.
  double get height;

  /// Nominal segment thickness in font units.
  double get segmentThickness;

  /// Returns a glyph, or the font's replacement glyph for unknown characters.
  LcdGlyph glyphFor(String character);

  /// True when [character] has an expressly defined glyph.
  bool supports(String character);
}

/// Geometry used for the seven primary segments.
enum LcdSegmentShape {
  /// Closely fitted segments with shared diagonal junctions.
  mitered,

  /// Independent bars with beveled ends.
  beveled,

  /// Independent bars with nearly square ends.
  squared,

  /// Independent bars with pronounced pointed ends.
  legacy,

  /// Independent rounded bars with controlled junction clearance.
  capsule,
}

/// Configurable seven-segment font. All dimensions use a 72-unit cap height.
///
/// [gap] separates adjoining segments; intercharacter clearance is independent.
/// [slant] is the horizontal displacement per vertical unit.
@immutable
class SevenSegmentFont extends LcdFont {
  /// Creates a configurable font with geometry checked by assertions.
  ///
  /// The digit width is 28–120 units so the proportional plus sign remains
  /// within the 72-unit cap height. Independent bars must have enough
  /// vertical space for their clearance and both beveled tips.
  /// Assertions are development-time checks; validate untrusted input
  /// before constructing a font in release mode.
  const SevenSegmentFont({
    required this.name,
    this.digitWidth = 42,
    this.segmentThickness = 8,
    this.gap = 1.2,
    this.slant = 0.14,
    this.cornerEase = 0.0,
    double? middleJunctionInset,
    double? middleOuterNotch,
    this.shape = LcdSegmentShape.mitered,
    double? endRadius,
  }) : middleJunctionInset = middleJunctionInset ?? cornerEase,
       middleOuterNotch = middleOuterNotch ?? cornerEase,
       endRadius = endRadius ?? segmentThickness / 2,
       assert(digitWidth >= 28 && digitWidth <= 120),
       assert(segmentThickness > 0 && segmentThickness < digitWidth / 3),
       assert(segmentThickness < 18),
       assert(gap >= 0 && gap < segmentThickness / 2),
       assert(cornerEase >= 0 && cornerEase <= segmentThickness / 2),
       assert(
         (middleJunctionInset ?? cornerEase) >= 0 &&
             (middleJunctionInset ?? cornerEase) <= segmentThickness,
       ),
       assert(
         (middleOuterNotch ?? cornerEase) >= 0 &&
             (middleOuterNotch ?? cornerEase) <= segmentThickness,
       ),
       assert(slant >= -0.3 && slant <= 0.3),
       assert(
         endRadius == null ||
             (endRadius >= 0 && endRadius <= segmentThickness / 2),
       ),
       // A vertical independent bar has length 36 - t - 2 * clearance.
       // It must exceed two tip lengths to keep its side edges ordered.
       assert(
         shape != LcdSegmentShape.legacy ||
             36 > 2 * gap + 2.6 * segmentThickness,
         'Legacy bars require more vertical clearance.',
       ),
       assert(
         shape != LcdSegmentShape.beveled ||
             36 > 2 * gap + 2.06 * segmentThickness,
         'Beveled bars require more vertical clearance.',
       ),
       assert(
         shape != LcdSegmentShape.squared ||
             36 > 2 * gap + 1.54 * segmentThickness,
         'Squared bars require more vertical clearance.',
       ),
       assert(
         shape != LcdSegmentShape.capsule ||
             (digitWidth >
                     2 *
                             (segmentThickness -
                                 2 * (endRadius ?? segmentThickness / 2) +
                                 (2 * (endRadius ?? segmentThickness / 2) +
                                         gap) /
                                     math.sqrt2) +
                         segmentThickness &&
                 36 >
                     2 *
                             (segmentThickness -
                                 2 * (endRadius ?? segmentThickness / 2) +
                                 (2 * (endRadius ?? segmentThickness / 2) +
                                         gap) /
                                     math.sqrt2) +
                         segmentThickness / 2),
       );

  /// Human-readable name of this font.
  @override
  final String name;

  /// Unslanted digit cell width in font units.
  final double digitWidth;

  /// Nominal width of each primary segment in font units.
  @override
  final double segmentThickness;

  /// Clearance between neighboring segments in font units.
  final double gap;

  /// Horizontal shear per vertical font unit.
  final double slant;

  /// Geometry used to construct the primary segments.
  final LcdSegmentShape shape;

  /// Desired circular corner radius in font units, after shear.
  /// Short edges limit the effective radius. Zero preserves sharp corners.
  final double cornerEase;

  /// Middle segment tip inset from the outer staff edge, in font units,
  /// before clearance, shear and easing. Zero reaches the outer edge;
  /// half the segment thickness meets the staff centerline.
  ///
  /// Defaults to [cornerEase]. Mitered vertical segments share this junction.
  final double middleJunctionInset;

  /// Vertical setback of each outer staff edge from the middle baseline.
  ///
  /// Measured in font units before clearance and easing. With a positive
  /// [middleJunctionInset], the outer opening is twice this value.
  /// Defaults to [cornerEase] and applies only to mitered geometry.
  final double middleOuterNotch;

  /// Radius at the ends of capsule bars, before shear. Defaults to half
  /// the segment thickness for semicircular ends; ignored by other shapes.
  final double endRadius;

  /// Fixed cap height of 72 font units.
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
  // Symbols constructed separately from the seven primary segments.
  static const _symbols = {' ', '+', '/', '.', ':', '½', '⅓', '⅔'};

  /// Reports whether the character has a defined glyph.
  @override
  bool supports(String character) =>
      _masks.containsKey(character) || _symbols.contains(character);

  // Reuse immutable glyphs for repeated values (including digits during a drag).
  static final _cache = Expando<Map<String, LcdGlyph>>();

  /// Returns cached immutable geometry for a character or its replacement.
  @override
  LcdGlyph glyphFor(String character) {
    final cache = _cache[this] ??= <String, LcdGlyph>{};
    final key = supports(character) ? character : '?';
    return cache.putIfAbsent(key, () => _buildGlyph(key));
  }

  /// Constructs the segment or symbol geometry for a supported character.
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
    final polygons = switch (shape) {
      LcdSegmentShape.mitered => _mitered(w, h, t),
      LcdSegmentShape.capsule => _capsules(w, h, t),
      _ => _separate(w, h, t),
    };
    return _symbol(
      w,
      polygons,
      mask: mask,
      ease: shape != LcdSegmentShape.capsule,
    );
  }

  /// Shared diagonal boundaries give the manufactured, closely fitted look.
  List<List<Offset>> _mitered(double w, double h, double t) {
    final m = h / 2;
    final j = middleJunctionInset;
    // The outer staff tips recede to leave a V-shaped opening on each side.
    final n = middleOuterNotch;
    final polygons = <List<Offset>>[
      [Offset.zero, Offset(w, 0), Offset(w - t, t), Offset(t, t)],
      [
        Offset(w, 0),
        Offset(w, m - n),
        if (j > 0 || n > 0) Offset(w - j, m),
        Offset(w - t, m - t / 2),
        Offset(w - t, t),
      ],
      [
        Offset(w, m + n),
        Offset(w, h),
        Offset(w - t, h - t),
        Offset(w - t, m + t / 2),
        if (j > 0 || n > 0) Offset(w - j, m),
      ],
      [Offset(0, h), Offset(t, h - t), Offset(w - t, h - t), Offset(w, h)],
      [
        Offset(0, m + n),
        if (j > 0 || n > 0) Offset(j, m),
        Offset(t, m + t / 2),
        Offset(t, h - t),
        Offset(0, h),
      ],
      [
        Offset.zero,
        Offset(t, t),
        Offset(t, m - t / 2),
        if (j > 0 || n > 0) Offset(j, m),
        Offset(0, m - n),
      ],
      [
        Offset(j, m),
        Offset(t, m - t / 2),
        Offset(w - t, m - t / 2),
        Offset(w - j, m),
        Offset(w - t, m + t / 2),
        Offset(t, m + t / 2),
      ],
    ];
    return polygons.map((p) => _inset(p, gap / 2)).toList();
  }

  /// Constructs rounded bars whose facing corners are one gap apart.
  List<List<Offset>> _capsules(double w, double h, double t) {
    final m = h / 2;
    final r = endRadius;
    // Adjacent corner-circle centers lie on a 45-degree line. Retreat
    // each bar by the radius-adjusted distance for the requested gap.
    final d = t - 2 * r + (2 * r + gap) / math.sqrt2;
    final left = d;
    final right = w - d;
    // Builds a horizontal rounded bar.
    List<Offset> horizontal(double y) =>
        _roundedRectangle(left, y, right, y + t, r);
    // Builds a vertical rounded bar.
    List<Offset> vertical(double x, double top, double bottom) =>
        _roundedRectangle(x, top, x + t, bottom, r);
    // The middle junction is shifted by half a thickness so its
    // diagonal clearance matches the top and bottom corners.
    return [
      horizontal(0),
      vertical(w - t, d, m - d + t / 2),
      vertical(w - t, m + d - t / 2, h - d),
      horizontal(h - t),
      vertical(0, m + d - t / 2, h - d),
      vertical(0, d, m - d + t / 2),
      horizontal(m - t / 2),
    ];
  }

  /// Independent beveled bars for non-mitered styles.
  List<List<Offset>> _separate(double w, double h, double t) {
    final m = h / 2;
    final clearance = gap + t * (shape == LcdSegmentShape.legacy ? .30 : .15);
    final tip = switch (shape) {
      LcdSegmentShape.squared => t * .12,
      LcdSegmentShape.legacy => t * .50,
      _ => t * .38,
    };
    // Builds a horizontal independent bar at the requested height.
    List<Offset> horizontal(double y, {bool middle = false}) {
      final l = middle ? middleJunctionInset : t / 2;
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

    // Builds a vertical independent bar within the supplied bounds.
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
      horizontal(m - t / 2, middle: true),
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

    // A short outer seam can disappear after clearance is applied (e.g.
    // Voyager's inset is smaller than the gap). Adjacent-line intersections
    // alone can then reverse an edge. Clip against all inset half-planes
    // instead of retaining an invalid vertex.
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final edge = points[(i + 1) % points.length] - p;
      final normal = Offset(-edge.dy, edge.dx) / edge.distance;
      for (final q in out) {
        final delta = q - p;
        if (delta.dx * normal.dx + delta.dy * normal.dy < amount - 1e-9) {
          return _clipInset(points, amount);
        }
      }
    }
    return out;
  }

  /// Clips a convex polygon against the inward offset of every original edge.
  static List<Offset> _clipInset(List<Offset> points, double amount) {
    var polygon = points;
    for (var i = 0; i < points.length; i++) {
      if (polygon.isEmpty) break;
      final origin = points[i];
      final edge = points[(i + 1) % points.length] - origin;
      final normal = Offset(-edge.dy, edge.dx) / edge.distance;
      // Computes signed distance from the current inset clipping line.
      double distance(Offset p) {
        final delta = p - origin;
        return delta.dx * normal.dx + delta.dy * normal.dy - amount;
      }

      final clipped = <Offset>[];
      // Appends a vertex unless it duplicates the previous one.
      void append(Offset p) {
        if (clipped.isEmpty || (clipped.last - p).distance > 1e-9) {
          clipped.add(p);
        }
      }

      var previous = polygon.last;
      var previousDistance = distance(previous);
      for (final current in polygon) {
        final currentDistance = distance(current);
        if ((previousDistance >= 0) != (currentDistance >= 0)) {
          final fraction =
              previousDistance / (previousDistance - currentDistance);
          append(previous + (current - previous) * fraction);
        }
        if (currentDistance >= 0) append(current);
        previous = current;
        previousDistance = currentDistance;
      }
      if (clipped.length > 1 &&
          (clipped.first - clipped.last).distance <= 1e-9) {
        clipped.removeLast();
      }
      polygon = clipped;
    }
    return polygon;
  }

  /// Creates a clockwise rectangular polygon.
  List<Offset> _rect(double l, double t, double r, double b) => [
    Offset(l, t),
    Offset(r, t),
    Offset(r, b),
    Offset(l, b),
  ];

  /// Applies shear and easing while keeping glyph coordinates nonnegative.
  LcdGlyph _symbol(
    double width,
    List<List<Offset>> polygons, {
    int? mask,
    bool compact = false,
    bool ease = true,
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
            points: ease
                ? _easeCorners(
                    transformed[i].map((p) => p - Offset(left, 0)).toList(),
                  )
                : transformed[i].map((p) => p - Offset(left, 0)),
          ),
      ],
    );
  }

  /// Composes a fraction from scaled digits and a slash in this font.
  LcdGlyph _fraction(String character) {
    final numerator = glyphFor(character == '⅔' ? '2' : '1');
    final denominator = glyphFor(character == '½' ? '2' : '3');
    final slash = glyphFor('/');
    const scale = .46;
    final w = numerator.width * scale;
    final width = w * 2 + segmentThickness * .7;
    // Retain the original fractional slash centerline, including font
    // shear and its reserved width. Contract across that centerline so
    // perpendicular stroke weight matches the scaled digits, not the
    // full-size reciprocal slash.
    final slashScale = width * .58 / slash.width;
    final slope =
        (digitWidth * .55 - segmentThickness + slant * height) *
        slashScale /
        height;
    final center = width * (.18 + .58 / 2);
    final targetWidth = segmentThickness * scale * math.sqrt(1 + slope * slope);
    final weightScale = targetWidth / (segmentThickness * slashScale);
    Offset fractionSlash(Offset p) {
      final axis = center + (height / 2 - p.dy) * slope;
      final x = width * .18 + p.dx * slashScale;
      return Offset(axis + (x - axis) * weightScale, p.dy);
    }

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
          LcdStroke(active: s.active, points: s.points.map(fractionSlash)),
      ],
    );
  }

  /// Rounds convex polygon corners with tangent circular arcs.
  ///
  /// An acute corner requires a longer trim along its edges for the same
  /// optical radius. Limit the trim to half of each neighboring edge so
  /// consecutive fillets cannot overlap.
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

      final u = incoming / incoming.distance;
      final v = outgoing / outgoing.distance;
      final dot = (u.dx * v.dx + u.dy * v.dy).clamp(-1.0, 1.0);
      // Degenerate or straight vertices do not need a circular fillet.
      if (dot.abs() >= 1 - 1e-9) {
        result.add(current);
        continue;
      }

      final tanHalfAngle = math.sqrt((1 - dot) / (1 + dot));
      final distance = math.min(
        cornerEase / tanHalfAngle,
        math.min(incoming.distance, outgoing.distance) / 2,
      );
      final entry = current + u * distance;
      final exit = current + v * distance;
      final center = current + (u + v) * (distance / (1 + dot));
      final start = entry - center;
      final end = exit - center;
      final sweep = math.atan2(
        start.dx * end.dy - start.dy * end.dx,
        start.dx * end.dx + start.dy * end.dy,
      );

      // Sample in font coordinates once, when the glyph is cached. The exact
      // tangent endpoints avoid floating-point drift at shared edges.
      const subdivisions = 8;
      result.add(entry);
      for (var step = 1; step < subdivisions; step++) {
        final angle = sweep * step / subdivisions;
        final c = math.cos(angle);
        final s = math.sin(angle);
        result.add(
          center +
              Offset(start.dx * c - start.dy * s, start.dx * s + start.dy * c),
        );
      }
      result.add(exit);
    }

    return result;
  }
}

/// Samples a rounded rectangle clockwise in font coordinates.
List<Offset> _roundedRectangle(
  double left,
  double top,
  double right,
  double bottom,
  double radius,
) {
  final r = math.min(radius, math.min(right - left, bottom - top) / 2);
  if (r == 0) {
    return [
      Offset(left, top),
      Offset(right, top),
      Offset(right, bottom),
      Offset(left, bottom),
    ];
  }
  final centers = [
    Offset(right - r, top + r),
    Offset(right - r, bottom - r),
    Offset(left + r, bottom - r),
    Offset(left + r, top + r),
  ];
  return [
    for (var corner = 0; corner < 4; corner++)
      for (var step = 0; step <= 8; step++)
        centers[corner] +
            Offset.fromDirection(
              (corner - 1) * math.pi / 2 + step * math.pi / 16,
              r,
            ),
  ];
}

/// Original reusable font geometries; no external font asset is required.
abstract final class LcdFonts {
  /// Tall, narrow calculator-style digits with eased junctions.
  static const classic = SevenSegmentFont(
    name: 'Classic',
    digitWidth: 35,
    segmentThickness: 9,
    gap: 1.0,
    slant: .13,
    cornerEase: 1,
    middleJunctionInset: 4.5,
    middleOuterNotch: 4.5,
  );

  /// Closely fitted calculator digits inspired by Voyager-series displays,
  /// such as the HP-15C.
  static const voyager = SevenSegmentFont(
    name: 'Voyager',
    digitWidth: 44,
    segmentThickness: 11,
    gap: 1.25,
    slant: 0.13,
    cornerEase: 0.65,
    middleJunctionInset: 1.65,
    middleOuterNotch: 3.65,
  );

  /// Wide photographic instrument digits, as found on displays such as
  /// Godox flashes.
  static const flash = SevenSegmentFont(
    name: 'Flash',
    digitWidth: 44,
    segmentThickness: 10,
    gap: 1.25,
    slant: 0.13,
    cornerEase: 1.30,
    middleJunctionInset: 4.5,
    middleOuterNotch: 4.5,
  );

  /// Nearly upright, narrow calculator-style digits with eased junctions.
  static const upright = SevenSegmentFont(
    name: 'Upright',
    digitWidth: 35,
    segmentThickness: 9,
    gap: 1.0,
    slant: 0.0088,
    cornerEase: 1,
    middleJunctionInset: 4.5,
    middleOuterNotch: 4.5,
  );

  /// Rounded capsule segments inspired by 1960s Space Age instrumentation.
  static const retro = SevenSegmentFont(
    name: 'Retro',
    digitWidth: 45,
    segmentThickness: 8,
    gap: 3.0,
    slant: 0,
    cornerEase: 2,
    shape: LcdSegmentShape.capsule,
  );

  /// Original contrasting-weight display lettering inspired by Space Age
  /// typography such as Countdown, not a reproduction of that typeface.
  static const countdown = CountdownFont();

  /// All built-in font presets in showcase order.
  static const all = <LcdFont>[
    classic,
    voyager,
    flash,
    upright,
    retro,
    countdown,
  ];
}

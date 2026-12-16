import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

/// Registers the font geometry and text measurement tests.
void main() {
  test(
    'all six font presets provide every digit and common readout symbol',
    () {
      expect(LcdFonts.all.map((font) => font.name), [
        'Classic',
        'Voyager',
        'Flash',
        'Upright',
        'Retro',
        'Countdown',
      ]);
      for (final font in LcdFonts.all) {
        for (final character in '0123456789+-.−/: ½⅓⅔'.split('')) {
          expect(font.supports(character), isTrue, reason: font.name);
          final glyph = font.glyphFor(character);
          expect(glyph.width, greaterThan(0));
          for (final stroke in glyph.strokes) {
            for (final p in [
              ...stroke.points,
              ...stroke.additionalContours.expand((contour) => contour),
            ]) {
              expect(
                p.dx,
                inInclusiveRange(-1e-8, glyph.width + 1e-8),
                reason: '${font.name}: $character x',
              );
              expect(
                p.dy,
                inInclusiveRange(-1e-8, font.height + 1e-8),
                reason: '${font.name}: $character y',
              );
            }
          }
        }
        expect(font.supports('☃'), isFalse);
        expect(font.glyphFor('☃'), same(font.glyphFor('?')));
      }
    },
  );

  test('fraction slash matches scaled numeral stroke weight', () {
    for (final font in LcdFonts.all) {
      for (final character in ['½', '⅓', '⅔']) {
        final glyph = font.glyphFor(character);
        final slash = glyph.strokes.last.points;
        final scale = font is SevenSegmentFont ? .46 : .5;
        // Project all contour points onto the normal of the retained axis.
        final slope = font is SevenSegmentFont
            ? (font.digitWidth * .55 -
                      font.segmentThickness +
                      font.slant * font.height) *
                  glyph.width *
                  .58 /
                  font.glyphFor('/').width /
                  font.height
            : 20 * glyph.width / 48 / 68;
        final normal = Offset(1, slope) / math.sqrt(1 + slope * slope);
        final positions = slash.map((p) => p.dx * normal.dx + p.dy * normal.dy);
        final weight = positions.reduce(math.max) - positions.reduce(math.min);
        expect(
          weight,
          closeTo(font.segmentThickness * scale, 1e-7),
          reason: '${font.name}: $character',
        );
      }
    }
  });

  test('digit masks and cache are correct', () {
    const count = [6, 2, 5, 5, 4, 5, 6, 3, 7, 6];
    for (final font in LcdFonts.all.whereType<SevenSegmentFont>()) {
      for (var i = 0; i < count.length; i++) {
        final glyph = font.glyphFor('$i');
        expect(glyph.strokes.length, 7);
        expect(glyph.strokes.where((s) => s.active).length, count[i]);
        expect(font.glyphFor('$i'), same(glyph));
      }
    }
  });

  test(
    'every adjacent digit pair retains one full segment of cell clearance',
    () {
      for (final font in LcdFonts.all) {
        for (var first = 0; first < 10; first++) {
          for (var second = 0; second < 10; second++) {
            final run = LcdRun('$first$second', font);
            final a = run.glyphs.first;
            final b = run.glyphs.last;
            expect(
              b.x - a.x - a.glyph.width,
              closeTo(font.segmentThickness, 1e-9),
            );
          }
        }
        final run = LcdRun('40', font, letterSpacing: 15);
        expect(
          run.glyphs.last.x - run.glyphs.first.glyph.width,
          closeTo(15, 1e-9),
        );
        expect(LcdRun('', font).width, 0);
        expect(
          LcdRun('+0.3', font).width,
          lessThan(LcdRun('8888', font).width),
        );
      }
    },
  );

  test('mitered corner radius produces angle-aware fillets', () {
    for (final font in [
      LcdFonts.voyager,
      LcdFonts.flash,
      LcdFonts.classic,
      LcdFonts.upright,
    ]) {
      // Build the sharp reference from the actual preset, since its design
      // parameters may be adjusted independently of the other fonts.
      final raw = SevenSegmentFont(
        name: 'Sharp reference',
        digitWidth: font.digitWidth,
        segmentThickness: font.segmentThickness,
        gap: font.gap,
        slant: font.slant,
        middleJunctionInset: font.middleJunctionInset,
        middleOuterNotch: font.middleOuterNotch,
      ).glyphFor('8');
      final rounded = font.glyphFor('8');
      expect(rounded.width, raw.width);
      final trim =
          (rounded.strokes.first.points.first - raw.strokes.first.points.first)
              .distance;
      expect(trim, greaterThan(font.cornerEase), reason: font.name);
      expect(
        rounded.strokes.first.points.length,
        greaterThan(raw.strokes.first.points.length),
      );
    }
  });

  test('custom middle junctions default to corner easing', () {
    const custom = SevenSegmentFont(name: 'Custom', cornerEase: .8);
    expect(custom.middleJunctionInset, .8);
    expect(custom.middleOuterNotch, .8);
  });

  test('four approved preset geometry parameters are fixed', () {
    const presets = [
      (LcdFonts.classic, 35, 9, 1.0, .13, 1.0, 4.5, 4.5),
      (LcdFonts.voyager, 44, 11, 1.25, .13, .65, 1.65, 3.65),
      (LcdFonts.flash, 44, 10, 1.25, .13, 1.30, 4.5, 4.5),
      (LcdFonts.upright, 35, 9, 1.0, .0088, 1.0, 4.5, 4.5),
    ];
    for (final (font, width, thickness, gap, slant, ease, inset, notch)
        in presets) {
      expect(font.digitWidth, width);
      expect(font.segmentThickness, thickness);
      expect(font.gap, gap);
      expect(font.slant, slant);
      expect(font.cornerEase, ease);
      expect(font.middleJunctionInset, inset);
      expect(font.middleOuterNotch, notch);
      expect(font.shape, LcdSegmentShape.mitered);
    }
  });

  test('Retro capsules have separate convex segments and rounded ends', () {
    const font = LcdFonts.retro;
    expect(font.shape, LcdSegmentShape.capsule);
    expect(font.digitWidth, 45);
    expect(font.segmentThickness, 8);
    expect(font.gap, 3.0);
    expect(font.slant, 0);
    expect(font.cornerEase, 2);
    expect(font.endRadius, font.segmentThickness / 2);
    final glyph = font.glyphFor('8');
    expect(glyph.strokes.every((s) => s.points.length > 4), isTrue);
    _expectSeparatedConvexSegments(glyph, font.height);
    for (final radius in [0.0, 1.5, 3.5]) {
      final custom = SevenSegmentFont(
        name: 'Capsule reference',
        digitWidth: 45,
        segmentThickness: 7,
        gap: 2,
        slant: 0,
        shape: LcdSegmentShape.capsule,
        endRadius: radius,
      );
      _expectSeparatedConvexSegments(custom.glyphFor('8'), custom.height);
    }
  });

  test('outer notches open both middle junctions before easing', () {
    for (final notch in [0.0, .65, 2.0, 4.5]) {
      final font = SevenSegmentFont(
        name: 'Notch reference',
        digitWidth: 44,
        segmentThickness: 9,
        gap: 0,
        slant: 0,
        middleJunctionInset: 4.5,
        middleOuterNotch: notch,
      );
      final strokes = font.glyphFor('8').strokes;
      expect(strokes[5].points, contains(Offset(0, 36 - notch)));
      expect(strokes[4].points, contains(Offset(0, 36 + notch)));
      expect(strokes[1].points, contains(Offset(44, 36 - notch)));
      expect(strokes[2].points, contains(Offset(44, 36 + notch)));
      expect(strokes[5].points, contains(const Offset(4.5, 36)));
      expect(strokes[4].points, contains(const Offset(4.5, 36)));
      expect(
        strokes[6].points,
        containsAll([const Offset(4.5, 36), const Offset(39.5, 36)]),
      );
      if (notch > 0) {
        expect(strokes[5].points, isNot(contains(const Offset(0, 36))));
        expect(strokes[4].points, isNot(contains(const Offset(0, 36))));
      }
    }
  });

  test('independent-bar middle tips follow the requested inset', () {
    for (final inset in [0.0, 4.0, 8.0]) {
      final font = SevenSegmentFont(
        name: 'Independent bar reference',
        digitWidth: 43,
        segmentThickness: 8,
        slant: 0,
        shape: LcdSegmentShape.squared,
        middleJunctionInset: inset,
      );
      final p = font.glyphFor('8').strokes[6].points;
      expect(p.first, Offset(inset, 36));
      expect(p[3], Offset(43 - inset, 36));
    }
  });

  test('middle tip and vertical staffs share the exact uneased junction', () {
    for (final inset in [0.0, .65, 4.5, 9.0]) {
      final font = SevenSegmentFont(
        name: 'Reference',
        digitWidth: 44,
        segmentThickness: 9,
        gap: 0,
        slant: 0,
        middleJunctionInset: inset,
      );
      final glyph = font.glyphFor('8');
      final left = Offset(inset, 36);
      final right = Offset(44 - inset, 36);
      expect(glyph.strokes[6].points, containsAll([left, right]));
      for (final index in [4, 5]) {
        expect(glyph.strokes[index].points, contains(left));
      }
      for (final index in [1, 2]) {
        expect(glyph.strokes[index].points, contains(right));
      }
    }
  });

  test(
    'clearance does not invert short junction edges or overlap segments',
    () {
      for (final inset in [0.0, .01, .65, 4.5, 8.99, 9.0]) {
        for (final notch in [0.0, .01, .65, 4.5, 9.0]) {
          for (final ease in [0.0, 1.3]) {
            final font = SevenSegmentFont(
              name: 'Junction stress test',
              digitWidth: 44,
              segmentThickness: 9,
              gap: 1.25,
              slant: .13,
              middleJunctionInset: inset,
              middleOuterNotch: notch,
              cornerEase: ease,
            );
            _expectSeparatedConvexSegments(font.glyphFor('8'), font.height);
          }
        }
      }
      for (final font in LcdFonts.all.whereType<SevenSegmentFont>()) {
        if (font.shape == LcdSegmentShape.mitered) {
          _expectSeparatedConvexSegments(font.glyphFor('8'), font.height);
        }
      }
    },
  );

  test('independent bars reject inverted side edges', () {
    // Each pair straddles the shape-specific vertical length limit.
    for (final (shape, thickness, validGap, invalidGap) in [
      (LcdSegmentShape.legacy, 12.0, 2.3, 2.5),
      (LcdSegmentShape.beveled, 15.0, 2.5, 2.6),
      (LcdSegmentShape.squared, 16.0, 5.6, 5.7),
    ]) {
      SevenSegmentFont font(double gap) => SevenSegmentFont(
        name: 'Boundary reference',
        digitWidth: 60,
        segmentThickness: thickness,
        shape: shape,
        gap: gap,
        slant: 0,
      );
      expect(() => font(invalidGap), throwsAssertionError);
      final accepted = font(validGap);
      final strokes = accepted.glyphFor('8').strokes;
      for (final index in [1, 2, 4, 5]) {
        final points = strokes[index].points;
        expect(points[2].dy, greaterThan(points[1].dy));
        expect(points[4].dy, greaterThan(points[5].dy));
      }
    }
    SevenSegmentFont legacy(double gap) => SevenSegmentFont(
      name: 'Inverted legacy bars',
      digitWidth: 60,
      segmentThickness: 16,
      gap: gap,
      shape: LcdSegmentShape.legacy,
    );
    expect(() => legacy(7.5), throwsAssertionError);
  });

  test('wide custom fonts keep the plus within the cap height', () {
    const font = SevenSegmentFont(name: 'Wide', digitWidth: 120);
    final points = font.glyphFor('+').strokes.expand((s) => s.points);
    expect(points.map((p) => p.dy).reduce(math.min), 0);
    expect(points.map((p) => p.dy).reduce(math.max), font.height);
    SevenSegmentFont wide(double width) =>
        SevenSegmentFont(name: 'Too wide', digitWidth: width);
    expect(() => wide(120.1), throwsAssertionError);
  });

  test('font geometries are distinct', () {
    final signatures = LcdFonts.all.map((font) {
      return font
          .glyphFor('8')
          .strokes
          .map((s) => [s.points, ...s.additionalContours].join(';'))
          .join('|');
    }).toSet();
    expect(signatures.length, LcdFonts.all.length);
  });
}

// A separating axis for each polygon pair proves the segment interiors are
// disjoint, including short seams that disappear during the gap offset.
void _expectSeparatedConvexSegments(LcdGlyph glyph, double height) {
  const tolerance = 1e-8;
  final polygons = glyph.strokes.map((stroke) => stroke.points).toList();
  for (final polygon in polygons) {
    expect(polygon.length, greaterThanOrEqualTo(3));
    for (var i = 0; i < polygon.length; i++) {
      final p = polygon[i];
      final a = polygon[(i + 1) % polygon.length] - p;
      final b =
          polygon[(i + 2) % polygon.length] - polygon[(i + 1) % polygon.length];
      expect(p.dx, inInclusiveRange(-tolerance, glyph.width + tolerance));
      expect(p.dy, inInclusiveRange(-tolerance, height + tolerance));
      expect(a.dx * b.dy - a.dy * b.dx, greaterThanOrEqualTo(-tolerance));
    }
  }
  for (var i = 0; i < polygons.length; i++) {
    for (var j = i + 1; j < polygons.length; j++) {
      final a = polygons[i];
      final b = polygons[j];
      final separated = [a, b].any((polygon) {
        for (var k = 0; k < polygon.length; k++) {
          final edge = polygon[(k + 1) % polygon.length] - polygon[k];
          if (edge.distance <= tolerance) continue;
          final normal = Offset(-edge.dy, edge.dx) / edge.distance;
          // Projects a vertex onto the candidate separating axis.
          double project(Offset p) => p.dx * normal.dx + p.dy * normal.dy;
          final pa = a.map(project);
          final pb = b.map(project);
          final aMax = pa.reduce((a, b) => math.max(a, b));
          final aMin = pa.reduce((a, b) => math.min(a, b));
          final bMax = pb.reduce((a, b) => math.max(a, b));
          final bMin = pb.reduce((a, b) => math.min(a, b));
          if (aMax < bMin - tolerance || bMax < aMin - tolerance) {
            return true;
          }
        }
        return false;
      });
      expect(separated, isTrue, reason: 'segments $i and $j');
    }
  }
}

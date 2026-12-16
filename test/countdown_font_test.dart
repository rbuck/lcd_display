import 'package:flutter/widgets.dart' show Offset, Path;
import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

/// Checks Countdown's approved shared construction rules.
void main() {
  const font = LcdFonts.countdown;
  const width = CountdownFont.bodyWidth;
  const height = 72.0;

  test('digits and letters have a cached tabular cell', () {
    expect(font.name, 'Countdown');
    for (final c in '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('')) {
      expect(font.supports(c), isTrue);
      final glyph = font.glyphFor(c);
      expect(glyph.width, CountdownFont.cellWidth);
      expect(glyph.strokes, hasLength(1));
      expect(glyph.strokes.single.active, isTrue);
      expect(font.glyphFor(c.toLowerCase()), same(glyph));
      for (final p in [
        ...glyph.strokes.single.points,
        ...glyph.strokes.single.additionalContours.expand((c) => c),
      ]) {
        expect(p.dx, inInclusiveRange(-1e-8, glyph.width + 1e-8));
        expect(p.dy, inInclusiveRange(-1e-8, height + 1e-8));
      }
    }
    for (final c in ['½', '⅓', '⅔']) {
      expect(font.glyphFor(c).strokes, hasLength(3));
      expect(font.glyphFor(c), same(font.glyphFor(c)));
    }
  });

  test('2 and 5 reflect; 6 and 9 rotate, preserving winding', () {
    final two = font.glyphFor('2').strokes.single;
    final five = font.glyphFor('5').strokes.single;
    final six = font.glyphFor('6').strokes.single;
    final nine = font.glyphFor('9').strokes.single;
    expect(
      two.points,
      five.points.reversed.map((p) => Offset(p.dx, height - p.dy)).toList(),
    );
    expect(
      nine.points,
      six.points.map((p) => Offset(width - p.dx, height - p.dy)).toList(),
    );
    expect(
      nine.additionalContours.single,
      six.additionalContours.single
          .map((p) => Offset(width - p.dx, height - p.dy))
          .toList(),
    );
  });

  test('closed counters share width and the lower 6 and 8 share a guide', () {
    final six = font.glyphFor('6').strokes.single.additionalContours.single;
    final eight = font.glyphFor('8').strokes.single.additionalContours;
    expect(eight, hasLength(2));
    expect(eight[1], six);
    for (final char in '04689'.split('')) {
      for (final c in font.glyphFor(char).strokes.single.additionalContours) {
        final path = Path()..addPolygon(c, true);
        expect(path.getBounds().width, closeTo(20, 1e-8));
      }
    }
    final top = (Path()..addPolygon(eight.first, true)).getBounds();
    final bottom = (Path()..addPolygon(eight.last, true)).getBounds();
    expect(top.bottom, closeTo(33, 1e-8));
    expect(bottom.top, closeTo(34, 1e-8));
  });

  test('8 shoulders are paired around the raised waist', () {
    final points = font.glyphFor('8').strokes.single.points;
    final right = points.where(
      (p) => p.dx > width - 5 && p.dy > 20 && p.dy < 40,
    );
    expect(right, isNotEmpty);
    for (final p in right) {
      final target = Offset(width - p.dx, 67 - p.dy);
      expect(points.any((q) => (q - target).distance < 1e-8), isTrue);
    }
  });

  test('4 has square spur roots, projecting beyond the common body', () {
    final points = font.glyphFor('4').strokes.single.points;
    expect(points, contains(const Offset(width, 50)));
    expect(points, contains(const Offset(width, 55.5)));
    expect(points.any((p) => p.dx > width + 5), isTrue);
  });

  test(
    'closed counters remain transparent and surrounding ink remains filled',
    () {
      Path pathFor(String char) {
        final stroke = font.glyphFor(char).strokes.single;
        final path = Path()..addPolygon(stroke.points, true);
        for (final contour in stroke.additionalContours) {
          path.addPolygon(contour, true);
        }
        return path;
      }

      final zero = pathFor('0');
      expect(zero.contains(const Offset(5, 36)), isTrue);
      expect(zero.contains(const Offset(34, 36)), isFalse);
      expect(zero.contains(const Offset(46, 36)), isTrue);
      final eight = pathFor('8');
      expect(eight.contains(const Offset(34, 18)), isFalse);
      expect(eight.contains(const Offset(8, 18)), isTrue);
      expect(eight.contains(const Offset(25, 36)), isTrue);
      expect(eight.contains(const Offset(14, 54)), isFalse);
      expect(eight.contains(const Offset(35, 54)), isTrue);
    },
  );

  test('plus and minus share the approved light stroke weight', () {
    final plus = font.glyphFor('+').strokes.single;
    final minus = font.glyphFor('-').strokes.single;
    final unicodeMinus = font.glyphFor('−').strokes.single;

    expect(plus.points, minus.points);
    expect(unicodeMinus.points, minus.points);
    expect(minus.additionalContours, isEmpty);
    final horizontal = (Path()..addPolygon(minus.points, true)).getBounds();
    final vertical = (Path()..addPolygon(plus.additionalContours.single, true))
        .getBounds();
    expect(horizontal.height, font.segmentThickness);
    expect(vertical.width, font.segmentThickness);
    expect(horizontal.width, vertical.height);
    expect(horizontal.center, vertical.center);
  });
}

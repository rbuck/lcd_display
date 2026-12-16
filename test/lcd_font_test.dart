import 'package:flutter_test/flutter_test.dart';
import 'package:lcd_display/lcd_display.dart';

void main() {
  test(
    'all five font presets provide every digit and common readout symbol',
    () {
      expect(LcdFonts.all.length, 5);
      for (final font in LcdFonts.all) {
        for (final character in '0123456789+-.−/: ½⅓⅔'.split('')) {
          expect(font.supports(character), isTrue, reason: font.name);
          final glyph = font.glyphFor(character);
          expect(glyph.width, greaterThan(0));
          for (final stroke in glyph.strokes) {
            for (final p in stroke.points) {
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
        expect(font.supports('Z'), isFalse);
        expect(font.glyphFor('Z'), same(font.glyphFor('?')));
      }
    },
  );

  test('digit masks and cache are correct', () {
    const count = [6, 2, 5, 5, 4, 5, 6, 3, 7, 6];
    for (final font in LcdFonts.all) {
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

  test('font geometries are distinct', () {
    final signatures = LcdFonts.all.map((font) {
      return font
          .glyphFor('8')
          .strokes
          .map((s) => s.points.join(';'))
          .join('|');
    }).toSet();
    expect(signatures.length, LcdFonts.all.length);
  });
}

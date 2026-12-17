import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_optical_raster.dart';
import 'lcd_palette.dart';

/// An optional decorative outline inside the LCD glass.
@immutable
class LcdPerimeterLine {
  /// Defines the inset, stroke width and ink color in LCD coordinates.
  const LcdPerimeterLine({
    this.inset = 12,
    this.width = 1,
    this.color = LcdPalette.perimeterLine,
  }) : assert(inset >= 0 && inset < double.infinity),
       assert(width > 0 && width < double.infinity);

  /// Clearance from the display boundary to the outside of the stroke.
  final double inset;

  /// Stroke thickness in logical LCD units.
  final double width;

  /// Outline color, including opacity.
  final Color color;

  @override
  bool operator ==(Object other) =>
      other is LcdPerimeterLine &&
      inset == other.inset &&
      width == other.width &&
      color == other.color;

  @override
  int get hashCode => Object.hash(inset, width, color);
}

/// Optical parameters for a reflective LCD, independent of its content.
///
/// Use LcdThemeData.material to select cached optics, or obtain [substrate]
/// and [foreground] for the original vector decorations. The substrate uses
/// a shared, deterministic grain asset; no noise is generated during painting.
@immutable
class LcdMaterial {
  /// Creates an optical material. Strengths are normalized to 0–1.
  ///
  /// Zero illumination preserves the original radial substrate gradient.
  /// [lightAngle] locates the light source clockwise from the right (degrees).
  const LcdMaterial({
    this.lightColor = LcdPalette.substrateLight,
    this.darkColor = LcdPalette.substrateDark,
    this.borderColor = LcdPalette.border,
    this.cornerRadius = 10,
    this.grain = 0,
    this.illumination = 0,
    this.edgeShadow = 0,
    this.reflection = 0,
    this.lightAngle = 245,
    this.perimeterLine,
  }) : assert(cornerRadius >= 0 && cornerRadius < double.infinity),
       assert(grain >= 0 && grain <= 1),
       assert(illumination >= 0 && illumination <= 1),
       assert(edgeShadow >= 0 && edgeShadow <= 1),
       assert(reflection >= 0 && reflection <= 1),
       assert(lightAngle >= 0 && lightAngle <= 360);

  /// The original, untextured display appearance.
  static const flat = LcdMaterial();

  /// A restrained reflective instrument appearance.
  static const reflective = LcdMaterial(
    grain: .45,
    illumination: .65,
    edgeShadow: .65,
    reflection: .20,
  );

  /// The lighter end of the substrate color range.
  final Color lightColor;

  /// The darker end of the substrate color range.
  final Color darkColor;

  /// Color of the thin outer border.
  final Color borderColor;

  /// Exterior corner radius in logical pixels.
  final double cornerRadius;

  /// Opacity multiplier for the fine, neutral substrate grain.
  final double grain;

  /// Strength of directional rather than radial illumination.
  final double illumination;

  /// Strength of the recessed perimeter shading.
  ///
  /// The light-facing walls cast the strongest shadows into the recess;
  /// a smaller ambient component remains on the other sides.
  final double edgeShadow;

  /// Strength of the broad cover-glass highlight.
  final double reflection;

  /// Clockwise angle of the light source from the right, in degrees.
  final double lightAngle;

  /// Optional rounded inset outline, independent of the outer border.
  ///
  /// Painted above the content with the static glass optics. It does not
  /// impose content padding; layouts should leave suitable clearance.
  final LcdPerimeterLine? perimeterLine;

  Alignment get _direction {
    final radians = lightAngle * math.pi / 180;
    return Alignment(math.cos(radians), math.sin(radians));
  }

  /// Static substrate, painted underneath the display content.
  BoxDecoration get substrate {
    final midpoint = Color.lerp(lightColor, darkColor, .5)!;
    return BoxDecoration(
      gradient: illumination == 0
          ? RadialGradient(radius: .85, colors: [lightColor, darkColor])
          : LinearGradient(
              begin: _direction,
              end: -_direction,
              colors: [
                Color.lerp(midpoint, lightColor, illumination)!,
                Color.lerp(midpoint, darkColor, illumination)!,
              ],
            ),
      borderRadius: BorderRadius.circular(cornerRadius),
      border: Border.fromBorderSide(BorderSide(color: borderColor)),
      image: grain == 0
          ? null
          : DecorationImage(
              image: const AssetImage(
                'assets/grain.png',
                package: 'lcd_display',
              ),
              fit: BoxFit.none,
              repeat: ImageRepeat.repeat,
              scale: 2,
              opacity: grain,
              filterQuality: FilterQuality.low,
            ),
    );
  }

  /// Opt-in cached substrate. Simple untextured gradients stay vector.
  ///
  /// Identical textured panels at the same size and pixel density share a
  /// raster image through Flutter's image cache.
  Decoration get cachedSubstrate =>
      grain == 0 ? substrate : OpticalRasterDecoration(substrate);

  /// Opt-in cached foreground. Simple reflections stay vector.
  ///
  /// Shadows, glass and the optional perimeter line are rasterized together,
  /// preserving their ordering above the characters. No extra layer is added.
  Decoration? get cachedForeground {
    final decoration = foreground;
    return decoration == null || (edgeShadow == 0 && perimeterLine == null)
        ? decoration
        : OpticalRasterDecoration(decoration);
  }

  /// Cumulative opt-in optical bitmap activity for this process.
  ///
  /// Bytes are the total RGBA bytes generated, not current cache occupancy.
  /// Requests count configuration resolutions; builds count cache misses.
  static ({int requests, int builds, int completed, int failures, int bytes})
  get rasterStats => OpticalRasterDecoration.stats;

  /// Optional static foreground. Null when all foreground effects are disabled.
  Decoration? get foreground =>
      edgeShadow == 0 && reflection == 0 && perimeterLine == null
      ? null
      : _GlassDecoration(
          radius: cornerRadius,
          edgeShadow: edgeShadow,
          reflection: reflection,
          direction: _direction,
          perimeterLine: perimeterLine,
        );
}

/// Draws bounded gradients and an optional outline without per-pixel work.
class _GlassDecoration extends Decoration {
  const _GlassDecoration({
    required this.radius,
    required this.edgeShadow,
    required this.reflection,
    required this.direction,
    required this.perimeterLine,
  });

  final double radius;
  final double edgeShadow;
  final double reflection;
  final Alignment direction;
  final LcdPerimeterLine? perimeterLine;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _GlassPainter(this, onChanged);

  @override
  bool operator ==(Object other) =>
      other is _GlassDecoration &&
      radius == other.radius &&
      edgeShadow == other.edgeShadow &&
      reflection == other.reflection &&
      direction == other.direction &&
      perimeterLine == other.perimeterLine;

  @override
  int get hashCode =>
      Object.hash(radius, edgeShadow, reflection, direction, perimeterLine);
}

class _GlassPainter extends BoxPainter {
  _GlassPainter(this.decoration, super.onChanged);

  final _GlassDecoration decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    if (size.isEmpty) return;
    final rect = offset & size;
    final radius = Radius.circular(decoration.radius);
    final outline = RRect.fromRectAndRadius(rect, radius);
    final paint = Paint();
    if (decoration.edgeShadow > 0) {
      final depth = math.min(12.0, size.shortestSide * .14);
      final direction = decoration.direction;
      // Normalize by the dominant component so the strongest edge retains
      // its full strength even under diagonal lighting. Keep a quarter of
      // that strength on unlit edges to represent ambient occlusion.
      final dominant = math.max(direction.x.abs(), direction.y.abs());
      const ambient = .25;
      Color shadow(Alignment outward) {
        final facing = direction.x * outward.x + direction.y * outward.y;
        final directional = (facing / dominant).clamp(0.0, 1.0);
        final weight = ambient + (1 - ambient) * directional;
        return Color.fromARGB(
          (decoration.edgeShadow * 96 * weight).round(),
          0,
          0,
          0,
        );
      }

      canvas.save();
      canvas.clipRRect(outline);

      void strip(Rect bounds, Alignment begin, Alignment end) {
        paint.shader = LinearGradient(
          begin: begin,
          end: end,
          colors: [shadow(begin), LcdPalette.transparent],
        ).createShader(bounds);
        canvas.drawRect(bounds, paint);
      }

      strip(
        Rect.fromLTWH(rect.left, rect.top, rect.width, depth),
        Alignment.topCenter,
        Alignment.bottomCenter,
      );
      strip(
        Rect.fromLTWH(rect.left, rect.bottom - depth, rect.width, depth),
        Alignment.bottomCenter,
        Alignment.topCenter,
      );
      strip(
        Rect.fromLTWH(rect.left, rect.top, depth, rect.height),
        Alignment.centerLeft,
        Alignment.centerRight,
      );
      strip(
        Rect.fromLTWH(rect.right - depth, rect.top, depth, rect.height),
        Alignment.centerRight,
        Alignment.centerLeft,
      );
      canvas.restore();
    }
    if (decoration.reflection > 0) {
      paint.shader = LinearGradient(
        begin: decoration.direction,
        end: -decoration.direction,
        colors: [
          Color.fromARGB((decoration.reflection * 100).round(), 255, 255, 255),
          LcdPalette.transparentWhite,
        ],
        stops: const [0, .65],
      ).createShader(rect);
      canvas.drawRRect(outline, paint);
    }

    final line = decoration.perimeterLine;
    if (line != null) {
      // The inset describes the outside edge, not the stroke centerline.
      // Omit the line if the remaining interior cannot contain the stroke.
      if (size.shortestSide <= 2 * (line.inset + line.width)) return;
      final pathBounds = rect.deflate(line.inset + line.width / 2);
      final lineRadius = Radius.circular(
        math.min(decoration.radius, pathBounds.shortestSide / 2),
      );
      canvas.save();
      canvas.clipRRect(outline);
      canvas.drawRRect(
        RRect.fromRectAndRadius(pathBounds, lineRadius),
        paint
          ..shader = null
          ..color = line.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = line.width,
      );
      canvas.restore();
    }
  }
}

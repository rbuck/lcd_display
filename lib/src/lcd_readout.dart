import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_font.dart';
import 'lcd_text.dart';
import 'lcd_theme.dart';

/// A segmented readout with separately positioned prefix, value and fine value.
///
/// Reserve the prefix, secondary or unit slot to prevent jumps when
/// extinguishing those fields. The application owns formatting and numeric
/// interpretation.
class LcdReadout extends StatefulWidget {
  /// Creates a readout with independently configurable display fields.
  const LcdReadout({
    super.key,
    required this.value,
    this.prefix,
    this.secondary,
    this.unit,
    this.referenceText,
    this.reservePrefix = false,
    this.reserveSecondary = false,
    this.reserveUnit = false,
    this.secondaryScale = .4,
    this.prefixScale = .42,
    this.verticalGapInSegments = 1,
    this.letterSpacing,
    this.font,
    this.renderer = const SegmentLcdRenderer(),
    this.semanticLabel,
    this.valueAlignment = Alignment.center,
  }) : assert(secondaryScale > 0 && secondaryScale <= 1),
       assert(prefixScale > 0 && prefixScale <= 1),
       assert(verticalGapInSegments >= 0),
       assert(letterSpacing == null || letterSpacing >= 0);

  /// Primary segmented value.
  final String value;

  /// Optional prefix, such as a reciprocal indicator.
  final String? prefix;

  /// Optional smaller secondary reading.
  final String? secondary;

  /// Optional unit label beneath the digits.
  final String? unit;

  /// Reference value used to reserve primary digit width.
  final String? referenceText;

  /// Whether to reserve prefix space when it is absent.
  final bool reservePrefix;

  /// Whether to reserve secondary space when it is absent.
  final bool reserveSecondary;

  /// Whether to reserve unit-label height even when the unit is absent.
  final bool reserveUnit;

  /// Secondary digit height relative to the main digit height.
  final double secondaryScale;

  /// Prefix digit height relative to the main digit height.
  final double prefixScale;

  /// Vertical field gap in multiples of segment thickness.
  final double verticalGapInSegments;

  /// Optional interdigit clearance override in font units.
  final double? letterSpacing;

  /// Optional font override; otherwise uses the inherited theme.
  final LcdFont? font;

  /// Renderer used for all segmented fields.
  final LcdRenderer renderer;

  /// Optional accessible description of the entire reading.
  final String? semanticLabel;

  /// Alignment of the primary value inside its reserved slot.
  final Alignment valueAlignment;

  @override
  State<LcdReadout> createState() => _LcdReadoutState();
}

class _LcdReadoutState extends State<LcdReadout> {
  (String, LcdFont, double?)? _referenceKey;
  LcdRun? _referenceRun;

  // Retain only one representative run per mounted readout. Frequently
  // changing numeric values never populate a process-wide string cache.
  LcdRun _reference(LcdRun actual, LcdFont font, LcdThemeData theme) {
    final text = widget.referenceText;
    if (text == null) {
      _referenceKey = null;
      _referenceRun = null;
      return actual;
    }
    final key = (text, font, widget.letterSpacing);
    if (key != _referenceKey) {
      _referenceRun = text == actual.text
          ? actual
          : LcdRun(
              text,
              font,
              letterSpacing: widget.letterSpacing,
              diagnostics: theme.diagnostics,
            );
      _referenceKey = key;
    }
    return _referenceRun!;
  }

  /// Measures and arranges the readout within available space.
  @override
  Widget build(BuildContext context) {
    final theme = LcdTheme.of(context);
    final reading = widget;
    final effectiveFont = reading.font ?? theme.font;
    final hasPrefix =
        reading.reservePrefix || (reading.prefix?.isNotEmpty ?? false);
    final hasSecondary =
        reading.reserveSecondary || (reading.secondary?.isNotEmpty ?? false);
    final hasUnit = reading.reserveUnit || (reading.unit?.isNotEmpty ?? false);
    final label =
        reading.semanticLabel ??
        [
          ?reading.prefix,
          reading.value,
          ?reading.secondary,
          ?reading.unit,
        ].join(' ');
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // A bounded slot is usual; these defaults support standalone examples.
          final width = constraints.hasBoundedWidth
              ? constraints.maxWidth
              : 240.0;
          final height = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : 180.0;
          final unitHeight = hasUnit ? math.min(32.0, height * .15) : 0.0;
          final gapRatio =
              effectiveFont.segmentThickness /
              effectiveFont.height *
              reading.verticalGapInSegments;
          final prefixWidth = hasPrefix ? width * .23 : 0.0;
          final bodyWidth = width - prefixWidth;
          final actualRun = LcdRun(
            reading.value,
            effectiveFont,
            letterSpacing: reading.letterSpacing,
            diagnostics: theme.diagnostics,
          );
          final refRun = _reference(actualRun, effectiveFont, theme);
          final mainRatio =
              math.max(refRun.width, actualRun.width) / effectiveFont.height;
          final maxByWidth = mainRatio > 0 ? bodyWidth / mainRatio : height;
          final mainHeight = math.min(
            maxByWidth,
            (height - unitHeight) /
                (1 + (hasSecondary ? reading.secondaryScale + gapRatio : 0)),
          );
          final gap = mainHeight * gapRatio;

          final contentHeight =
              mainHeight +
              (hasSecondary ? gap + mainHeight * reading.secondaryScale : 0) +
              unitHeight;

          // Creates one segmented field without duplicating readout semantics.
          Widget digits(String content, double h) => LcdText(
            content,
            font: effectiveFont,
            renderer: reading.renderer,
            height: h,
            letterSpacing: reading.letterSpacing,
            excludeSemantics: true,
          );

          return SizedBox(
            width: width,
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (hasPrefix)
                  SizedBox(
                    width: prefixWidth,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: math.max(0.0, (height - contentHeight) / 2),
                        ),
                        child: digits(
                          reading.prefix ?? '',
                          mainHeight * reading.prefixScale,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: bodyWidth,
                        height: mainHeight,
                        child: LcdText.measured(
                          actualRun,
                          referenceRun: reading.referenceText == null
                              ? null
                              : refRun,
                          renderer: reading.renderer,
                          height: mainHeight,
                          alignment: reading.valueAlignment,
                          excludeSemantics: true,
                        ),
                      ),
                      if (hasSecondary) ...[
                        SizedBox(height: gap),
                        SizedBox(
                          width: bodyWidth,
                          height: mainHeight * reading.secondaryScale,
                          child: digits(
                            reading.secondary ?? '',
                            mainHeight * reading.secondaryScale,
                          ),
                        ),
                      ],
                      if (hasUnit)
                        SizedBox(
                          height: unitHeight,
                          child: reading.unit == null || reading.unit!.isEmpty
                              ? null
                              : Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      reading.unit!,
                                      style: theme.labelStyle.copyWith(
                                        color: theme.activeColor,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

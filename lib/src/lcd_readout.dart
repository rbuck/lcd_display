import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_font.dart';
import 'lcd_text.dart';
import 'lcd_theme.dart';

/// A segmented readout with separately positioned prefix, value and fine value.
///
/// Reserve the prefix or secondary slot to prevent jumps when extinguishing
/// those fields. The application owns formatting and numeric interpretation.
class LcdReadout extends StatelessWidget {
  const LcdReadout({
    super.key,
    required this.value,
    this.prefix,
    this.secondary,
    this.unit,
    this.referenceText,
    this.reservePrefix = false,
    this.reserveSecondary = false,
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

  final String value;
  final String? prefix;
  final String? secondary;
  final String? unit;
  final String? referenceText;
  final bool reservePrefix;
  final bool reserveSecondary;
  final double secondaryScale;
  final double prefixScale;
  final double verticalGapInSegments;
  final double? letterSpacing;
  final LcdFont? font;
  final LcdRenderer renderer;
  final String? semanticLabel;
  final Alignment valueAlignment;

  @override
  Widget build(BuildContext context) {
    final theme = LcdTheme.of(context);
    final effectiveFont = font ?? theme.font;
    final hasPrefix = reservePrefix || (prefix?.isNotEmpty ?? false);
    final hasSecondary = reserveSecondary || (secondary?.isNotEmpty ?? false);
    final hasUnit = unit?.isNotEmpty ?? false;
    final label =
        semanticLabel ?? [?prefix, value, ?secondary, ?unit].join(' ');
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
              verticalGapInSegments;
          final prefixWidth = hasPrefix ? width * .23 : 0.0;
          final bodyWidth = width - prefixWidth;
          final refRun = LcdRun(
            referenceText ?? value,
            effectiveFont,
            letterSpacing: letterSpacing,
          );
          final actualRun = LcdRun(
            value,
            effectiveFont,
            letterSpacing: letterSpacing,
          );
          final mainRatio =
              math.max(refRun.width, actualRun.width) / effectiveFont.height;
          final maxByWidth = mainRatio > 0 ? bodyWidth / mainRatio : height;
          final mainHeight = math.min(
            maxByWidth,
            (height - unitHeight) /
                (1 + (hasSecondary ? secondaryScale + gapRatio : 0)),
          );
          final gap = mainHeight * gapRatio;

          final contentHeight =
              mainHeight +
              (hasSecondary ? gap + mainHeight * secondaryScale : 0) +
              unitHeight;

          Widget digits(
            String content,
            double h, {
            String? reference,
            Alignment alignment = Alignment.center,
          }) => LcdText(
            content,
            font: effectiveFont,
            renderer: renderer,
            height: h,
            referenceText: reference,
            alignment: alignment,
            letterSpacing: letterSpacing,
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
                        child: digits(prefix ?? '', mainHeight * prefixScale),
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
                        child: digits(
                          value,
                          mainHeight,
                          reference: referenceText,
                          alignment: valueAlignment,
                        ),
                      ),
                      if (hasSecondary) ...[
                        SizedBox(height: gap),
                        SizedBox(
                          width: bodyWidth,
                          height: mainHeight * secondaryScale,
                          child: digits(
                            secondary ?? '',
                            mainHeight * secondaryScale,
                          ),
                        ),
                      ],
                      if (hasUnit)
                        SizedBox(
                          height: unitHeight,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                unit!,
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

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'lcd_font.dart';
import 'lcd_text.dart';
import 'lcd_theme.dart';

/// Placement of the secondary segmented value relative to the primary value.
enum LcdSecondaryPlacement {
  /// On a separate line below the primary value.
  below,

  /// To the right of the primary value, aligned at the bottom of the digits.
  trailing,
}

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
    this.secondaryReferenceText,
    this.secondaryPlacement = LcdSecondaryPlacement.below,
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
    this.unitAlignment = Alignment.center,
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

  /// Representative secondary value used when fitting the readout.
  ///
  /// A nonempty reference participates in sizing even when the secondary
  /// value is absent. Use [reserveSecondary] separately to retain its
  /// position; otherwise the visible fields are centered without it.
  /// For a reserved trailing field, null defaults to '+8.8'. Wider trailing
  /// values can reduce the scale.
  final String? secondaryReferenceText;

  /// Arrangement of the optional secondary reading.
  final LcdSecondaryPlacement secondaryPlacement;

  /// Whether to reserve prefix space when it is absent.
  final bool reservePrefix;

  /// Whether to retain the secondary field's position when it is absent.
  ///
  /// Use [secondaryReferenceText] to stabilize sizing without retaining
  /// an empty field.
  final bool reserveSecondary;

  /// Whether to reserve unit-label height even when the unit is absent.
  final bool reserveUnit;

  /// Secondary digit height relative to the main digit height.
  final double secondaryScale;

  /// Prefix digit height relative to the main digit height.
  final double prefixScale;

  /// Gap between the primary and secondary fields in primary segment widths.
  /// Horizontal for trailing placement, vertical for below placement.
  /// The original parameter name is retained for compatibility.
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

  /// Alignment of the unit label within the full body region beneath the digits.
  ///
  /// Independent of [valueAlignment] and [secondaryPlacement]. The body
  /// excludes any reserved prefix region. Defaults to [Alignment.center].
  final Alignment unitAlignment;

  @override
  State<LcdReadout> createState() => _LcdReadoutState();
}

// A bounded, per-field reference cache. Never accumulates changing readings.
class _ReferenceRunCache {
  (String, LcdFont, double?)? _key;
  LcdRun? _run;

  LcdRun resolve(String? text, LcdRun actual, LcdThemeData theme) {
    if (text == null) {
      _key = null;
      _run = null;
      return actual;
    }
    final key = (text, actual.font, actual.letterSpacing);
    if (key != _key) {
      _run = text == actual.text
          ? actual
          : LcdRun(
              text,
              actual.font,
              letterSpacing: actual.letterSpacing,
              diagnostics: theme.diagnostics,
            );
      _key = key;
    }
    return _run!;
  }
}

class _LcdReadoutState extends State<LcdReadout> {
  final _primaryReference = _ReferenceRunCache();
  final _secondaryReference = _ReferenceRunCache();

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
          final refRun = _primaryReference.resolve(
            reading.referenceText,
            actualRun,
            theme,
          );
          final trailing =
              hasSecondary &&
              reading.secondaryPlacement == LcdSecondaryPlacement.trailing;
          final below = hasSecondary && !trailing;
          final secondaryText =
              reading.secondaryReferenceText ??
              (trailing && reading.reserveSecondary ? '+8.8' : null);
          // Sizing and spatial reservation are independent. An explicitly
          // referenced field still limits cap height when not displayed.
          final fitSecondary =
              hasSecondary || (secondaryText?.isNotEmpty ?? false);
          final fitTrailing =
              fitSecondary &&
              reading.secondaryPlacement == LcdSecondaryPlacement.trailing;
          final fitBelow = fitSecondary && !fitTrailing;
          final secondaryRun = fitSecondary
              ? LcdRun(
                  reading.secondary ?? '',
                  effectiveFont,
                  letterSpacing: reading.letterSpacing,
                  diagnostics: theme.diagnostics,
                )
              : null;
          final secondaryRef = secondaryRun == null
              ? null
              : _secondaryReference.resolve(secondaryText, secondaryRun, theme);
          final mainRatio =
              math.max(refRun.width, actualRun.width) / effectiveFont.height;
          final secondaryRatio = secondaryRun == null
              ? 0.0
              : math.max(secondaryRun.width, secondaryRef!.width) /
                    effectiveFont.height *
                    reading.secondaryScale;
          final widthRatio =
              mainRatio + (fitTrailing ? gapRatio + secondaryRatio : 0);
          final maxByWidth = widthRatio > 0 ? bodyWidth / widthRatio : height;
          final mainHeight = math.min(
            maxByWidth,
            (height - unitHeight) /
                (1 + (fitBelow ? reading.secondaryScale + gapRatio : 0)),
          );
          final gap = mainHeight * gapRatio;
          final secondaryHeight = mainHeight * reading.secondaryScale;

          final contentHeight =
              mainHeight + (below ? gap + secondaryHeight : 0) + unitHeight;

          Widget primaryField(double fieldWidth) => SizedBox(
            width: fieldWidth,
            height: mainHeight,
            child: LcdText.measured(
              actualRun,
              referenceRun: reading.referenceText == null ? null : refRun,
              renderer: reading.renderer,
              height: mainHeight,
              alignment: reading.valueAlignment,
              excludeSemantics: true,
            ),
          );

          Widget secondaryField(double fieldWidth) => SizedBox(
            width: fieldWidth,
            height: secondaryHeight,
            child: LcdText.measured(
              secondaryRun!,
              referenceRun: secondaryText == null ? null : secondaryRef,
              renderer: reading.renderer,
              height: secondaryHeight,
              excludeSemantics: true,
            ),
          );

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
                      if (trailing)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          textDirection: TextDirection.ltr,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            primaryField(mainHeight * mainRatio),
                            SizedBox(width: gap),
                            secondaryField(mainHeight * secondaryRatio),
                          ],
                        )
                      else
                        primaryField(bodyWidth),
                      if (below) ...[
                        SizedBox(height: gap),
                        secondaryField(bodyWidth),
                      ],
                      if (hasUnit)
                        SizedBox(
                          height: unitHeight,
                          child: reading.unit == null || reading.unit!.isEmpty
                              ? null
                              : Align(
                                  alignment: reading.unitAlignment,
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

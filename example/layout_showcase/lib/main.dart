import 'package:lcd_display/lcd_display.dart';
// First-party showcase: preview internal palettes without exporting them.
// ignore: implementation_imports
import 'package:lcd_display/src/lcd_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Starts the example application.
void main() {
  const material = String.fromEnvironment('LCD_MATERIAL', defaultValue: 'flat');
  const palette = String.fromEnvironment('LCD_PALETTE', defaultValue: 'green');
  runApp(
    const LayoutShowcaseApp(
      palette: palette == 'silver' ? LcdPalette.neutralSilver : null,
      material: material == 'reflective' ? LcdMaterial.reflective : null,
    ),
  );
}

/// Compares the available instrument layouts.
class LayoutShowcaseApp extends StatelessWidget {
  /// Creates the example application.
  const LayoutShowcaseApp({super.key, this.material, this.palette});

  /// Optional optical preset; null preserves the original showcase appearance.
  final LcdMaterial? material;

  /// Optional internal color preset for first-party visual testing.
  final LcdPaletteColors? palette;

  /// Builds the example interface.
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LCD layouts',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: _Gallery(material: material, palette: palette),
  );
}

/// Interactive gallery of LCD display configurations.
class _Gallery extends StatefulWidget {
  /// Creates the gallery widget.
  const _Gallery({required this.material, required this.palette});

  final LcdMaterial? material;
  final LcdPaletteColors? palette;

  /// Creates the state for gallery preferences.
  @override
  State<_Gallery> createState() => _GalleryState();
}

/// Holds the current gallery preferences.
class _GalleryState extends State<_Gallery> {
  // Keep the selected preset index, not a const font instance. Hot reload
  // may replace font instances when their geometry changes.
  int _fontIndex = LcdFonts.all.indexOf(LcdFonts.flash);

  /// Returns the selected font preset.
  LcdFont get _font => LcdFonts.all[_fontIndex];
  int _selected = -1;
  bool _photographic = true;
  bool _highlightMode = false;
  int _mode = 1;
  int _sample = 0;
  static const _modes = ['LENS', 'DRAW', 'XTNS', 'INCR'];
  // Lens, additional draw, whole stops, fractional stops, increment.
  static const _samples = [
    (100, 40, '1', '', '⅓'),
    (5, 500, '13', '⅓', '⅓'),
    (500, 500, '2', '', '½'),
    (100, 68, '1', '½', '½'),
  ];
  static const _titles = [
    'Classic',
    'A · Side-by-side',
    'B · Stacked',
    'C · Annunciator strip',
    'D · Result priority',
  ];

  /// Formats the input for the active mode.
  String get _input {
    final s = _samples[_sample];
    return switch (_mode) {
      0 => s.$1.toString(),
      1 => s.$2.toString(),
      2 => (s.$1 + s.$2).toString(),
      _ => s.$5,
    };
  }

  /// Formats the fractional stop as a photographic fine reading.
  String get _fine => switch (_samples[_sample].$4) {
    '⅓' => '+0.3',
    '½' => '+0.5',
    '⅔' => '+0.7',
    _ => '',
  };

  List<LcdAnnunciator> _annunciators() => [
    for (var i = 0; i < _modes.length; i++)
      LcdAnnunciator(
        _modes[i],
        selected: _mode == i,
        highlighted: _highlightMode && _mode == i,
        onTap: () => setState(() => _mode = i),
      ),
  ];

  LcdReadout _result({
    LcdSecondaryPlacement placement = LcdSecondaryPlacement.below,
  }) {
    final sample = _samples[_sample];
    return LcdReadout(
      value: _photographic ? sample.$3 : '${sample.$3}${sample.$4}',
      // Both notations share one fitting envelope. A blank adjustment
      // collapses without enlarging the remaining digits.
      referenceText: '88⅔',
      secondaryReferenceText: '+8.8',
      secondary: _photographic ? _fine : null,
      secondaryPlacement: placement,
      unit: 'STOPS',
    );
  }

  // This is application-owned geometry, not another library preset.
  Widget _customLayout() {
    final sample = _samples[_sample];
    return LcdCanvas(
      referenceSize: const Size(600, 300),
      children: [
        LcdSlot(
          rect: const Rect.fromLTWH(0, 0, 600, 300),
          padding: const EdgeInsets.all(20),
          child: LcdColumn(
            gap: 20,
            tracks: [
              LcdTrack.fixed(
                extent: 44,
                child: LcdAnnunciatorGroup(
                  arrangement: LcdAnnunciatorArrangement.strip,
                  annunciators: _annunciators(),
                ),
              ),
              LcdTrack.flex(
                child: LcdRow(
                  dividerClearance: 20,
                  tracks: [
                    LcdTrack.flex(weight: 3, child: _result()),
                    const LcdTrack.divider(),
                    LcdTrack.flex(
                      weight: 2,
                      child: LcdColumn(
                        dividerClearance: 20,
                        tracks: [
                          LcdTrack.flex(
                            child: LcdReadout(
                              value: _input,
                              referenceText: _mode == 3 ? null : '8888',
                              unit: _mode == 3 ? 'STOPS' : 'mm',
                            ),
                          ),
                          const LcdTrack.divider(),
                          LcdTrack.flex(
                            child: LcdReadout(
                              value: (sample.$1 + sample.$2).toString(),
                              referenceText: '8888',
                              unit: 'XTNS mm',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Recolor the selected optical material without changing its geometry,
  // lighting, grain or caching policy. This is a first-party preview adapter,
  // not a new package-level palette selection API.
  LcdThemeData _theme() {
    final material = widget.material;
    final palette = widget.palette;
    if (palette == null) {
      return material == null
          ? LcdThemeData(font: _font)
          : LcdThemeData.material(font: _font, material: material);
    }
    final optics = material ?? LcdMaterial.flat;
    final line = optics.perimeterLine;
    return LcdThemeData.material(
      font: _font,
      activeColor: palette.activeInk,
      inactiveColor: palette.inactiveInk,
      annunciatorHighlightTextColor: palette.substrateLight,
      material: LcdMaterial(
        lightColor: palette.substrateLight,
        darkColor: palette.substrateDark,
        borderColor: palette.border,
        cornerRadius: optics.cornerRadius,
        grain: optics.grain,
        illumination: optics.illumination,
        edgeShadow: optics.edgeShadow,
        reflection: optics.reflection,
        lightAngle: optics.lightAngle,
        perimeterLine: line == null
            ? null
            : LcdPerimeterLine(
                inset: line.inset,
                width: line.width,
                color: palette.perimeterLine,
              ),
      ),
    );
  }

  /// Builds the layout gallery and its example controls.
  @override
  Widget build(BuildContext context) {
    final lcdTheme = _theme();
    return Scaffold(
      appBar: AppBar(title: const Text('LCD layout showcase')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButton<int>(
              value: _fontIndex,
              isExpanded: true,
              items: [
                for (var i = 0; i < LcdFonts.all.length; i++)
                  DropdownMenuItem(value: i, child: Text(LcdFonts.all[i].name)),
              ],
              onChanged: (index) => setState(() => _fontIndex = index!),
            ),
            DropdownButton<int>(
              value: _selected,
              isExpanded: true,
              items: [
                const DropdownMenuItem<int>(
                  value: -1,
                  child: Text('All layouts'),
                ),
                for (final layout in LcdLayout.values)
                  DropdownMenuItem<int>(
                    value: layout.index,
                    child: Text(_titles[layout.index]),
                  ),
                DropdownMenuItem<int>(
                  value: LcdLayout.values.length,
                  child: const Text('Custom layout'),
                ),
              ],
              onChanged: (index) => setState(() => _selected = index!),
            ),
            const Text('Reading'),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < _samples.length; i++)
                  ChoiceChip(
                    label: Text(
                      const [
                        '40 mm',
                        '500 mm / 13⅓',
                        '1000 mm XTNS',
                        'Half stop',
                      ][i],
                    ),
                    selected: _sample == i,
                    onSelected: (_) => setState(() {
                      _sample = i;
                      _mode = i == 2 ? 2 : 1;
                    }),
                  ),
              ],
            ),
            SwitchListTile(
              title: const Text('Photographic fractional stops'),
              value: _photographic,
              onChanged: (v) => setState(() => _photographic = v),
            ),
            SwitchListTile(
              title: const Text('Highlight selected mode'),
              value: _highlightMode,
              onChanged: (v) => setState(() => _highlightMode = v),
            ),
            for (final layout in LcdLayout.values)
              if (_selected == -1 || _selected == layout.index) ...[
                const SizedBox(height: 18),
                Text(
                  _titles[layout.index],
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                LcdTheme(
                  data: lcdTheme,
                  child: LcdInstrumentLayout(
                    layout: layout,
                    annunciators: _annunciators(),
                    input: LcdReadout(
                      value: _input,
                      referenceText: _mode == 3 ? null : '888',
                      unit: _mode == 3 ? 'STOPS' : 'mm',
                    ),
                    result: _result(
                      placement:
                          layout == LcdLayout.classic ||
                              layout == LcdLayout.stacked
                          ? LcdSecondaryPlacement.trailing
                          : LcdSecondaryPlacement.below,
                    ),
                  ),
                ),
              ],
            if (_selected == -1 || _selected == LcdLayout.values.length) ...[
              const SizedBox(height: 18),
              Text(
                'Custom layout',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              LcdTheme(data: lcdTheme, child: _customLayout()),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:lcd_display/lcd_display.dart';
import 'package:material_ui/material_ui.dart';

/// Starts the example application.
void main() => runApp(const LayoutShowcaseApp());

/// Compares the available instrument layouts.
class LayoutShowcaseApp extends StatelessWidget {
  /// Creates the example application.
  const LayoutShowcaseApp({super.key});

  /// Builds the example interface.
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LCD layouts',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: const _Gallery(),
  );
}

/// Interactive gallery of LCD display configurations.
class _Gallery extends StatefulWidget {
  /// Creates the gallery widget.
  const _Gallery();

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
  LcdLayout? _selected;
  bool _photographic = true;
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

  /// Builds the layout gallery and its example controls.
  @override
  Widget build(BuildContext context) {
    final sample = _samples[_sample];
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
              value: _selected == null ? -1 : _selected!.index,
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
              ],
              onChanged: (index) => setState(
                () => _selected = index == -1 ? null : LcdLayout.values[index!],
              ),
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
            for (final layout in LcdLayout.values)
              if (_selected == null || _selected == layout) ...[
                const SizedBox(height: 18),
                Text(
                  _titles[layout.index],
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                LcdTheme(
                  data: LcdThemeData(font: _font),
                  child: LcdInstrumentLayout(
                    layout: layout,
                    annunciators: [
                      for (var i = 0; i < _modes.length; i++)
                        LcdAnnunciator(
                          _modes[i],
                          selected: _mode == i,
                          onTap: () => setState(() => _mode = i),
                        ),
                    ],
                    input: LcdReadout(
                      value: _input,
                      referenceText: _mode == 3 ? null : '888',
                      unit: _mode == 3 ? 'STOPS' : 'mm',
                    ),
                    result: LcdReadout(
                      value: _photographic
                          ? sample.$3
                          : '${sample.$3}${sample.$4}',
                      referenceText: _photographic ? '88' : null,
                      secondary: _photographic ? _fine : null,
                      reserveSecondary: _photographic,
                      unit: 'STOPS',
                    ),
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

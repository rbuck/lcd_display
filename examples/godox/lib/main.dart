import 'package:lcd_display/lcd_display.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const GodoxExampleApp());

/// An original photographic readout demonstration, not a flash controller.
class GodoxExampleApp extends StatelessWidget {
  const GodoxExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Photographic readout',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: const _Demo(),
  );
}

class _Demo extends StatefulWidget {
  const _Demo();

  @override
  State<_Demo> createState() => _DemoState();
}

class _DemoState extends State<_Demo> {
  static const _flash = ['128', '64', '32', '16', '8', '4', '2', '1'];
  static const _shutter = [
    '1000',
    '500',
    '250',
    '125',
    '60',
    '30',
    '15',
    '8',
    '4',
    '2',
    '1',
    '2',
    '4',
    '8',
    '15',
    '30',
  ];
  static const _fine = ['', '+0.3', '+0.5', '+0.7'];
  bool _shutterMode = true;
  int _index = 3;
  int _fineIndex = 1;
  LcdFont _font = LcdFonts.instrument;
  bool _ghost = false;

  List<String> get _values => _shutterMode ? _shutter : _flash;
  bool get _fractional =>
      _shutterMode ? _index < 10 : _index < _flash.length - 1;

  void _step(int delta) => setState(() {
    _index = (_index + delta).clamp(0, _values.length - 1).toInt();
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      appBar: AppBar(title: const Text('Photographic readout')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Shutter')),
                ButtonSegment(value: false, label: Text('Flash power')),
              ],
              selected: {_shutterMode},
              onSelectionChanged: (selection) => setState(() {
                _shutterMode = selection.single;
                _index = _shutterMode ? 3 : 2;
              }),
            ),
            const SizedBox(height: 24),
            LcdTheme(
              data: LcdThemeData(
                font: _font,
                ghostColor: _ghost
                    ? const Color(0x24707a5d)
                    : const Color(0x00000000),
              ),
              child: LcdSurface(
                padding: const EdgeInsets.all(18),
                child: SizedBox(
                  height: width < 400 ? 210 : 260,
                  child: LcdReadout(
                    value: _values[_index],
                    prefix: _fractional ? '1/' : null,
                    reservePrefix: true,
                    secondary: _fine[_fineIndex],
                    reserveSecondary: true,
                    referenceText: _shutterMode ? '8888' : '888',
                    unit: _shutterMode ? 's' : null,
                    valueAlignment: Alignment.centerRight,
                    semanticLabel:
                        'Photographic setting: '
                        '${_fractional ? 'one over ' : ''}${_values[_index]}, '
                        '${_fine[_fineIndex].isEmpty ? 'whole stop' : _fine[_fineIndex]}',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous setting',
                  onPressed: _index > 0 ? () => _step(-1) : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: Slider(
                    value: _index.toDouble(),
                    min: 0,
                    max: (_values.length - 1).toDouble(),
                    divisions: _values.length - 1,
                    onChanged: (v) => setState(() => _index = v.round()),
                  ),
                ),
                IconButton(
                  tooltip: 'Next setting',
                  onPressed: _index < _values.length - 1
                      ? () => _step(1)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Fine adjustment (stops)'),
            Wrap(
              spacing: 8,
              children: [
                for (var i = 0; i < _fine.length; i++)
                  ChoiceChip(
                    label: Text(_fine[i].isEmpty ? 'Whole' : _fine[i]),
                    selected: i == _fineIndex,
                    onSelected: (_) => setState(() => _fineIndex = i),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButton<LcdFont>(
              value: _font,
              isExpanded: true,
              items: [
                for (final font in LcdFonts.all)
                  DropdownMenuItem(value: font, child: Text(font.name)),
              ],
              onChanged: (font) => setState(() => _font = font!),
            ),
            SwitchListTile(
              title: const Text('Unenergized segments'),
              value: _ghost,
              onChanged: (v) => setState(() => _ghost = v),
            ),
            const Text(
              'Readout demonstration only. The fine adjustment is a display '
              'field, not a flash or shutter control.',
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:lcd_display/lcd_display.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const FontShowcaseApp());

class FontShowcaseApp extends StatelessWidget {
  const FontShowcaseApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LCD fonts',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: const _Gallery(),
  );
}

class _Gallery extends StatefulWidget {
  const _Gallery();

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  bool _ghosts = false;
  double _gapMultiplier = 1;
  double _size = 64;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('LCD font showcase')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Unenergized segments'),
            value: _ghosts,
            onChanged: (v) => setState(() => _ghosts = v),
          ),
          Text(
            'Interdigit clearance: ${_gapMultiplier.toStringAsFixed(1)}× thickness',
          ),
          Slider(
            min: 0.5,
            max: 2,
            divisions: 15,
            value: _gapMultiplier,
            onChanged: (v) => setState(() => _gapMultiplier = v),
          ),
          Text('Cap height: ${_size.round()}'),
          Slider(
            min: 36,
            max: 100,
            value: _size,
            onChanged: (v) => setState(() => _size = v),
          ),
          for (final font in LcdFonts.all) ...[
            const SizedBox(height: 16),
            Text(font.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            LcdTheme(
              data: LcdThemeData(
                font: font,
                ghostColor: _ghosts
                    ? const Color(0x24707a5d)
                    : const Color(0x00000000),
              ),
              child: LcdSurface(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final sample in const [
                      '0123456789',
                      '40 128',
                      'AbCdEF',
                      'GHJLno',
                      'PqrStUY',
                      '+0.3 -0.5',
                      '1/125  ⅓ ½ ⅔',
                    ]) ...[
                      LcdText(
                        sample,
                        height: _size,
                        letterSpacing: font.segmentThickness * _gapMultiplier,
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

import 'package:lcd_display/lcd_display.dart';
// First-party showcase: share the internal palette without exporting it.
// ignore: implementation_imports
import 'package:lcd_display/src/lcd_palette.dart';
import 'package:material_ui/material_ui.dart';

/// Interactive optical tuning, separate from the timed workload.
class MaterialPreview extends StatefulWidget {
  /// Creates the adjustable material preview.
  const MaterialPreview({super.key});

  @override
  State<MaterialPreview> createState() => _MaterialPreviewState();
}

class _MaterialPreviewState extends State<MaterialPreview> {
  double _grain = LcdMaterial.reflective.grain;
  double _illumination = LcdMaterial.reflective.illumination;
  double _edge = LcdMaterial.reflective.edgeShadow;
  double _glass = LcdMaterial.reflective.reflection;
  double _angle = LcdMaterial.reflective.lightAngle;
  bool _ghosts = false;
  bool _perimeterLine = false;
  bool _cachedOptics = false;
  bool _tuning = false;

  Widget _slider(
    String label,
    double value,
    ValueChanged<double> change, {
    double max = 1,
  }) => Row(
    children: [
      SizedBox(width: 110, child: Text(label)),
      Expanded(
        child: Slider(
          value: value,
          max: max,
          onChangeStart: (_) => setState(() => _tuning = true),
          onChanged: change,
          onChangeEnd: (_) => setState(() => _tuning = false),
        ),
      ),
      SizedBox(width: 42, child: Text(value.toStringAsFixed(max == 1 ? 2 : 0))),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final material = LcdMaterial(
      grain: _grain,
      illumination: _illumination,
      edgeShadow: _edge,
      reflection: _glass,
      lightAngle: _angle,
      perimeterLine: _perimeterLine ? const LcdPerimeterLine() : null,
    );
    final useBitmap = _cachedOptics && !_tuning;
    return Scaffold(
      appBar: AppBar(title: const Text('LCD materials')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            LcdTheme(
              data: LcdThemeData(
                font: LcdFonts.flash,
                surface: useBitmap
                    ? material.cachedSubstrate
                    : material.substrate,
                foreground: useBitmap
                    ? material.cachedForeground
                    : material.foreground,
                ghostColor: _ghosts
                    ? LcdPalette.ghostSegment
                    : LcdPalette.transparent,
              ),
              child: const LcdSurface(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  height: 170,
                  child: LcdReadout(
                    prefix: '1/',
                    value: '125',
                    secondary: '+0.3',
                    unit: 's',
                    reservePrefix: true,
                    reserveSecondary: true,
                    referenceText: '888',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _slider('Grain', _grain, (v) => setState(() => _grain = v)),
            _slider(
              'Illumination',
              _illumination,
              (v) => setState(() => _illumination = v),
            ),
            _slider('Edge shadow', _edge, (v) => setState(() => _edge = v)),
            _slider('Reflection', _glass, (v) => setState(() => _glass = v)),
            _slider(
              'Light angle',
              _angle,
              (v) => setState(() => _angle = v),
              max: 360,
            ),
            SwitchListTile(
              title: const Text('Unenergized segments'),
              value: _ghosts,
              onChanged: (v) => setState(() => _ghosts = v),
            ),
            SwitchListTile(
              title: const Text('Perimeter line'),
              value: _perimeterLine,
              onChanged: (v) => setState(() => _perimeterLine = v),
            ),
            SwitchListTile(
              title: const Text('Bitmap optics'),
              value: _cachedOptics,
              onChanged: (v) => setState(() => _cachedOptics = v),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _apply(LcdMaterial.flat),
                  child: const Text('Flat'),
                ),
                TextButton(
                  onPressed: () => _apply(LcdMaterial.reflective),
                  child: const Text('Reflective'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _apply(LcdMaterial material) {
    setState(() {
      _grain = material.grain;
      _illumination = material.illumination;
      _edge = material.edgeShadow;
      _glass = material.reflection;
      _angle = material.lightAngle;
      _perimeterLine = material.perimeterLine != null;
    });
  }
}

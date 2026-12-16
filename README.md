# lcd_display

Reusable segmented LCD fonts, numeric readouts, and wide instrument layouts
for Flutter. Intended for photographic instruments, calculators, and other
applications that need precisely controlled LCD typography.

The library depends only on the Flutter SDK. It does not perform exposure
math, store application state, or depend on a particular rotary control.

## API

```dart
import 'package:lcd_display/lcd_display.dart';

// A single segmented value.
const LcdText(
  '40',
  font: LcdFonts.instrument,
  height: 110,
);

// Independently positioned fractional prefix and fine adjustment.
const LcdTheme(
  data: LcdThemeData(font: LcdFonts.instrument),
  child: LcdSurface(
    padding: EdgeInsets.all(16),
    child: SizedBox(
      width: 300,
      height: 200,
      child: LcdReadout(
        prefix: '1/',
        value: '125',
        secondary: '+0.3',
        unit: 's',
        reservePrefix: true,
        reserveSecondary: true,
        referenceText: '8888',
      ),
    ),
  ),
);
```

The example assumes Flutter's `widgets.dart` is also imported. Pass these
widgets to your existing application; the library does not provide an app shell.

## Fonts

| Preset | Geometry |
| --- | --- |
| `LcdFonts.classic` | Independent beveled segments |
| `LcdFonts.voyager` | Slanted, sharply mitered classic calculator style |
| `LcdFonts.instrument` | Broad, closely fitted photographic-instrument segments |
| `LcdFonts.contemporary` | Upright, lightly clipped square segments |
| `LcdFonts.bellows` | Legacy Bellows-inspired independent bars |

These are original configurable vector geometries, not third-party font files
or pixel-exact reproductions. The legacy preset is based on the earlier Bellows
painter; it has not yet been visually calibrated to the current app.
Digits, signs, decimal point, colon, slash, space, ½/⅓/⅔, and a subset of Latin
letters are supported. Seven-segment letter shapes are necessarily approximate.
Unsupported characters have a replacement glyph; use `font.supports()` to test.

Use `SevenSegmentFont` to create another preset. Segment thickness, segment
junction gaps, slant and digit width are independent. Default interdigit
clearance is one nominal segment thickness, measured between complete sheared
cells. Override `letterSpacing` in font coordinates if desired. Decimal
punctuation has a deliberately tighter gap.

## Readouts

`LcdReadout` composes a large value, a smaller independent prefix, an
optional secondary value, and a unit. Set `reservePrefix` and
`reserveSecondary` to retain the fields when they are blank. The secondary
cap height defaults to 40% of the main cap height with a vertical gap of one
primary segment thickness. `referenceText` reserves a representative maximum
width so the digit height stays consistent across shorter values; exceptionally
wide values fit by reducing their scale. The optional `valueAlignment` property
allows right-aligned rolling digits.

Photographic stop notation is a presentation policy: the calling application
supplies strings such as `+0.3`, `+0.5`, and `+0.7`. It should preserve exact
fractional-stop values in its own model, never parse these rounded labels back
into the calculation. Mixed fractions are also supported, for example `13⅓`.

## Layouts

`LcdInstrumentLayout` is an optional two-readout layout widget. It accepts
arbitrary input and result widgets plus mode annunciators, and scales the
689×324 reference canvas uniformly. The five presets are:

- `classic`: stacked centered readings with a lower mode column.
- `sideBySide`: vertically centered mode column, input, vertical divider, result.
- `stacked`: full-height mode column with stacked readings.
- `annunciatorStrip`: horizontal modes and two numerical columns.
- `resultPriority`: compact mode cluster, input, larger result slot.

Use `showSurface: false` to overlay the content on an existing faceplate with
its own LCD artwork. These layouts are optional; applications can also arrange
`LcdText` and `LcdReadout` however they like.

## Extensibility and rendering

- Implement `LcdFont` to supply alternate glyph geometry.
- Extend `LcdRenderer` to supply custom segment rendering, including paints,
  textures and shaders; pass it to `LcdText` or `LcdReadout`.
- Wrap a display in `LcdTheme` to supply font, optical colors, ghost segments,
  annunciator typography and a replaceable Flutter surface decoration.
- `LcdSurface` places the static substrate in a separate repaint boundary.
  Font geometry and default renderer paths are cached; changing text does not
  regenerate the surrounding decoration.
- Accessible readouts provide combined semantic labels; callers can override
  them with meaningful spoken text.

No external artwork, font assets, shader dependencies, or native code are needed.

## Examples

Each example is its own Flutter application with a local path dependency.
Only Android host generation is needed initially. The examples use
`material_ui`, following the existing Bellows project; the library itself
does not depend on Material.

| Example | Demonstrates |
| --- | --- |
| `godox` | Original photographic readout inspired by flash controls: independent reciprocal prefix, shutter and power sequences, fine stop value, font switching and ghost segments |
| `font_showcase` | All five fonts, digit and symbol repertoire, adjustable size, clearance and ghosting |
| `layout_showcase` | All five layouts, active annunciator selection, fractional versus photographic presentation and stress readings |

Connect an Android device and run from the package root:

```sh
make run-godox
make run-font_showcase
make run-layout_showcase
```

The targets generate Android host directories if needed. They are ignored in Git,
along with build artifacts. The examples are UI demonstrations: the flash and
shutter sequences do not control a camera or calculate exposure.

## Development

```sh
make help
make verify
```

The checks cover glyph bounds, segment masks, caching, digit clearance,
all layouts, mode callbacks, stable reserved fields, semantic labels, renderer
injection and example smoke tests.

Initial distribution is private (`publish_to: none`). Select a license and
repository URL before publishing. This standalone package can be placed at
`packages/lcd_display` or maintained in its own repository. Bellows and
iQ-15C integration are separate follow-up changes.

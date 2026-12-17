# LCD Display

A reusable Flutter widget package for segmented LCD typography, numeric
readouts, and instrument display layouts.

`lcd_display` provides six original vector fonts, configurable LCD rendering,
independently positioned numeric fields, and reusable instrument layouts.
The package is intended for calculators, photographic instruments, measuring
equipment, and other applications that require precisely controlled LCD
typography.

The package handles typography, geometry, rendering, and presentation,
while leaving the interpretation of displayed values to the application.

## Features

- **Six built-in fonts** — original, mathematically constructed vector geometry:
  - Classic
  - Voyager
  - Flash
  - Upright
  - Retro
  - Countdown
- **Configurable typography** — segment thickness, spacing, slant, corner
  easing, junction geometry, and character proportions.
- **LCD segment rendering** — independently configurable energized and
  unenergized segment colors.
- **Numeric readouts** — independently positioned primary values, fractional
  prefixes, secondary values, and units.
- **Fractional notation** — support for mixed fractions, decimal values,
  arithmetic signs, and common instrument symbols.
- **Instrument layouts** — five built-in layouts for numerical displays
  and mode annunciators.
- **Custom rendering** — application-defined fonts, segment renderers,
  optical colors, and surface decorations.
- **Cached geometry** — reusable glyph geometry and rendering paths.
- **Independent repaint boundaries** — separates static display decoration
  from changing numerical content.
- **Accessibility** — configurable semantic labels for displayed values.
- **Self-contained implementation** — a bundled deterministic grain texture,
  no external fonts, shader dependencies, or native code.

## Repository structure

```text
lcd_display/
├── lib/
│   ├── lcd_display.dart
│   └── src/
├── test/
├── example/
│   ├── README.md
│   ├── godox/
│   ├── font_showcase/
│   ├── layout_showcase/
│   └── performance_showcase/
├── scripts/
├── Makefile
├── pubspec.yaml
├── analysis_options.yaml
├── CHANGELOG.md
├── LICENSE
└── README.md
```

The `lib/` directory contains the public package API and implementation.

The `test/` directory contains the package's unit and widget tests.

The `example/` directory contains independent demonstration applications
and their widget tests. Platform-specific runner projects are generated
locally when needed rather than maintained in the package repository.

## Installation

Install the published package with:

```bash
flutter pub add lcd_display
```

Or add it to your application's `pubspec.yaml`:

```yaml
dependencies:
  lcd_display: ^0.1.0
```

Then run `flutter pub get`. For development from Git, the source repository
is [rbuck/lcd_display](https://github.com/rbuck/lcd_display).

## Basic usage

Import the package:

```dart
import 'package:lcd_display/lcd_display.dart';
```

Display a single numerical value:

```dart
const LcdText(
  '40',
  font: LcdFonts.flash,
  height: 110,
);
```

Create a themed LCD with independently positioned fractional prefix,
primary value, secondary adjustment, and unit:

```dart
const LcdTheme(
  data: LcdThemeData(font: LcdFonts.flash),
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

The example assumes Flutter's `widgets.dart` is also imported.

These widgets can be incorporated into an existing Flutter application.
The package does not provide an application shell or impose a particular
application theme.

## Fonts

The package provides six built-in fonts.

| Font | Preset | Characteristics |
| --- | --- | --- |
| Classic | `LcdFonts.classic` | Tall, narrow calculator-style digits with eased junctions |
| Voyager | `LcdFonts.voyager` | Closely fitted, slanted calculator digits inspired by Voyager-series displays such as the HP-15C |
| Flash | `LcdFonts.flash` | Wide photographic instrument digits inspired by displays such as Godox flashes |
| Upright | `LcdFonts.upright` | Nearly upright, narrow digits with eased junctions |
| Retro | `LcdFonts.retro` | Rounded capsule segments inspired by Space Age instrumentation |
| Countdown | `LcdFonts.countdown` | Contrasting-weight connected lettering with rounded apertures |

All six fonts are available through:

```dart
LcdFonts.all
```

The fonts are original, mathematically constructed vector geometries rather
than external font files or pixel-exact reproductions of existing displays.

### Character repertoire

All built-in fonts support:

- Numerals 0–9.
- Addition and subtraction signs.
- Decimal point and colon.
- Slash and underscore.
- Space.
- Fractional characters ½, ⅓, and ⅔.
- A subset of Latin letters.

Seven-segment letter shapes are necessarily approximate.

Countdown additionally supports A–Z, with lowercase input mapped to
uppercase forms.

Unsupported characters are rendered using a replacement glyph. Applications
can determine whether a character is explicitly supported using:

```dart
font.supports(character)
```

### Seven-segment fonts

Classic, Voyager, Flash, Upright, and Retro are constructed using
`SevenSegmentFont`.

Custom seven-segment fonts can be created by independently configuring:

- Digit width.
- Segment thickness.
- Segment junction clearance.
- Slant.
- Corner easing.
- Middle junction inset.
- Middle outer notch.
- Segment shape.
- Segment end radius.

For example:

```dart
const font = SevenSegmentFont(
  name: 'Custom',
  digitWidth: 40,
  segmentThickness: 9,
  gap: 1.25,
  slant: 0.10,
  cornerEase: 1.0,
  middleJunctionInset: 4.5,
  middleOuterNotch: 4.5,
);
```

The middle junction inset is measured from the outer vertical staff edge
before clearance and corner easing. It defaults to the corner radius.
An inset equal to half the segment thickness places the middle segment
tip at the centerline of the vertical staff.

The `middleOuterNotch` controls the vertical setback of each outer staff
edge at the middle junction. With a positive middle inset, the raw opening
is twice the notch. The outer notch is independent of the middle
junction inset.

Retro uses `LcdSegmentShape.capsule`, with `endRadius` defaulting to half
the segment thickness. End radius and segment clearance are independent.

### Countdown

Countdown is a connected, contrasting-weight display font inspired by
1960s Space Age typography.

Unlike the seven-segment fonts, its characters are constructed as complete
glyphs with shared geometric constraints and have no unenergized segments.

Its numeral geometry is based on a common rational construction grid:

| Geometric constraint | Font units |
| --- | ---: |
| Numeral body height | 72 |
| Numeral body width | 48 |
| Heavy vertical staff | 24 |
| Light vertical staff | 4 |
| Counter width | 20 |
| Counter end radius | 10 |
| Exterior corner radius | 3.5 |
| Numeric cell width | 54 |

The geometry exploits reflection, rotation, common apertures, shared
curvatures, and parallel edges.

The 2 and 5 are reflected forms, while the 6 and 9 are rotated forms.
The lower counters of the 6 and 8 share the same geometry. Selected optical
adjustments, including the raised waist of the 8, preserve the visual
balance of the numerals.

The fixed numeric cell reserves space for projecting ink without changing
the advance width between numerals.

The addition and subtraction signs share the same light stroke weight.
Decimal points and colons include side bearings for legibility.

The companion alphabet is approximate.

### Character spacing

Default intercharacter clearance is one nominal segment thickness, measured
between complete glyph cells, including any slant overhang.

Applications can override this using `letterSpacing`, expressed in font
coordinates.

Decimal punctuation uses a deliberately tighter clearance.

## Numeric readouts

`LcdReadout` combines independently positioned display fields:

- Primary numerical value.
- Fractional prefix.
- Secondary value.
- Unit of measurement.

For example, a photographic instrument might display a reciprocal shutter
speed, a fine exposure adjustment, and a unit.

The package does not interpret these fields or perform calculations with
their values.

### Reserved fields

Use `reservePrefix`, `reserveSecondary` and `reserveUnit` to retain field
positions when their contents are blank.

The secondary field defaults to 40% of the primary character height,
with a clearance of one primary segment thickness. It appears below the
primary value by default, or to its right with a shared digit baseline:

```dart
const LcdReadout(
  value: '13',
  referenceText: '88',
  secondary: '+0.3',
  secondaryPlacement: LcdSecondaryPlacement.trailing,
  reserveSecondary: true,
  unit: 'STOPS',
)
```

In trailing placement, both fields participate in fitting and the unit is
centered under the combined body by default. For a reserved trailing field,
`secondaryReferenceText` defaults to `'+8.8'`; specify a representative
string for other formats. As with the primary reference, wider values
may reduce the scale. Turning the secondary field off within the reserved
width does not move the primary field. The legacy `verticalGapInSegments`
parameter controls the gap in either direction.

Use `referenceText` to reserve space for a representative maximum-width
value. This keeps the primary digit height consistent across shorter
values. Exceptionally wide values are accommodated by reducing their scale.

For displays that switch between whole, mixed-fraction and photographic
notations, keep both references constant. A nonempty
`secondaryReferenceText` participates in fitting even when no secondary
value is displayed. Leave `reserveSecondary` false to collapse the empty
field and center the remaining content without changing the digit height:

```dart
LcdReadout(
  value: photographic ? '13' : '13⅓',
  referenceText: '88⅔',
  secondary: photographic ? '+0.3' : null,
  secondaryReferenceText: '+8.8',
  unit: 'STOPS',
)
```

Set `reserveSecondary: true` if fixed field positions are also required.
The references should accommodate the largest expected readings.

Use `valueAlignment` to control primary value alignment, including
right-aligned rolling digits. Use `unitAlignment` to position the unit
label independently within the full body region (excluding any reserved
prefix). Both alignments default to `Alignment.center`.

```dart
const LcdReadout(
  value: '125',
  referenceText: '8888',
  valueAlignment: Alignment.centerRight,
  unit: 'mm',
  unitAlignment: Alignment.centerRight,
)
```

The unit is aligned to the body region, not the current visible digits.
Changing the digit count within the reference width therefore does not move
the unit horizontally. This also applies when the secondary value is placed
to the right of the primary value.

### Fractional and decimal notation

The package supports both fractional notation and decimal presentation:

| Notation | Example |
| --- | --- |
| Integer | `125` |
| Reciprocal | `1/125` |
| Decimal | `12.5` |
| Signed decimal | `+0.3` |
| Mixed fraction | `13⅓` |

The composed fraction slash uses the scaled fractional numeral's nominal
stroke weight, rather than that of a full-size reciprocal slash.

The consuming application remains responsible for selecting the appropriate
notation and preserving the underlying numerical precision.

For example, a photographic application may present one-third of a stop
as `+0.3` while retaining the exact fractional value in its application model.

## Instrument layouts

`LcdInstrumentLayout` provides optional, reusable two-readout layouts with
mode annunciators.

The widget accepts arbitrary input and result widgets and scales a
689 × 324 reference canvas uniformly. The stock layouts use a common
box model, with these independently configurable defaults:

| Property | Reference units |
| --- | ---: |
| `margin` (each edge) | 24 |
| `horizontalGap` | 24 |
| `verticalGap` | 24 |
| `dividerClearance` (each side) | 24 |
| `dividerThickness` | 1.4 |

The exterior margin is applied once. Adjacent fields without a divider
share one gap; a divider replaces the gap with its thickness and
clearance on both sides. No extra padding is applied to stock tracks.
Fixed tracks reserve their extents first, and proportional tracks share
the remaining space using Flutter's normal flex layout. Readouts center
digits and unit labels within their allotted fields. The Classic lower
reading centers in the region remaining after the mode column.

The showcase chooses trailing secondary placement for Classic and Stacked;
the application retains control of readout placement because stock layouts
accept arbitrary widgets.

Five built-in layouts are available:

| Layout | Characteristics |
| --- | --- |
| `classic` | Result above input, with a lower mode column |
| `sideBySide` | Vertically centered mode column, input, divider, and result |
| `stacked` | Full-height mode column with stacked readings |
| `annunciatorStrip` | Horizontal mode annunciators and two numerical columns |
| `resultPriority` | Compact mode cluster, input, and larger result field |

Use `showSurface: false` when incorporating an instrument layout into an
existing faceplate or application-defined display surface.

### Application-defined layouts

The five presets are composed from `LcdRow` and `LcdColumn`.
Build custom layouts with the same primitives, using `LcdTrack.fixed`
for a fixed reference extent, `LcdTrack.flex` for a weighted share of
remaining space, and `LcdTrack.divider` for a rule between two fields.
Each row or column owns its gap, divider clearance and divider thickness.
Track padding is optional and independent of those shared gaps.

```dart
LcdCanvas(
  referenceSize: const Size(600, 280),
  children: [
    LcdSlot(
      rect: const Rect.fromLTWH(0, 0, 600, 280),
      padding: const EdgeInsets.all(20),
      child: LcdColumn(
        gap: 20,
        tracks: [
          LcdTrack.fixed(
            extent: 36,
            child: LcdAnnunciatorGroup(
              arrangement: LcdAnnunciatorArrangement.strip,
              annunciators: [
                const LcdAnnunciator('LENS'),
                LcdAnnunciator('DRAW', selected: true, onTap: onDraw),
                const LcdAnnunciator('XTNS'),
              ],
            ),
          ),
          LcdTrack.flex(
            child: const LcdRow(
              dividerClearance: 20,
              tracks: [
                LcdTrack.flex(
                  child: LcdReadout(value: '1', secondary: '+0.3', unit: 'STOPS'),
                ),
                LcdTrack.divider(),
                LcdTrack.flex(
                  child: LcdReadout(value: '75', unit: 'mm'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ],
)
```

Rows and columns need bounded space sufficient for their fixed tracks,
gaps and dividers. A divider must appear between two content tracks.
Both axes stretch each track to the available cross-axis extent, leaving
the content widget in control of its alignment. The default order is
left-to-right and top-to-bottom, suitable for fixed instrument artwork.

Existing custom layouts can still use absolute `LcdSlot` and
`LcdDivider` rectangles. Slot padding defaults to zero and is optional;
it can also be used for a single outer inset around a composed layout.

The canvas uniformly fits available space without stretching the glyphs.
Reference rectangles use the top-left origin; all coordinates, sizes and
divider thicknesses are in reference units. The entire layout has one
themed optical surface; set `showSurface: false` for an existing faceplate.
Pass the canvas normal Flutter layout constraints (not an intrinsic-size
measurement). The reference size must be finite and positive.

`LcdAnnunciatorGroup` also works independently in a bounded Flutter layout.
Its column, strip and cluster arrangements retain label order, and the
cluster supports a configurable column count. Annunciators reserve the
larger of their normal and bold text metrics so selection does not shift
neighboring fields. Applications own all selection state and callbacks.

The `selected` and `highlighted` properties are independent. Selection
shows the arrow and bold label; highlighting reverses the label ink on
an energized rectangular background without changing its reserved bounds.
For example, an instrument can retain its active-mode arrow while using
the highlighted state only during mode selection:

```dart
LcdAnnunciator(
  'DRAW',
  selected: activeMode == 'DRAW',
  highlighted: selectingMode && activeMode == 'DRAW',
  onTap: selectDraw,
)
```

Highlighting defaults to false. Its background uses the theme's
`activeColor`, its text uses `annunciatorHighlightTextColor` (the material's
light substrate color by default in material themes). Highlighting alone
does not alter selection semantics or tap behavior.

For flexible or adaptive layouts that do not need a fixed reference grid,
combine ordinary Flutter layout widgets with `LcdSurface`, `LcdText`,
`LcdReadout` and individual annunciator labels.

## Appearance and rendering

### LCD themes

`LcdTheme` and `LcdThemeData` provide shared display appearance
configuration, including:

- Font selection.
- Energized segment color.
- Unenergized segment color.
- Ghost segment color.
- Annunciator typography.
- Surface decoration.

Font selection and optical appearance are independent.

The visibility of unenergized segments is configurable. Applications can
choose between clean numerical rendering and the visible inactive
electrodes characteristic of physical LCD instruments.

Countdown is a connected-glyph font and does not have inactive segments.

### Display surfaces

`LcdSurface` provides a reusable LCD substrate and separates static
surface decoration from changing display content.

Applications may replace the default surface decoration with their own
Flutter decoration or place the display over an existing instrument
faceplate.

### Optical materials

The default display appearance is unchanged. Opt into a reflective material
with the material-based theme constructor:

```dart
final theme = LcdThemeData.material(
  material: LcdMaterial.reflective,
  font: LcdFonts.flash,
);
```

This constructor enables cached optics by default. All font, segment color,
label style and diagnostics options remain available. Set
`cacheOptics: false` for vector rendering (for example, during interactive
material tuning). The original const theme constructor still accepts
arbitrary, independently supplied decorations.

Create a custom `LcdMaterial` to independently control `grain`,
`illumination`, `edgeShadow` and `reflection` (0–1), light angle (degrees
clockwise from the right), substrate colors, border and corner radius.
Zero illumination retains the original radial gradient; positive values
use directional lighting. `LcdMaterial.flat` reproduces the original default
surface. A zero grain strength omits the image; zero shadow and reflection
omit the foreground entirely unless an inset perimeter line is enabled.
Unenergized segments remain an independent theme option.

The edge shadow follows the same light angle as illumination and glass
reflection. The strongest light-facing recess wall retains the selected
shadow strength; the adjacent walls vary with the direction of the light.
Opposite walls retain 25% of that strength as ambient shading.
The Reflective preset uses grain 0.45, illumination 0.65, edge shadow 0.65,
reflection 0.20 and a light angle of 245 degrees (upper left).

The substrate texture is a pre-generated, repeating, neutral RGBA tile,
shared through Flutter's image cache. The glass layer uses bounded gradients
rather than blurred shadows or offscreen compositing. Both decorations
are isolated from dynamic digits by the existing repaint boundaries.
GPU raster caching is engine-managed and must still be measured.

### Inset perimeter line

An optional decorative outline inside the glass is independent of the
outer `borderColor` and of the layout dividers:

```dart
final theme = LcdThemeData.material(
  material: const LcdMaterial(
    grain: .45,
    illumination: .65,
    edgeShadow: .65,
    reflection: .20,
    lightAngle: 245,
    perimeterLine: LcdPerimeterLine(
      inset: 12,
      width: 1,
      color: Color(0x66536047),
    ),
  ),
);
```

These are the default line parameters; `const LcdPerimeterLine()` enables
the same outline. Omit `perimeterLine` to keep the original appearance,
including both stock material presets. Inset measures the clearance to
the outside of the stroke; width is its thickness. Both are logical units
(or reference units inside a scaled LCD canvas). The outline follows the
rounded display geometry and is omitted on displays too small to fit it.
It is painted in the static glass layer and does not change the layout:
leave enough clearance with a surface's padding or instrument's margin.

### Optional cached optical bitmaps

For static optical parameters, the material-based theme constructor uses a
device-resolution bitmap of each complex optical layer. Applications using
the original theme constructor can select these decorations directly:

```dart
const material = LcdMaterial.reflective;
final theme = LcdThemeData(
  surface: material.cachedSubstrate,
  foreground: material.cachedForeground,
);
```

The bitmaps are generated on demand from the same material decorations.
Identical material, logical size, device pixel ratio, displayed bitmap
dimensions and image configuration share a bitmap through Flutter's
existing image cache. Inside an LCD canvas the bitmap dimensions use the
actual uniform display scale, including nested canvases; the original
logical decoration geometry and asset-resolution selection are preserved.
External transforms outside these canvases are not tracked. The grain, substrate
gradient and border form one bitmap; the edge shadow, glass reflection and
optional inset perimeter line form a second transparent bitmap above the
digits. Simple untextured substrates and reflection-only foregrounds retain
their original vector rendering. The existing `substrate` and `foreground`
getters remain available.

The original vector decoration is used while a bitmap is generated, when
generation fails, or when a layer exceeds 2048 pixels on either axis or
one million pixels in area (4 MiB of RGBA data). Flutter's image cache
manages eviction; visible painter references are released when their
configuration changes or they are disposed. A failed raster is not retried
on every paint; a new configuration or painter can request it again.
Actual engine memory can
exceed the RGBA estimate. No generated asset needs to be distributed.
During interactive tuning, prefer the vector getters until the settings
settle; the material preview does this automatically while dragging.

`LcdMaterial.rasterStats` reports cumulative image requests, builds,
completed rasterizations, failures and RGBA bytes generated, not live
cache occupancy. The performance showcase offers Vector and Bitmap
modes with otherwise identical geometry and settings.

### Custom fonts

Implement `LcdFont` to provide alternative glyph geometry.

Fonts are responsible for supplying character geometry, nominal dimensions,
and character support information independently of rendering.

`SevenSegmentFont` checks its geometry with development-time assertions.
Its digit width is limited to 28–120 font units so the proportional plus
sign fits the 72-unit cap height. Independent beveled, squared and legacy
bars must leave enough vertical length for their clearance and both tips.
Validate externally supplied dimensions before constructing a font in
release mode, where Dart assertions are disabled.

### Custom renderers

Extend `LcdRenderer` to provide custom segment rendering, including
application-defined paints, textures, and shaders.

Custom renderers can be supplied to `LcdText` and `LcdReadout`.

Renderers must include each stroke's `additionalContours` in the same
nonzero-winding path as its primary `points`. This preserves transparent
counters and connected glyph geometry without introducing seams.

## Performance

The package is designed for applications with frequently changing
numerical displays, including rotary-controlled instruments, calculators,
and timers.

Each readout measures its primary run once and passes the same run to
`LcdText.measured`. A mounted readout retains only its most recent reference
run per field, invalidated by reference text, font or clearance changes. There is no
unbounded cache of changing numeric strings. In a warmed readout with a
fixed reference and a secondary value, two text-run measurements per update
replace the previous five.

The rendering architecture separates reusable geometry from changing
display content:

- Glyph geometry is cached.
- Default renderer paths are cached.
- Static substrate decoration uses a separate repaint boundary.
- Changing a displayed value reuses previously constructed glyph geometry.

Font geometry, visual appearance, and application state are independent.

Custom renderers and surface decorations should preserve this separation
and avoid regenerating static geometry or textures during numerical
updates.

The optional optical material uses one bundled, reproducibly generated grain
texture. No external artwork, font assets, runtime shader dependencies, or
native code are required.

### Optical layers and diagnostics

`LcdSurface` accepts arbitrary Flutter content. Its substrate is already
isolated in a repaint boundary. Optionally specify a translucent
`LcdThemeData.foreground` decoration for optical effects above the content.
The foreground is a separate repaint boundary, ignores pointer events,
and is omitted when null (the default).

Inject a `LcdDiagnostics` instance through `LcdThemeData.diagnostics` to
observe Dart-side rendering work:

```dart
final diagnostics = LcdDiagnostics();
final theme = LcdThemeData(diagnostics: diagnostics);

// Read the counters after rendering a representative workload.
final totals = diagnostics.snapshot;
diagnostics.reset(); // Clears counters, not the rendering caches.
```

The counters distinguish text-run measurements, nonempty text paints,
default stroke-path cache hits and misses, and paint calls for the static
substrate and foreground layers. They neither count engine raster-cache
hits nor measure GPU performance. Diagnostics are optional and do not
notify widgets or per-frame listeners.

## Example applications

The repository includes four demonstration applications.

### Font showcase

The `font_showcase` example demonstrates:

- All six built-in fonts.
- Numeral, alphabetic, and symbol repertoires.
- Adjustable display size.
- Configurable character spacing.
- Unenergized segment visibility.

### Photographic instrument

The `godox` example demonstrates:

- Reciprocal shutter speed notation.
- Flash power notation.
- Independent fine exposure adjustment fields.
- Font selection.
- Unenergized segment visibility.
- Instrument-style LCD presentation.

The example demonstrates display functionality only. It does not control
photographic equipment or perform exposure calculations.

### Layout showcase

The `layout_showcase` example demonstrates:

- All five instrument layouts.
- An application-owned reference canvas with three readouts.
- Mode annunciator selection.
- Fractional and decimal presentation.
- Independent input and result fields.
- Representative display stress readings.

### Performance showcase

The `performance_showcase` example establishes a repeatable baseline for
future optical effects. Select a font, choose 6, 12 or 24 simultaneous
readouts, optionally enable unenergized segments, select a material effect,
and start the benchmark. The Materials screen provides a larger interactive
preview with independent optical controls.

Run on a physical device in profile mode:

```bash
make run-performance_showcase
```

The workload updates once per delivered animation tick, warms up for two
seconds, then measures ten seconds. It reports UI and raster frame-duration
50th, 95th and 99th percentiles and maxima, budget exceedances at 60/120 Hz, measurement
and paint counts, and stroke-path cache hit rate. Budget exceedances are not
actual dropped display refreshes. The complete report also appears in the
host terminal, including the material parameters:

```bash
make run-performance_showcase 2>&1 | tee lcd-benchmark.log
```

Run the Flat preset again before comparing the optical effects, since the
compact benchmark UI changes the available panel area.

For repeatable comparisons, use the same device, orientation, refresh
rate, rendering backend, font, ghost setting and number of readouts.
Allow the device to cool between runs. Static layer paint counts should
normally remain zero during the measured interval at a fixed size.

### Running the examples

Connect an Android device and run from the repository root:

```bash
make run-font_showcase
make run-godox
make run-layout_showcase
make run-performance_showcase
```

The Makefile targets generate Android platform runners when needed.

To view every stock layout and the custom layout with the approved
Reflective material and cached bitmap optics:

```bash
make run-layout_showcase MATERIAL=reflective
```

The ordinary command (or `MATERIAL=flat`) retains the original smooth
appearance. To capture screenshots, select the desired font, layout and
reading and allow the static optical layers to finish loading. For a manual
run from `example/layout_showcase`, pass
`flutter run --dart-define=LCD_MATERIAL=reflective`.

The first-party layout showcase also supports an internal Neutral Silver
palette for visual comparison, independent of the optical material:

```bash
make run-layout_showcase MATERIAL=reflective PALETTE=silver
```

Green remains the default. This is a showcase option, not a new public
palette API.

See the [example index](example/README.md) for a minimal usage example
and links to all four applications.

Alternatively, generate the platform runner manually. For example:

```bash
cd example/font_showcase
flutter create --platforms=android .
flutter pub get
flutter run
```

The examples use local path dependencies on the LCD package.

Example application source and configuration are maintained in the
repository. Generated platform projects do not need to be committed.

## Package responsibilities

The package is responsible for LCD typography and presentation:

- Font geometry and character repertoires.
- Glyph measurement and character spacing.
- Segment rendering.
- Energized and unenergized segment presentation.
- Numeric field arrangement.
- Mode annunciator presentation.
- Instrument display layouts.
- Display theming and surface decoration.
- Geometry and rendering-path caching.
- Accessible display semantics.

The consuming application is responsible for the meaning of displayed
information:

- Numerical calculations.
- Measurement units and conversions.
- Precision, rounding, and formatting policies.
- Instrument operating modes.
- Application state and persistence.
- Interaction with rotary controls or other input devices.
- User preferences.

This separation allows the package to be reused across different
applications without introducing domain-specific calculations or behavior.

## Development and testing

Run the package tests from the repository root:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

The repository also provides Makefile targets for development and
verification:

```bash
make help
make verify
```

The checks cover:

- Glyph geometry and coordinate bounds.
- Built-in font parameters and preset names.
- Supported characters and replacement glyphs.
- Segment activation masks.
- Character spacing.
- Geometric relationships between numerals.
- Counter transparency and connected glyph rendering.
- Arithmetic sign consistency.
- Glyph caching.
- Instrument layouts.
- Mode callbacks.
- Reserved field stability.
- Semantic labels.
- Custom renderer integration.
- Example application smoke tests.

Run individual example tests from their respective directories:

```bash
cd example/font_showcase
flutter test
flutter analyze
```

Before publishing a new release, commit and push the release sources so the
public repository's pubspec matches the package. From a clean working tree:

```bash
make verify
dart pub publish --dry-run
```

If Pana is installed, run `pana .` to review the publication score. Add
actual screenshot paths to the pubspec's `screenshots` field when preparing
release images; keep those files small because they are distributed with
the package.

## Dependencies

The LCD package depends only on the Flutter SDK and does not require
Material or Cupertino application components.

The demonstration applications use `material_ui`. This dependency is
limited to the examples and is not required by applications consuming
the LCD library.

Dependencies are declared in the appropriate `pubspec.yaml` files.

To inspect dependency updates:

```bash
flutter pub outdated
```

To update dependencies within the existing version constraints:

```bash
flutter pub upgrade
```

Review dependency and lockfile changes before committing them.

## Contributing

Bug reports, suggestions, and improvements are welcome.

Please include:

- Flutter and Dart SDK versions.
- Target operating system and device.
- A description of the observed behavior.
- Steps to reproduce the issue.
- Expected and actual results.
- Screenshots where relevant.
- A minimal reproduction where possible.

For rendering performance issues, include profile-mode measurements
where available.

## License

See [LICENSE](LICENSE) for the terms governing use and distribution
of this project.

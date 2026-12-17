# LCD display examples

All examples use the public `lcd_display` API. The package provides the
display widgets and optics; applications supply their own values and state.

## Quick start

Wrap a readout in an LCD theme and surface. This example shows a reflective
photographic readout, with independent reciprocal prefix and fine value:

```dart
import 'package:flutter/widgets.dart';
import 'package:lcd_display/lcd_display.dart';

void main() {
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: LcdTheme(
          data: LcdThemeData.material(
            material: LcdMaterial.reflective,
            font: LcdFonts.flash,
          ),
          child: const LcdSurface(
            padding: EdgeInsets.all(16),
            child: SizedBox(
              width: 300,
              height: 180,
              child: LcdReadout(
                prefix: '1/',
                value: '125',
                referenceText: '888',
                secondary: '+0.3',
                unit: 's',
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
```

## Standalone demonstration applications

The repository includes four Flutter applications with local path
dependencies. Connect an Android device and run from the repository root.

| Example | Purpose | Command |
| --- | --- | --- |
| [Font showcase](font_showcase/) | All six fonts and their supported symbols | `make run-font_showcase` |
| [Photographic readout](godox/) | Reciprocal prefixes and fine adjustments | `make run-godox` |
| [Layout showcase](layout_showcase/) | Five stock layouts and a custom composed layout | `make run-layout_showcase` |
| [Performance showcase](performance_showcase/) | Profile-mode optical and text-rendering benchmarks | `make run-performance_showcase` |

For the layout showcase with all approved optical effects enabled, run:

```sh
make run-layout_showcase MATERIAL=reflective
```

This uses the built-in Reflective material and cached bitmap optics; the
ordinary command retains the smooth default appearance. The same option can
be passed directly to Flutter from `example/layout_showcase`:

```sh
flutter run --dart-define=LCD_MATERIAL=reflective
```

The Makefile generates Android hosts as needed. See each example's README
for manual setup and further details.

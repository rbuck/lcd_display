# LCD display — layout_showcase

From the package root, run `make run-layout_showcase` with an Android device connected.

To preview all layouts with the cached Reflective material (grain,
directional illumination and edge shadow, and glass reflection):

```sh
make run-layout_showcase MATERIAL=reflective
```

The default is `MATERIAL=flat`, which retains the original smooth display.
The material applies to all stock layouts and the custom layout without
changing the font, readout geometry, or controls. For screenshots, choose
a layout and reading, then wait for the optical cache to finish warming.

For the first-party Neutral Silver palette preview, independently select
the palette and optical material:

```sh
make run-layout_showcase PALETTE=silver MATERIAL=flat
make run-layout_showcase PALETTE=silver MATERIAL=reflective
```

The default is `PALETTE=green`. Palette selection is a showcase option,
not a public library API. For a manual run, add
`--dart-define=LCD_PALETTE=silver`.

Use **Highlight selected mode** to compare the active arrow alone with the
same arrow and a reverse-ink label background. The mode remains selectable
by tapping the labels in either state.

Or from this directory:

```sh
flutter create --platforms android --project-name lcd_display_layout_showcase_example .
flutter run
# Reflective alternative:
flutter run --dart-define=LCD_MATERIAL=reflective
```

The Android project is generated locally; the example Dart source is tracked.

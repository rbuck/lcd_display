# Changelog

## Unreleased

- Centralize default LCD colors in an internal palette shared by materials,
  themes and first-party showcases without expanding the public API.
- Add an internal Neutral Silver palette with an opt-in layout showcase
  preview; retain the original green defaults.
- Add independent annunciator highlighting with reversed label ink and stable
  label geometry, separate from the selected-mode arrow.
- Add optional inset LCD perimeter outlines with configurable inset, width
  and color, integrated with the static optical bitmap cache.
- Add showcase controls and regression tests for both appearance options.

## 0.2.0

- Add independent unit-label alignment to numeric readouts with
  `LcdReadout.unitAlignment`, preserving centered labels by default.

## 0.1.0

Initial public release.

- Six original vector LCD fonts: Classic, Voyager, Flash, Upright, Retro and
  Countdown, with custom font and renderer support.
- Numeric readouts with prefixes, units, mixed fractions, secondary values
  and independently reserved fields and reference widths for stable sizing.
- Five stock instrument layouts, selectable annunciators, and composable
  rows, columns, weighted tracks, dividers and reference-coordinate slots.
- Configurable reflective materials with deterministic grain, directional
  illumination, recessed edge shadows and glass reflection.
- Cached glyph geometry and rendering paths, independent repaint boundaries,
  and device-resolution optical bitmap caching with vector fallback.
- Configurable unenergized segments, theme colors and accessible semantic
  labels.
- Four standalone examples for fonts, photographic readouts, instrument
  layouts and performance profiling; documented Reflective showcase option.
- Unit and widget tests for geometry, fitting, layout, optical cache
  lifecycle, semantics, rendering counters and example applications.

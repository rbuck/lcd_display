# Changelog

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

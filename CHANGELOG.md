# Changelog

## Unreleased

- Compose instrument presets and custom screens from bounded rows, columns,
  fixed and proportional tracks, with parent-owned gaps and dividers.
- Make outer margins, horizontal and vertical gaps, divider clearance
  and divider thickness independent; add optional slot and track padding.

- Keep readout digit height stable when switching notation or hiding a
  secondary value, independently of empty-field position reservation.
- Use uniform 24-unit exterior margins for all stock layouts.

- Add trailing secondary readout placement with baseline alignment and
  independently reserved reference widths.
- Derive stock layout rectangles from shared margins, gutters and proportions.
- Match fraction slash stroke weight to the smaller numerals, retaining
  ordinary reciprocal slash geometry.

- Add composable reference-coordinate LCD canvases, slots, separators and
  annunciator groups; retain the five stock instrument arrangements.
- Rasterize cached optics at the effective display scale, including nested
  LCD canvases.
- Reuse measured primary text and cache one stable reference run per readout.
- Reserve unit-label height and stabilize annunciator metrics on selection.
- Demonstrate an application-defined three-readout layout.

- Add a material-based theme constructor with cached optics by default.
- Validate custom independent-bar geometry and the maximum digit width.
- Document public API contracts and optical cache ownership, and cover
  density changes, material changes, disposal and generation failure.

- Set the default LCD light angle to 245 degrees.
- Add opt-in device-resolution optical bitmap caching and vector/bitmap
  benchmark comparison, retaining the original vector rendering path.

- Coordinate recessed edge shadows with the light direction while retaining
  ambient perimeter shading, and tune the Reflective material preset.

- Add optional reflective LCD materials with deterministic grain, directional
  illumination, perimeter shadow and glass reflection.
- Add independent optical benchmarks, interactive material preview, compact
  results, and full console reports with p50/p95/p99/max frame timings.

- Add optional foreground optics, isolated from display content.
- Add opt-in rendering counters and a profile-mode performance showcase.
- Preserve the four approved Classic, Voyager, Flash and Upright geometries.
- Add Retro capsule geometry and fixed-grid Countdown connected lettering.
- Rename the instrument, architectural and odyssey preset identifiers to
  flash, upright and retro respectively.
- Retire the Contemporary preset; custom independent-bar shapes remain.
- Add cached multi-contour stroke rendering and font geometry coverage.

## 0.1.0

- Original four-preset seven-segment font collection and custom font API.
- Configurable glyph renderer, optical theme and static LCD substrate.
- Segmented text and independently reserved photographic readout fields.
- Five calibrated wide-display layouts.
- Android-generateable photographic, font and layout examples.

/// Cumulative, opt-in counters for LCD measurement and paint work.
///
/// Counters describe Dart-side work, not engine raster-cache hits or frame
/// times. A diagnostics instance can be shared by several displays.
class LcdDiagnostics {
  /// Creates a fresh set of independent counters.
  LcdDiagnostics();

  int _runMeasurements = 0;
  int _textPaints = 0;
  int _pathHits = 0;
  int _pathMisses = 0;
  int _substratePaints = 0;
  int _foregroundPaints = 0;

  /// Returns an immutable snapshot without notifying or rebuilding widgets.
  LcdDiagnosticsSnapshot get snapshot => (
    runMeasurements: _runMeasurements,
    textPaints: _textPaints,
    pathHits: _pathHits,
    pathMisses: _pathMisses,
    substratePaints: _substratePaints,
    foregroundPaints: _foregroundPaints,
  );

  /// Starts a new measurement interval without clearing any rendering caches.
  void reset() {
    _runMeasurements = 0;
    _textPaints = 0;
    _pathHits = 0;
    _pathMisses = 0;
    _substratePaints = 0;
    _foregroundPaints = 0;
  }

  /// Records construction of a measured text run.
  void recordRunMeasurement() {
    _runMeasurements++;
  }

  /// Records a nonempty fitted text paint, including custom renderers.
  void recordTextPaint() {
    _textPaints++;
  }

  /// Records a lookup in the default renderer's stroke-path cache.
  void recordPathLookup({required bool hit}) {
    if (hit) {
      _pathHits++;
    } else {
      _pathMisses++;
    }
  }

  /// Records painting of a static layer's display list.
  void recordSurfacePaint({required bool foreground}) {
    if (foreground) {
      _foregroundPaints++;
    } else {
      _substratePaints++;
    }
  }
}

/// Immutable measurement totals for one diagnostics interval.
///
/// Path lookups count only visible strokes in the default renderer.
/// Surface paints count Dart paint invocations, not GPU rasterizations.
typedef LcdDiagnosticsSnapshot = ({
  int runMeasurements,
  int textPaints,
  int pathHits,
  int pathMisses,
  int substratePaints,
  int foregroundPaints,
});

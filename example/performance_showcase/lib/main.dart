import 'dart:async';
import 'dart:ui' show FramePhase;

import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter/scheduler.dart';
import 'package:lcd_display/lcd_display.dart';
// First-party showcase: share the internal palette without exporting it.
// ignore: implementation_imports
import 'package:lcd_display/src/lcd_palette.dart';
import 'package:material_ui/material_ui.dart';

import 'material_preview.dart';

const _materials = <String, LcdMaterial>{
  'Flat': LcdMaterial.flat,
  'Grain': LcdMaterial(grain: .45),
  'Lighting': LcdMaterial(illumination: .65),
  'Edge shadow': LcdMaterial(edgeShadow: .65),
  'Glass': LcdMaterial(reflection: .20),
  'Reflective': LcdMaterial.reflective,
};

/// Starts the LCD performance baseline application.
void main() => runApp(const PerformanceShowcaseApp());

/// Runs a repeatable workload against the normal LCD widget API.
class PerformanceShowcaseApp extends StatelessWidget {
  /// Creates the performance showcase.
  const PerformanceShowcaseApp({super.key});

  /// Creates the application shell.
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LCD performance',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(),
    home: const _Benchmark(),
  );
}

/// Displays a configurable, frame-driven LCD workload.
class _Benchmark extends StatefulWidget {
  /// Creates the benchmark screen.
  const _Benchmark();

  /// Creates the benchmark state.
  @override
  State<_Benchmark> createState() => _BenchmarkState();
}

/// Owns the ticker, sample interval, and timing callback.
class _BenchmarkState extends State<_Benchmark>
    with SingleTickerProviderStateMixin {
  static const _warmup = Duration(seconds: 2);
  static const _sample = Duration(seconds: 10);

  final _diagnostics = LcdDiagnostics();
  final _value = ValueNotifier<int>(0);
  final _timings = <FrameTiming>[];
  late final Ticker _ticker;
  Timer? _drain;
  int? _startMicros;
  int? _endMicros;
  int _updates = 0;
  int _fontIndex = LcdFonts.all.indexOf(LcdFonts.flash);
  int _count = 6;
  bool _ghosts = false;
  bool _cachedOptics = false;
  var _rasterStart = LcdMaterial.rasterStats;
  String _material = 'Flat';
  bool _running = false;
  String? _result;

  /// Registers timing collection once for the lifetime of the showcase.
  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    SchedulerBinding.instance.addTimingsCallback(_collect);
  }

  /// Collects only frames whose start lies inside the sample interval.
  void _collect(List<FrameTiming> timings) {
    final start = _startMicros;
    if (start == null) return;
    for (final timing in timings) {
      final vsync = timing.timestampInMicroseconds(FramePhase.vsyncStart);
      if (vsync >= start && (_endMicros == null || vsync < _endMicros!)) {
        _timings.add(timing);
      }
    }
  }

  /// Runs two seconds of warm-up followed by ten seconds of measurement.
  void _start() {
    setState(() {
      _running = true;
      _result = null;
      _timings.clear();
      _startMicros = null;
      _endMicros = null;
      _updates = 0;
    });
    _value.value = 0;
    _ticker.start();
  }

  /// Updates every readout once per delivered animation tick.
  void _tick(Duration elapsed) {
    if (_startMicros == null && elapsed >= _warmup) {
      _diagnostics.reset();
      _rasterStart = LcdMaterial.rasterStats;
      final binding = SchedulerBinding.instance;
      _startMicros = binding.currentSystemFrameTimeStamp.inMicroseconds;
    }
    if (elapsed >= _warmup + _sample) {
      _finish();
      return;
    }
    if (_startMicros != null) _updates++;
    _value.value++;
  }

  /// Stops the workload and allows batched engine timing reports to arrive.
  void _finish() {
    final binding = SchedulerBinding.instance;
    _endMicros = binding.currentSystemFrameTimeStamp.inMicroseconds;
    _ticker.stop();
    final counters = _diagnostics.snapshot;
    final updates = _updates;
    final rasterEnd = LcdMaterial.rasterStats;
    // Profile-mode callbacks are batched; do not discard the final batch.
    _drain = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      final report = _report(counters, updates, rasterEnd);
      _startMicros = null;
      _endMicros = null;
      setState(() {
        _running = false;
        _result = report
            .split('\n')
            .where(
              (line) =>
                  !line.startsWith('===') &&
                  !line.startsWith('Grain:') &&
                  !line.startsWith('Optical cache totals:') &&
                  !line.startsWith('Optical cache sample:'),
            )
            .join('\n');
      });
      debugPrintSynchronously(report);
    });
  }

  /// Returns a compact report using the measured UI and raster durations.
  String _report(
    LcdDiagnosticsSnapshot counters,
    int updates,
    ({int requests, int builds, int completed, int failures, int bytes})
    rasterEnd,
  ) {
    final hits = counters.pathHits;
    final misses = counters.pathMisses;
    final hitRate = hits + misses == 0
        ? 'n/a'
        : '${(100 * hits / (hits + misses)).toStringAsFixed(1)}%';
    final lines = <String>[
      '========== LCD PERFORMANCE ==========',
      '${LcdFonts.all[_fontIndex].name} · $_count readouts · ghosts $_ghosts',
      'Material: $_material; optics: ${_cachedOptics ? 'Bitmap' : 'Vector'}',
      'Optical cache totals: requests ${rasterEnd.requests}; '
          'builds ${rasterEnd.builds}; completed ${rasterEnd.completed}; '
          'failures ${rasterEnd.failures}; generated bytes ${rasterEnd.bytes}',
      'Optical cache sample: '
          'requests ${rasterEnd.requests - _rasterStart.requests}; '
          'builds ${rasterEnd.builds - _rasterStart.builds}; '
          'completed ${rasterEnd.completed - _rasterStart.completed}; '
          'failures ${rasterEnd.failures - _rasterStart.failures}',
      'Grain: ${_materials[_material]!.grain}; '
          'illumination: ${_materials[_material]!.illumination}; '
          'edge: ${_materials[_material]!.edgeShadow}; '
          'reflection: ${_materials[_material]!.reflection}; '
          'angle: ${_materials[_material]!.lightAngle}',
      'Updates: $updates; engine timings: ${_timings.length}',
      'Measurements: ${counters.runMeasurements}',
      'Text paints: ${counters.textPaints}',
      'Path cache: $hits hits, $misses misses ($hitRate)',
      'Substrate paints: ${counters.substratePaints}',
      'Foreground paints: ${counters.foregroundPaints}',
    ];
    if (_timings.isEmpty) {
      lines.add('No engine timings received; use flutter run --profile.');
    } else {
      final builds = [
        for (final timing in _timings) timing.buildDuration.inMicroseconds,
      ]..sort();
      final rasters = [
        for (final timing in _timings) timing.rasterDuration.inMicroseconds,
      ]..sort();

      // Summarizes a sorted list of frame durations without rounding the input.
      String summary(List<int> sorted) {
        String percentile(double p) {
          final index = (sorted.length * p).ceil() - 1;
          return (sorted[index] / 1000).toStringAsFixed(2);
        }

        return 'p50 ${percentile(.5)}; p95 ${percentile(.95)}; '
            'p99 ${percentile(.99)}; max ${percentile(1)} ms';
      }

      // Counts budget exceedances, not physical display refresh misses.
      int overBudget(int hz) {
        final budget = 1000000 / hz;
        var count = 0;
        for (final timing in _timings) {
          if (timing.buildDuration.inMicroseconds > budget ||
              timing.rasterDuration.inMicroseconds > budget) {
            count++;
          }
        }
        return count;
      }

      lines.addAll([
        'UI: ${summary(builds)}',
        'Raster: ${summary(rasters)}',
        'Over 60 Hz budget: ${overBudget(60)}',
        'Over 120 Hz budget: ${overBudget(120)}',
      ]);
    }
    lines.add('=====================================');
    return lines.join('\n');
  }

  /// Unregisters callbacks and releases all owned objects.
  @override
  void dispose() {
    _drain?.cancel();
    _ticker.dispose();
    SchedulerBinding.instance.removeTimingsCallback(_collect);
    _value.dispose();
    super.dispose();
  }

  /// Builds the controls once per configuration or completed sample.
  @override
  Widget build(BuildContext context) {
    final material = _materials[_material]!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('LCD performance'),
        actions: [
          TextButton(
            onPressed: _running
                ? null
                : () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (context) => const MaterialPreview(),
                    ),
                  ),
            child: const Text('Materials'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<int>(
                      value: _fontIndex,
                      isExpanded: true,
                      items: [
                        for (var i = 0; i < LcdFonts.all.length; i++)
                          DropdownMenuItem(
                            value: i,
                            child: Text(LcdFonts.all[i].name),
                          ),
                      ],
                      onChanged: _running
                          ? null
                          : (index) => setState(() => _fontIndex = index!),
                    ),
                  ),
                  const SizedBox(width: 10),
                  DropdownButton<int>(
                    value: _count,
                    items: [
                      for (final count in [6, 12, 24])
                        DropdownMenuItem(
                          value: count,
                          child: Text('$count readouts'),
                        ),
                    ],
                    onChanged: _running
                        ? null
                        : (count) => setState(() => _count = count!),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      value: _material,
                      isExpanded: true,
                      items: [
                        for (final name in _materials.keys)
                          DropdownMenuItem(value: name, child: Text(name)),
                      ],
                      onChanged: _running
                          ? null
                          : (name) => setState(() => _material = name!),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text('Ghosts'),
                  Switch(
                    value: _ghosts,
                    onChanged: _running
                        ? null
                        : (value) => setState(() => _ghosts = value),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  DropdownButton<bool>(
                    value: _cachedOptics,
                    items: const [
                      DropdownMenuItem(value: false, child: Text('Vector')),
                      DropdownMenuItem(value: true, child: Text('Bitmap')),
                    ],
                    onChanged: _running
                        ? null
                        : (value) => setState(() => _cachedOptics = value!),
                  ),
                  FilledButton(
                    onPressed: _running ? null : _start,
                    child: Text(_running ? 'Measuring…' : 'Start benchmark'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Expanded(
                child: LcdTheme(
                  data: LcdThemeData(
                    font: LcdFonts.all[_fontIndex],
                    surface: _cachedOptics
                        ? material.cachedSubstrate
                        : material.substrate,
                    foreground: _cachedOptics
                        ? material.cachedForeground
                        : material.foreground,
                    ghostColor: _ghosts
                        ? LcdPalette.ghostSegment
                        : LcdPalette.transparent,
                    diagnostics: _diagnostics,
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _value,
                    builder: (context, tick, child) =>
                        _Readouts(count: _count, tick: tick),
                  ),
                ),
              ),
              // Reserve the same report space before, during and after a run,
              // so presenting results does not resize the measured readouts.
              SizedBox(
                height: 160,
                width: double.infinity,
                child: SingleChildScrollView(
                  child: SelectableText(
                    _result ?? 'Full benchmark results appear in the console.',
                    style: const TextStyle(fontSize: 11, height: 1.1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Displays every readout simultaneously, with a fixed layout and cell count.
class _Readouts extends StatelessWidget {
  /// Creates the complete grid of live values.
  const _Readouts({required this.count, required this.tick});

  /// Number of simultaneously visible LCDs.
  final int count;

  /// Current update index.
  final int tick;

  /// Builds one cell with a deterministic six-digit reading and adjustment.
  Widget _cell(int index) {
    final number = (tick * 137 + index * 7919) % 1000000;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: LcdSurface(
        padding: const EdgeInsets.all(4),
        child: LcdReadout(
          value: number.toString().padLeft(6, '0'),
          referenceText: '888888',
          secondary: '+0.${(tick + index) % 10}',
          reserveSecondary: true,
        ),
      ),
    );
  }

  /// Builds a bounded grid without scroll virtualization or animated layout.
  @override
  Widget build(BuildContext context) {
    final columns = MediaQuery.orientationOf(context) == Orientation.landscape
        ? 3
        : 2;
    return Column(
      children: [
        for (var row = 0; row < count ~/ columns; row++)
          Expanded(
            child: Row(
              children: [
                for (var col = 0; col < columns; col++)
                  Expanded(child: _cell(row * columns + col)),
              ],
            ),
          ),
      ],
    );
  }
}

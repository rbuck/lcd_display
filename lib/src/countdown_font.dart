part of 'lcd_font.dart';

/// Connected, contrasting-weight display lettering on a rational grid.
///
/// The 48-unit body has a six-unit right reserve for projecting ink, so
/// numeric advances stay constant even when a digit has a spur. Narrow
/// punctuation uses its own cell.
@immutable
class CountdownFont extends LcdFont {
  /// Creates the fixed-grid Countdown font.
  const CountdownFont();

  /// Nominal cap height.
  @override
  double get height => _h;

  /// Human-readable showcase name.
  @override
  String get name => 'Countdown';

  /// Light staff width and default interdigit clearance.
  @override
  double get segmentThickness => _light;

  /// Standard width of the numeral body before projecting ink.
  static const double bodyWidth = 48;

  /// Fixed numeric cell width, including the spur reserve.
  static const double cellWidth = bodyWidth + 6;

  static const double _h = 72;
  static const double _light = 4;
  static const double _heavy = bodyWidth / 2;
  static const double _ovalWidth = bodyWidth - _heavy - _light;
  static const double _ovalRadius = _ovalWidth / 2;
  static const double _outer = 3.5;
  static const double _inner = _light;
  static const double _base = _h - _light;
  static const double _mediumTop = _base - 34;
  static const double _openBottom = 29.5;
  static const double _eightWaist = 33.5;
  static const double _eightTopBottom = _eightWaist - .5;
  static const double _eightLowerTop = _eightWaist + .5;
  static const double _symbolWidth = 24;
  static const _slashStart = Offset(_light / 2, _h - _light / 2);
  static const _slashEnd = Offset(_symbolWidth - _light / 2, _light / 2);
  static const double _w = bodyWidth;
  static const _symbols = '0123456789+-.−/: _½⅓⅔?';
  static final _glyphs = <String, LcdGlyph>{};

  /// Reports support for the numeric, punctuation and companion letter set.
  @override
  bool supports(String character) =>
      character.length == 1 &&
      (_symbols.contains(character) ||
          _letters.containsKey(character.toUpperCase()));

  /// Returns immutable geometry; identical requests reuse the same glyph.
  @override
  LcdGlyph glyphFor(String character) {
    final key = supports(character) ? character.toUpperCase() : '?';
    final cached = _glyphs[key];
    if (cached != null) return cached;
    final glyph = _build(key);
    _glyphs[key] = glyph;
    return glyph;
  }

  /// Groups an exterior and any additional positive or negative contours.
  static LcdGlyph _ink(
    double width,
    List<Offset> exterior, [
    List<List<Offset>> contours = const [],
  ]) => LcdGlyph(
    width: width,
    strokes: [
      LcdStroke(points: exterior, additionalContours: contours, active: true),
    ],
  );

  /// A counter uses the common oval width, radius and light wall.
  static List<Offset> _counter(double left, double top, double bottom) =>
      _roundedRectangle(
        left,
        top,
        left + _ovalWidth,
        bottom,
        _ovalRadius,
      ).reversed.toList();

  /// Rotates the entire outline around the center of its body.
  static List<Offset> _rotate(List<Offset> points) =>
      points.map((p) => Offset(_w - p.dx, _h - p.dy)).toList();

  /// Reflects an outline top-to-bottom, preserving winding.
  static List<Offset> _reflect(List<Offset> points) =>
      points.reversed.map((p) => Offset(p.dx, _h - p.dy)).toList();

  /// Makes the upper right opening shared by the 5 and 6.
  static List<Offset> _upperOpening(double flat) => [
    Offset(_w, flat),
    Offset(_heavy, flat),
    const Offset(_heavy, _light),
    const Offset(_light, _light),
    const Offset(_light, _openBottom),
    const Offset(_w, _openBottom),
  ];

  /// Left-facing aperture profile, traversed upwards around the ink.
  /// A bottom opening and a top opening are reflections of one primitive.
  static List<Offset> _leftOpening(
    double top,
    double bottom,
    double hook, {
    bool opensAbove = true,
  }) {
    final points = [
      Offset(0, hook),
      Offset(_light, hook),
      Offset(_light, bottom),
      Offset(_heavy, bottom),
      Offset(_heavy, top),
      Offset(0, top),
    ];
    if (opensAbove) return points;
    return _leftOpening(
      top,
      bottom,
      top + bottom - hook,
    ).reversed.map((p) => Offset(p.dx, top + bottom - p.dy)).toList();
  }

  /// Rounds a polygon with angle-aware circular fillets.
  ///
  /// Adjacent corners share an edge-length budget, so two capsule caps can
  /// meet exactly while a smaller neighbouring fillet leaves its straight run.
  static List<Offset> _outline(
    List<Offset> vertices, {
    Map<Offset, double> radii = const {},
    double width = _w,
  }) {
    final n = vertices.length;
    final turns = <double>[];
    final trims = <double>[];
    for (var i = 0; i < n; i++) {
      final p = vertices[i];
      final incoming = p - vertices[(i + n - 1) % n];
      final outgoing = vertices[(i + 1) % n] - p;
      final angle = math.atan2(
        incoming.dx * outgoing.dy - incoming.dy * outgoing.dx,
        incoming.dx * outgoing.dx + incoming.dy * outgoing.dy,
      );
      turns.add(angle);
      final outside = p.dx == 0 || p.dx == width || p.dy == 0 || p.dy == _h;
      final r = radii[p] ?? (outside ? _outer : _ovalRadius);
      trims.add(r * math.tan(angle.abs() / 2));
    }
    // Allocate each edge proportionally when its corners overlap.
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final length = (vertices[j] - vertices[i]).distance;
      final sum = trims[i] + trims[j];
      if (sum > length && sum > 0) {
        final factor = length / sum;
        trims[i] *= factor;
        trims[j] *= factor;
      }
    }
    final points = <Offset>[];
    for (var i = 0; i < n; i++) {
      final p = vertices[i];
      final trim = trims[i];
      final angle = turns[i];
      if (trim < 1e-9 || angle.abs() < 1e-9) {
        points.add(p);
        continue;
      }
      final incoming = p - vertices[(i + n - 1) % n];
      final outgoing = vertices[(i + 1) % n] - p;
      final u = incoming / incoming.distance;
      final v = outgoing / outgoing.distance;
      final radius = trim / math.tan(angle.abs() / 2);
      final entry = p - u * trim;
      final exit = p + v * trim;
      final center = entry + Offset(-u.dy, u.dx) * (radius * angle.sign);
      final start = math.atan2(entry.dy - center.dy, entry.dx - center.dx);
      points.addAll(_arc(center, radius, start, angle));
      points[points.length - 1] = exit;
    }
    return points;
  }

  /// Samples a circular arc with exact angular endpoints.
  static List<Offset> _arc(
    Offset center,
    double radius,
    double start,
    double sweep,
  ) => [
    for (var i = 0; i <= 24; i++)
      center + Offset.fromDirection(start + sweep * i / 24, radius),
  ];

  /// Joins a clockwise pair of side detours to the rectangular exterior.
  static List<Offset> _waisted(
    List<Offset> box,
    List<Offset> right, [
    List<Offset> left = const [],
  ]) => [
    for (var i = 0; i < box.length; i++) ...[
      box[i],
      if (box[i].dx.abs() < 1e-8 &&
          box[(i + 1) % box.length].dx.abs() < 1e-8 &&
          left.isNotEmpty &&
          box[i].dy >= left.first.dy &&
          box[(i + 1) % box.length].dy <= left.last.dy)
        ...left,
      if ((box[i].dx - _w).abs() < 1e-8 &&
          (box[(i + 1) % box.length].dx - _w).abs() < 1e-8 &&
          box[i].dy <= right.first.dy &&
          box[(i + 1) % box.length].dy >= right.last.dy)
        ...right,
    ],
  ];

  /// The right shoulder of 8 follows the counter's concentric outer arc.
  static List<Offset> _eightShoulder() {
    const r = _ovalRadius + _light;
    const center = Offset(_w - r, _eightTopBottom - _ovalRadius);
    const dy = _eightWaist - (_eightTopBottom - _ovalRadius);
    final angle = math.asin(dy / r);
    final tip = Offset(center.dx + math.sqrt(r * r - dy * dy), _eightWaist);
    final depth = _w - tip.dx;
    final small = Offset(tip.dx, _eightWaist + depth);
    return [
      ..._arc(center, r, 0, angle).take(24),
      tip,
      ..._arc(small, depth, -math.pi / 2, math.pi / 2).skip(1),
    ];
  }

  /// Two equal quarter circles form the 3's symmetric cusp.
  static List<Offset> _threeShoulder(double waist) {
    const depth = _light;
    return [
      ..._arc(Offset(_w - depth, waist - depth), depth, 0, math.pi / 2),
      ..._arc(
        Offset(_w - depth, waist + depth),
        depth,
        -math.pi / 2,
        math.pi / 2,
      ).skip(1),
    ];
  }

  /// The 7 has two parallel diagonal edges at constant normal thickness.
  static List<Offset> _seven() {
    const slope = 1 / 3;
    final normal = math.sqrt(1 + slope * slope);
    const center = Offset(_light + _ovalRadius, _light + _ovalRadius);
    final left = center.dx + slope * center.dy + _ovalRadius * normal;
    final right = left + _heavy * normal;
    final angle = math.atan(slope);
    final oval = _arc(center, _ovalRadius, angle, -math.pi - angle);
    return _outline(
      [
        Offset.zero,
        const Offset(_w, 0),
        Offset(_w, (right - _w) / slope),
        Offset(right - slope * _h, _h),
        Offset(left - slope * _h, _h),
        ...oval,
        const Offset(_light, 27),
        const Offset(0, 27),
      ],
      radii: {
        for (final p in oval) p: 0,
        const Offset(_light, 27): _light / 2,
        const Offset(0, 27): _light / 2,
      },
    );
  }

  /// Constructs every numeral from the shared body and aperture constraints.
  static LcdGlyph _digit(String digit) {
    final box = _roundedRectangle(0, 0, _w, _h, _outer);
    const roof = [Offset.zero, Offset(_w, 0)];
    const floor = [Offset(_w, _h), Offset(0, _h)];

    // Only the open-face shelf and the lower closure distinguish 5 from 6.
    List<Offset> fiveOrSix(bool closed) {
      final flat = closed ? 25.0 : 22.5;
      return _outline(
        [
          ...roof,
          ..._upperOpening(flat),
          ...floor,
          if (!closed) ..._leftOpening(_mediumTop, _base, 46),
        ],
        radii: {
          Offset(_heavy, flat): 2.5,
          if (!closed) const Offset(_light, 46): _light / 2,
          if (!closed) const Offset(0, 46): _light / 2,
        },
      );
    }

    const threeTop = 30.5;
    const threeLower = 34.5;
    const waist = (threeTop + threeLower) / 2;
    final (exterior, holes) = switch (digit) {
      '0' => (box, [_counter(_heavy, _light, _base)]),
      '1' => (
        _outline(
          [
            const Offset(4, 0),
            const Offset(36, 0),
            const Offset(36, _h),
            const Offset(12, _h),
            const Offset(12, 5.5),
            const Offset(4, 5.5),
          ],
          radii: {
            const Offset(4, 0): 2.75,
            const Offset(4, 5.5): 2.75,
            const Offset(12, 5.5): _inner,
          },
        ),
        <List<Offset>>[],
      ),
      '2' => (_reflect(fiveOrSix(false)), <List<Offset>>[]),
      '3' => (
        _waisted(
          _outline(
            [
              ...roof,
              ...floor,
              ..._leftOpening(threeLower, _base, 43).take(5),
              const Offset(6.5, threeLower),
              const Offset(6.5, threeTop),
              ..._leftOpening(
                _light,
                threeTop,
                22.5,
                opensAbove: false,
              ).skip(1),
            ],
            radii: {
              const Offset(0, 43): 2,
              const Offset(_light, 43): 2,
              const Offset(0, 22.5): 2,
              const Offset(_light, 22.5): 2,
              const Offset(6.5, threeLower): 2,
              const Offset(6.5, threeTop): 2,
            },
          ),
          _threeShoulder(waist),
        ),
        <List<Offset>>[],
      ),
      '4' => (
        _outline(
          [
            ...roof,
            const Offset(_w, 50),
            const Offset(cellWidth, 50),
            const Offset(cellWidth, 55.5),
            const Offset(_w, 55.5),
            ...floor.take(1),
            const Offset(_heavy, _h),
            const Offset(_heavy, 55.5),
            const Offset(0, 55.5),
          ],
          radii: {
            const Offset(_w, 50): 0,
            const Offset(_w, 55.5): 0,
            const Offset(cellWidth, 50): 2.75,
            const Offset(cellWidth, 55.5): 2.75,
            const Offset(_heavy, 55.5): _outer,
            const Offset(_w, 0): _outer,
          },
          width: cellWidth,
        ),
        [_counter(_light, _light, 51)],
      ),
      '5' => (fiveOrSix(false), <List<Offset>>[]),
      '6' => (fiveOrSix(true), [_counter(_light, _mediumTop, _base)]),
      '7' => (_seven(), <List<Offset>>[]),
      '8' => (
        _eight(box),
        [
          _counter(_heavy, _light, _eightTopBottom),
          _counter(_light, _eightLowerTop, _base),
        ],
      ),
      '9' => (
        _rotate(fiveOrSix(true)),
        [_rotate(_counter(_light, _mediumTop, _base))],
      ),
      _ => throw ArgumentError.value(digit, 'digit'),
    };
    return _ink(cellWidth, exterior, holes);
  }

  /// Places a single shoulder profile and its rotation about the raised waist.
  static List<Offset> _eight(List<Offset> box) {
    final right = _eightShoulder();
    final left = right
        .map((p) => Offset(_w - p.dx, 2 * _eightWaist - p.dy))
        .toList();
    return _waisted(box, right, left);
  }

  // Compact companion alphabet on the same contrast grid. Letters are
  // intentionally approximate; the focus is numeric geometry.
  static const _letters = <String, String>{
    'A': 'aFEbgc',
    'B': 'aFEbcdgl',
    'C': 'aFEd',
    'D': 'aFEbcd',
    'E': 'aFEdg',
    'F': 'aFEg',
    'G': 'aFEdcg',
    'H': 'FEbcg',
    'I': 'HI',
    'J': 'bcdE',
    'K': 'FEjl',
    'L': 'FEd',
    'M': 'FEkoBC',
    'N': 'FEqBC',
    'O': 'aFEbcd',
    'P': 'aFEbg',
    'Q': 'aFEbcdl',
    'R': 'aFEbgl',
    'S': 'aFgCd',
    'T': 'AHI',
    'U': 'FEbcd',
    'V': 'Vw',
    'W': 'FEbcps',
    'X': 'qr',
    'Y': 'koI',
    'Z': 'aRd',
    '?': 'abgi',
  };

  /// Sweeps a rounded bar inside its reserved cell.
  static List<Offset> _bar(
    Offset a,
    Offset b,
    double width, {
    bool extend = false,
  }) {
    final d = b - a;
    final u = d / d.distance;
    final v = Offset(-u.dy, u.dx);
    final extension = extend && (d.dx == 0 || d.dy == 0) ? width / 2 : 0.0;
    return [
      for (final p in _roundedRectangle(
        -extension,
        -width / 2,
        d.distance + extension,
        width / 2,
        _light / 2,
      ))
        a + u * p.dx + v * p.dy,
    ];
  }

  /// Builds companion symbols and letters on the same contrast grid.
  static LcdGlyph _build(String key) {
    if ('0123456789'.contains(key)) return _digit(key);
    if (key == 'O' || key == 'S') return _digit(key == 'O' ? '0' : '5');
    if (key == ' ') return LcdGlyph(width: cellWidth / 2, strokes: []);
    if ('½⅓⅔'.contains(key)) return _fraction(key);
    if (key == '.' || key == ':') {
      const dot = 5.0;
      const bearing = 3.0;
      return _ink(
        dot + 2 * bearing,
        _roundedRectangle(
          bearing,
          key == '.' ? _h - dot : 40,
          bearing + dot,
          key == '.' ? _h : 45,
          dot / 2,
        ),
        [
          if (key == ':')
            _roundedRectangle(bearing, 27, bearing + dot, 32, dot / 2),
        ],
      );
    }
    if ('+-−_/'.contains(key)) {
      const width = _symbolWidth;
      final y = key == '_' ? _h - _light / 2 : _h / 2;
      return _ink(
        width,
        key == '/'
            ? _bar(_slashStart, _slashEnd, _light)
            : _roundedRectangle(2, y - 2, width - 2, y + 2, 2),
        [if (key == '+') _roundedRectangle(10, 26, 14, 46, 2)],
      );
    }
    const l = _heavy / 2;
    const r = _w - l;
    const t = _heavy / 2;
    const b = _h - t;
    const x = _w / 2;
    const m = _h / 2;
    const edges = <String, (Offset, Offset)>{
      'a': (Offset(l, t), Offset(r, t)),
      'b': (Offset(r, t), Offset(r, m)),
      'c': (Offset(r, m), Offset(r, b)),
      'd': (Offset(l, b), Offset(r, b)),
      'e': (Offset(l, m), Offset(l, b)),
      'f': (Offset(l, t), Offset(l, m)),
      'g': (Offset(l, m), Offset(r, m)),
      'h': (Offset(x, t), Offset(x, m)),
      'i': (Offset(x, m), Offset(x, b)),
      'j': (Offset(r, t), Offset(l, m)),
      'k': (Offset(l, t), Offset(x, m)),
      'l': (Offset(l, m), Offset(r, b)),
      'o': (Offset(r, t), Offset(x, m)),
      'p': (Offset(x, m), Offset(l, b)),
      'q': (Offset(l, t), Offset(r, b)),
      'r': (Offset(r, t), Offset(l, b)),
      's': (Offset(x, m), Offset(r, b)),
      'v': (Offset(l, t), Offset(x, b)),
      'w': (Offset(r, t), Offset(x, b)),
    };
    final contours = [
      for (final c in _letters[key]!.split(''))
        _bar(
          edges[c.toLowerCase()]!.$1,
          edges[c.toLowerCase()]!.$2,
          c == c.toUpperCase() ? _heavy : _light,
          extend: true,
        ),
    ];
    return _ink(cellWidth, contours.first, contours.skip(1).toList());
  }

  /// Composes fractions out of the cached numerals.
  static LcdGlyph _fraction(String key) {
    const font = CountdownFont();
    const scale = .5;
    const width = cellWidth + _light;
    final numerator = font.glyphFor(key == '⅔' ? '2' : '1');
    final denominator = font.glyphFor(key == '½' ? '2' : '3');
    // Preserve the original fraction axis, but use the scaled light staff.
    Offset slashAxis(Offset p) =>
        Offset(width / 4 + p.dx / _symbolWidth * width / 2, p.dy);
    Iterable<LcdStroke> place(
      LcdGlyph glyph,
      Offset Function(Offset) map,
    ) sync* {
      for (final s in glyph.strokes) {
        yield LcdStroke(
          points: s.points.map(map),
          additionalContours: s.additionalContours.map((c) => c.map(map)),
          active: true,
        );
      }
    }

    return LcdGlyph(
      width: width,
      strokes: [
        ...place(numerator, (p) => p * scale),
        ...place(
          denominator,
          (p) => p * scale + const Offset(width - cellWidth * scale, _h / 2),
        ),
        LcdStroke(
          active: true,
          points: _bar(
            slashAxis(_slashStart),
            slashAxis(_slashEnd),
            _light * scale,
          ),
        ),
      ],
    );
  }
}

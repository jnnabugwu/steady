import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

/// The number a day's boulder is drawn from, so the same day is always the
/// same boulder, on every launch and every iPhone. Consecutive days are
/// consecutive numbers, so a week is its first day's seed plus 0 to 6.
///
/// [who] (a group member's ID) gives each person boulders of their own.
int boulderSeed(DateTime day, {String who = ''}) {
  // UTC, so a clock change can't make a day 23 hours long.
  final days =
      DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  // Not String.hashCode, which Dart doesn't promise to keep.
  var person = 0;
  for (final unit in who.codeUnits) {
    person = (person * 31 + unit) & 0xFFFFF;
  }
  return days + person * 7;
}

/// A grey boulder, drawn in code (#491): an uneven outline with a lit top, a
/// shaded side and a dark underside, and on larger ones small specks and
/// sometimes a crack. Everything about its shape comes from [seed].
///
/// Decoration: it has no semantics of its own, so whatever shows it says
/// what it stands for.
class Boulder extends StatelessWidget {
  /// Creates a boulder filling [width] by [height].
  const Boulder({
    required this.seed,
    required this.width,
    required this.height,
    required this.color,
    this.load,
    super.key,
  }) : dash = null;

  /// Creates the place for a boulder: its outline in dashes, nothing inside.
  const Boulder.outline({
    required this.seed,
    required this.width,
    required this.height,
    required this.color,
    double this.dash = 4,
    super.key,
  }) : load = null;

  /// Picks the outline, its lean, its grey and its marks.
  final int seed;

  /// The boulder's width.
  final double width;

  /// The boulder's height.
  final double height;

  /// The face's grey. The lit top and the shaded sides are worked out from
  /// it. For an outline, the dashes' color.
  final Color color;

  /// The boulder resting on this one, for its shadow: how wide it is and how
  /// far its middle is from this one's.
  final ({double width, double dx})? load;

  /// How long an outline's dashes are, or null for a boulder.
  final double? dash;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(width, height),
    painter: _BoulderPainter(seed: seed, color: color, load: load, dash: dash),
  );
}

class _BoulderPainter extends CustomPainter {
  const _BoulderPainter({
    required this.seed,
    required this.color,
    required this.load,
    required this.dash,
  });

  final int seed;
  final Color color;
  final ({double width, double dx})? load;
  final double? dash;

  /// Narrower than this, a boulder has no specks: they'd be dirt.
  static const _specksFrom = 46.0;

  /// Narrower than this, it never has a crack.
  static const _cracksFrom = 70.0;

  static const _strokeWidth = 1.5;

  /// The outlines, as corners from the middle (±1 is an edge), clockwise
  /// from the lower left. Which one, and its lean, come from the seed.
  static const _outlines = <List<Offset>>[
    [
      Offset(-.90, .62),
      Offset(-1, .05),
      Offset(-.80, -.52),
      Offset(-.36, -.96),
      Offset(.30, -1),
      Offset(.78, -.66),
      Offset(1, -.04),
      Offset(.90, .62),
      Offset(.52, 1),
      Offset(-.56, .98),
    ],
    [
      Offset(-.96, .50),
      Offset(-.94, -.18),
      Offset(-.60, -.80),
      Offset(-.10, -1),
      Offset(.52, -.94),
      Offset(.92, -.42),
      Offset(.98, .24),
      Offset(.76, .82),
      Offset(.24, 1),
      Offset(-.62, .96),
    ],
    [
      Offset(-.84, .74),
      Offset(-1, .22),
      Offset(-.90, -.40),
      Offset(-.50, -.90),
      Offset(.16, -.98),
      Offset(.70, -.86),
      Offset(.98, -.24),
      Offset(.94, .44),
      Offset(.62, .94),
      Offset(-.40, 1),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = _Random(seed);
    final dash = this.dash;
    if (dash != null) {
      final box = (Offset.zero & size).deflate(_strokeWidth / 2);
      _paintDashes(canvas, _soft(_outline(box, random), .3), dash);
      return;
    }

    final box = Offset.zero & size;
    final outline = _soft(_outline(box, random), .3);
    Offset at(double x, double y) => _at(box, x, y);
    final tone = [.92, 1.0, 1.07][random.below(3)];
    final face = _shade(color, tone);
    void facet(List<Offset> corners, double shade) => canvas.drawPath(
      _soft(corners, .1),
      Paint()..color = _shade(face, shade),
    );

    // Where the faces meet, moved a little so no two are cut the same.
    final u = random.between(-.1, .1);
    final a = at(-.52 + u, -.26);
    final b = at(.34 + u, -.34 + u);
    final c = at(.44 + u, .42);
    final d = at(-.44 + u, .50);

    canvas
      ..save()
      ..clipPath(outline)
      ..drawRect(box, Paint()..color = face);
    // The light comes from above, a little to the left.
    facet([
      at(-1.2, -.30),
      at(-.8, -1.3),
      at(1, -1.3),
      at(.94, -.62),
      b,
      a,
    ], 1.24);
    facet([b, at(.94, -.62), at(1.3, -.5), at(1.3, 1.3), at(.60, 1.3), c], .72);
    facet([d, c, at(.60, 1.3), at(-1.3, 1.3), at(-1.2, .62)], .58);

    if (size.width >= _specksFrom) {
      for (var i = 0; i < size.width ~/ 13; i++) {
        final middle = at(random.between(-.82, .82), random.between(-.8, .8));
        final r = random.between(.5, 1.2);
        final shade = [.5, .62, 1.4][random.below(3)];
        canvas.drawOval(
          Rect.fromCenter(center: middle, width: r * 2.6, height: r * 1.6),
          Paint()..color = _shade(face, shade).withValues(alpha: .45),
        );
      }
    }
    if (size.width >= _cracksFrom && random.next() < .45) {
      final from = at(random.between(-.7, .2), random.between(-.2, .1));
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..relativeLineTo(size.width * .05, size.height * .12)
          ..relativeLineTo(size.width * .015, size.height * .13),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeCap = StrokeCap.round
          ..color = _shade(face, .5),
      );
    }
    if (load case final load?) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(size.width / 2 + load.dx + 2, 2),
          width: load.width * .94,
          height: 9,
        ),
        Paint()..color = _shade(face, .1).withValues(alpha: .5),
      );
    }
    canvas.restore();
  }

  static Offset _at(Rect box, double x, double y) =>
      box.center + Offset(x * box.width / 2, y * box.height / 2);

  static List<Offset> _outline(Rect box, _Random random) {
    final base = _outlines[random.below(_outlines.length)];
    final lean = random.next() < .5 ? 1.0 : -1.0;
    double inside(double v) => v.clamp(-1, 1);
    return [
      for (final p in base)
        _at(
          box,
          inside(p.dx * lean + random.between(-.045, .045)),
          inside(p.dy + random.between(-.03, .03)),
        ),
    ];
  }

  /// A polygon with its corners softened, not smoothed away: each is cut
  /// [amount] of the way along its sides, and curved.
  static Path _soft(List<Offset> corners, double amount) {
    final path = Path();
    for (final (i, corner) in corners.indexed) {
      final before = corners[(i - 1) % corners.length];
      final after = corners[(i + 1) % corners.length];
      final start = Offset.lerp(corner, before, amount)!;
      final end = Offset.lerp(corner, after, amount)!;
      if (i == 0) {
        path.moveTo(start.dx, start.dy);
      } else {
        path.lineTo(start.dx, start.dy);
      }
      path.quadraticBezierTo(corner.dx, corner.dy, end.dx, end.dy);
    }
    return path..close();
  }

  /// [color] made lighter (over 1) or darker (under 1).
  static Color _shade(Color color, double by) => color.withValues(
    red: math.min(1, color.r * by),
    green: math.min(1, color.g * by),
    blue: math.min(1, color.b * by),
  );

  /// Flutter has no dashed line: walk the outline with `PathMetric`. The
  /// dash and gap are stretched slightly so a whole number fits and the
  /// pattern closes without a short dash.
  void _paintDashes(Canvas canvas, Path outline, double dash) {
    final gap = dash * .75;
    final dashes = Path();
    for (final metric in outline.computeMetrics()) {
      final count = math.max(1, (metric.length / (dash + gap)).round());
      final period = metric.length / count;
      for (var i = 0; i < count; i++) {
        final start = i * period;
        dashes.addPath(
          metric.extractPath(start, start + period * dash / (dash + gap)),
          Offset.zero,
        );
      }
    }
    canvas.drawPath(
      dashes,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_BoulderPainter old) =>
      old.seed != seed ||
      old.color != color ||
      old.load != load ||
      old.dash != dash;
}

/// Numbers that are the same for a seed for good. `dart:math`'s Random may
/// change between Dart versions, and a past week would change shape.
class _Random {
  _Random(this._state);

  int _state;

  static const _mask = 0xFFFFFFFF;

  /// From 0 up to 1. Mixed well, since a week's seeds are next to each other
  /// and its boulders shouldn't be (splitmix32).
  double next() {
    _state = (_state + 0x9E3779B9) & _mask;
    var z = _state;
    z = ((z ^ (z >> 16)) * 0x21F0AAAD) & _mask;
    z = ((z ^ (z >> 15)) * 0x735A2D97) & _mask;
    return (z ^ (z >> 15)) / 0x100000000;
  }

  int below(int count) => (next() * count).floor();

  double between(double from, double to) => from + next() * (to - from);
}

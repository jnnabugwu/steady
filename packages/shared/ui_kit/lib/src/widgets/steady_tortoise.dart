import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';

/// Steady's mascot (#176, "Cairn carrier"): a tortoise, side view, facing
/// right, carrying the app icon's three stones on its back. It carries the
/// habit one stone at a time: slow and steady.
///
/// - [stones] is how many of the three it carries, 0 to 3, bottom first:
///   tan ([SteadyColors.caloriesEaten]), mauve
///   ([SteadyColors.caloriesBurned]), blue ([SteadyColors.steps]), as in
///   the icon.
/// - When [stones] goes up and [animateStones] is true, each new stone
///   drops onto the stack and settles, over [dropDuration]. With reduced
///   motion on (`MediaQuery.disableAnimationsOf`) it just appears. Stones
///   there on the first build don't drop.
/// - [size] is the widget's height; its width follows
///   ([widthFor]). Below [smallFormBelow] the stones would be a few pixels
///   of noise, so the tortoise is drawn without them (the small form,
///   [isSmallForm]): the smooth teal shell, head, legs and tail, a bigger
///   eye and no smile or catchlight. The small form also drops the space
///   above the shell that holds the stones, so it's wider for its height.
///
/// His face is calm here. A check-in makes him happy for a moment
/// (`tortoiseCheckInAt`): **he's glad you showed up, he never judges the
/// answer, and he never looks sad** (product doc §1, no shame visuals). His
/// stones never fall. No streak or weight imagery.
///
/// Screen readers get one label ([semanticsLabel], or
/// [defaultSemanticsLabel]); the painted parts are excluded from
/// semantics.
class SteadyTortoise extends StatefulWidget {
  /// Creates the tortoise, [size] tall, carrying [stones] of its three.
  const SteadyTortoise({
    this.size = 120,
    this.stones = maxStones,
    this.animateStones = true,
    this.semanticsLabel,
    super.key,
  }) : assert(size > 0, 'SteadyTortoise needs a positive size.'),
       assert(
         stones >= 0 && stones <= maxStones,
         'SteadyTortoise carries 0 to $maxStones stones.',
       );

  /// The widget's height. The width is [widthFor] this.
  final double size;

  /// How many stones it carries, 0 to [maxStones], bottom first. Not drawn
  /// in the small form.
  final int stones;

  /// Whether a stone added (by [stones] going up) drops into place. When
  /// false, or with reduced motion on, it just appears.
  final bool animateStones;

  /// Overrides the screen-reader label ([defaultSemanticsLabel]).
  final String? semanticsLabel;

  /// The most stones it carries: the icon's three.
  static const maxStones = 3;

  /// Heights below this draw the small form, without stones.
  static const double smallFormBelow = 48;

  /// How long a new stone takes to drop and settle.
  static const dropDuration = Duration(milliseconds: 560);

  /// Whether a tortoise [size] tall is drawn in the small form.
  static bool isSmallForm(double size) => size < smallFormBelow;

  /// The width of a tortoise [size] tall.
  static double widthFor(double size) {
    final view = _Geometry.viewFor(small: isSmallForm(size));
    return size * view.width / view.height;
  }

  /// Where stone [index] (0 at the bottom) rests on a tortoise [size] tall,
  /// in the tortoise's own coordinates: the stone's unrotated bounds. For
  /// placing a [TortoiseStone] exactly where the tortoise carries it, e.g.
  /// to drop a stone onto its back by hand. The small form carries no
  /// stones; this describes the full form at any size.
  static Rect stoneRect(int index, double size) {
    RangeError.checkValidIndex(index, _Geometry.stones, 'index');
    const view = _Geometry.large;
    final scale = size / view.height;
    final stone = _Geometry.stones[index];
    return Rect.fromCenter(
      center: (stone.center - view.topLeft) * scale,
      width: stone.rx * 2 * scale,
      height: stone.ry * 2 * scale,
    );
  }

  /// The label read when no [semanticsLabel] is given: how many stones it
  /// carries, or just "A tortoise" in the small form (which draws none).
  static String defaultSemanticsLabel({
    required int stones,
    bool small = false,
  }) => switch (small ? 0 : stones) {
    0 => 'A tortoise',
    1 => 'A tortoise carrying one stone on its back',
    2 => 'A tortoise carrying two stones on its back',
    _ => 'A tortoise carrying three stones on its back',
  };

  @override
  State<SteadyTortoise> createState() => _SteadyTortoiseState();
}

class _SteadyTortoiseState extends State<SteadyTortoise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration: SteadyTortoise.dropDuration,
    value: 1,
  );

  /// Stones at or above this index are the ones dropping.
  late int _dropFrom = widget.stones;

  @override
  void didUpdateWidget(SteadyTortoise oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stones <= oldWidget.stones) return;
    final animate =
        widget.animateStones &&
        !SteadyTortoise.isSmallForm(widget.size) &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animate) {
      // Stones still landing from an earlier drop land with the new ones.
      _dropFrom = _drop.isAnimating
          ? math.min(_dropFrom, oldWidget.stones)
          : oldWidget.stones;
      _drop.forward(from: 0);
    } else {
      _drop.value = 1;
      _dropFrom = widget.stones;
    }
  }

  @override
  void dispose() {
    _drop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final small = SteadyTortoise.isSmallForm(widget.size);
    return Semantics(
      container: true,
      image: true,
      label:
          widget.semanticsLabel ??
          SteadyTortoise.defaultSemanticsLabel(
            stones: widget.stones,
            small: small,
          ),
      excludeSemantics: true,
      child: CustomPaint(
        size: Size(SteadyTortoise.widthFor(widget.size), widget.size),
        painter: _TortoisePainter(
          small: small,
          stones: widget.stones,
          dropFrom: _dropFrom,
          drop: _drop,
        ),
      ),
    );
  }
}

/// One of the tortoise's stones on its own, drawn as it is on a tortoise
/// [tortoiseSize] tall, at [SteadyTortoise.stoneRect]'s size. For a stone
/// the person moves before it's on the tortoise's back (onboarding's
/// first stone); place it at [SteadyTortoise.stoneRect] to land it exactly
/// where the tortoise carries it.
class TortoiseStone extends StatelessWidget {
  /// Creates stone [index] (0, the bottom, tan) at [tortoiseSize]'s scale.
  const TortoiseStone({
    required this.index,
    required this.tortoiseSize,
    super.key,
  });

  /// Which stone, 0 (bottom, tan) to 2 (top, blue).
  final int index;

  /// The height of the tortoise it belongs on.
  final double tortoiseSize;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: SteadyTortoise.stoneRect(index, tortoiseSize).size,
      painter: _StonePainter(index),
    );
  }
}

/// The drawing, in design units: a 100-unit-wide space the tortoise was
/// laid out in. [large] and [small] are the parts of it each form shows.
abstract final class _Geometry {
  /// The full form's view: the tortoise and the stones above it.
  static const large = Rect.fromLTRB(10, 23, 93, 87);

  /// The small form's view: the tortoise only.
  static const small = Rect.fromLTRB(10, 46, 93, 87);

  static Rect viewFor({required bool small}) => small ? _Geometry.small : large;

  /// The shell's dome: the top half of this ellipse, a little wider than
  /// tall.
  static const dome = Rect.fromLTRB(17, 48, 77, 100);
  static const domeBase = 74.0;

  /// The darker band along the bottom of the shell: drawn behind the
  /// dome, so only its lower half shows, a thin band below the base.
  static final rim = Rect.fromCenter(
    center: const Offset(47, domeBase),
    width: 63,
    height: 7,
  );

  static const headCenter = Offset(81, 64.8);

  /// Where the head meets the shell: it nods and shakes about here.
  static const neck = Offset(74, 66);
  static const headRadius = 9.0;

  static const eyeCenter = Offset(83.6, 62.6);
  static const eyeRadius = 1.7;
  static const smallEyeRadius = 2.3;
  static const catchlightCenter = Offset(84.15, 62.05);
  static const catchlightRadius = 0.6;

  /// Short stubs, their tops hidden behind the rim.
  static const backLeg = Rect.fromLTRB(25.2, 72, 36, 83.2);
  static const frontLeg = Rect.fromLTRB(56.2, 72, 67, 83.2);
  static const legRadius = Radius.elliptical(5.4, 4.2);

  static final shadow = Rect.fromCenter(
    center: const Offset(48.6, 83.4),
    width: 68,
    height: 4,
  );

  static const highlightCenter = Offset(38.5, 55);
  static const highlightSize = Size(12.5, 5.6);
  static const double highlightRotation = -20 * math.pi / 180;

  /// The stones, bottom first: centre, radii and colour. Level, as in the
  /// design, centred slightly left of the dome's top; each overlaps the one
  /// under it a little, so they sit rather than float.
  static const stones = <({Offset center, double rx, double ry, Color color})>[
    (
      center: Offset(46.2, 44.2),
      rx: 12.9,
      ry: 4.9,
      color: SteadyColors.caloriesEaten,
    ),
    (
      center: Offset(46.9, 36.2),
      rx: 9.5,
      ry: 4.2,
      color: SteadyColors.caloriesBurned,
    ),
    (center: Offset(46.3, 28.6), rx: 6.4, ry: 3.5, color: SteadyColors.steps),
  ];

  /// How far above its resting place a dropping stone starts.
  static const dropHeight = 16.0;

  /// A small pointed tail, low on the left, its root behind the shell.
  static Path tail() => Path()
    ..moveTo(23, 72.2)
    ..quadraticBezierTo(16.5, 71.6, 11.5, 76.4)
    ..quadraticBezierTo(17.5, 78.6, 23, 76.6)
    ..close();

  static Path smile() => Path()
    ..moveTo(80.2, 67.4)
    ..quadraticBezierTo(82.8, 69.2, 85.4, 67.4);

  /// A wider smile, for his happy face.
  static Path happySmile() => Path()
    ..moveTo(80.6, 67)
    ..quadraticBezierTo(83.4, 71.2, 86.6, 66.8);

  /// The eye curved up, for his happy face.
  static Path happyEye() => Path()
    ..moveTo(80.8, 63.6)
    ..relativeQuadraticBezierTo(2.7, -4.2, 5.4, 0);

  /// The eye shut: a small curve down.
  static Path shutEye() => Path()
    ..moveTo(81, 62.4)
    ..relativeQuadraticBezierTo(2.5, 2.3, 5, 0);

  /// How far open the eye still is when it's drawn shut.
  static const eyeShutBelow = 0.15;

  /// His open mouth, fully into a yawn.
  static const yawnCenter = Offset(83.4, 68.4);
  static const yawnSize = Size(4.4, 5.2);

  /// A z, from its top left.
  static Path z() => Path()
    ..moveTo(0, 0)
    ..relativeLineTo(5, 0)
    ..relativeLineTo(-5, 6)
    ..relativeLineTo(5, 0);

  /// Where a z starts, by his head, and where it has gone by the end.
  static const zFrom = Offset(89, 52);
  static const zTo = Offset(94, 37);

  /// His neck, when he stretches it out (#520): behind his head and shell.
  static final outNeck = RRect.fromRectAndRadius(
    const Rect.fromLTWH(63, 61.6, 20, 8),
    const Radius.circular(SteadyRadii.xs),
  );

  /// How far his head and neck go, stretched all the way out.
  static const reach = Offset(8, 1.6);

  /// The thought bubble (#519): a cloud, two puffs on the way up to it, and
  /// three dots. It grows from the lowest puff.
  static const bubbleFrom = Offset(86, 53);
  static const _bubbleCircles = <(Offset, double)>[
    (Offset(86.8, 39.8), 5),
    (Offset(91.6, 36.6), 6.3),
    (Offset(98.4, 38.2), 5.7),
    (Offset(95.4, 42), 5.2),
    (Offset(90, 42.2), 4.8),
    (Offset(88.4, 49.8), 1.7),
    (bubbleFrom, 1.1),
  ];

  /// One path, so it fades as one shape.
  static final bubble = _bubbleCircles.fold(
    Path(),
    (path, circle) =>
        path..addOval(Rect.fromCircle(center: circle.$1, radius: circle.$2)),
  );
  static const bubbleDots = [
    Offset(88.5, 39),
    Offset(93, 39),
    Offset(97.5, 39),
  ];
  static const bubbleDotRadius = 1.5;

  static final cheek = Rect.fromCenter(
    center: const Offset(79, 67),
    width: 4.6,
    height: 3,
  );
}

/// A dropping stone's pose at [t] (0 to 1): it falls (ease-in) for the
/// first 60%, fading in over the first 30%, then rebounds a hair and rocks
/// to rest. Never past its resting place, and never off the stack.
({double dy, double angle, double opacity}) _dropPose(double t) {
  if (t >= 1) return (dy: 0, angle: 0, opacity: 1);
  const fall = 0.6;
  if (t < fall) {
    final k = Curves.easeIn.transform(t / fall);
    return (
      dy: -_Geometry.dropHeight * (1 - k),
      angle: 0,
      opacity: (t / 0.3).clamp(0.0, 1.0),
    );
  }
  final k = (t - fall) / (1 - fall);
  final decay = 1 - k;
  return (
    dy: -1.2 * math.sin(math.pi * k) * decay,
    angle: 0.07 * math.sin(3 * math.pi * k) * decay,
    opacity: 1,
  );
}

void _paintStone(
  Canvas canvas,
  int index, {
  double dx = 0,
  double dy = 0,
  double rockAngle = 0,
  double opacity = 1,
}) {
  final stone = _Geometry.stones[index];
  final base = stone.center.translate(dx, stone.ry + dy);
  canvas
    ..save()
    // Rock about the stone's bottom, as if on the stone under it.
    ..translate(base.dx, base.dy)
    ..rotate(rockAngle)
    ..translate(0, -stone.ry)
    ..drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: stone.rx * 2,
        height: stone.ry * 2,
      ),
      Paint()..color = stone.color.withValues(alpha: opacity),
    )
    ..restore();
}

class _TortoisePainter extends CustomPainter {
  _TortoisePainter({
    required this.small,
    required this.stones,
    required this.dropFrom,
    required this.drop,
    this.pose = TortoisePose.rest,
    this.tail = true,
  }) : super(repaint: drop);

  final bool small;
  final int stones;
  final int dropFrom;
  final Animation<double> drop;

  /// How the parts are posed (a dance frame); at rest, the usual tortoise.
  final TortoisePose pose;

  /// Whether the tail is drawn. A dancing tortoise leaves it off.
  final bool tail;

  @override
  void paint(Canvas canvas, Size size) {
    final view = _Geometry.viewFor(small: small);
    canvas
      ..save()
      ..scale(size.height / view.height)
      ..translate(-view.left, -view.top);
    if (pose.facing != 1) {
      // He turns about his middle. Never quite edge on, where he'd vanish.
      final facing = pose.facing.abs() < 0.05 ? 0.05 : pose.facing;
      canvas
        ..translate(view.center.dx, 0)
        ..scale(facing, 1)
        ..translate(-view.center.dx, 0);
    }
    _paintShadow(canvas);
    // The body and the stones it carries move together, then the stones a
    // beat behind (the pose's own offsets).
    final ground = _Geometry.shadow.center;
    canvas
      ..save()
      ..translate(pose.dx, pose.dy)
      ..translate(ground.dx, ground.dy)
      ..rotate(pose.rotation)
      ..scale(pose.scaleX, pose.scaleY)
      ..translate(-ground.dx, -ground.dy);
    _paintBody(canvas);
    if (!small) {
      final drop = _dropPose(this.drop.value);
      // They ride the shell as it breathes.
      final shellTop =
          (1 - pose.shell) * (_Geometry.domeBase - _Geometry.dome.top);
      for (var i = 0; i < stones; i++) {
        if (i < dropFrom) {
          _paintStone(
            canvas,
            i,
            dx: pose.stoneDx[i],
            dy: shellTop + pose.stoneDy[i],
            rockAngle: pose.stoneAngle[i],
          );
        } else {
          _paintStone(
            canvas,
            i,
            dx: pose.stoneDx[i],
            dy: shellTop + drop.dy + pose.stoneDy[i],
            rockAngle: drop.angle + pose.stoneAngle[i],
            opacity: drop.opacity,
          );
        }
      }
    }
    canvas.restore();
    if (!small) {
      _paintZs(canvas);
      if (pose.thought case final thought?) _paintThought(canvas, thought);
    }
    canvas.restore();
  }

  void _paintThought(Canvas canvas, TortoiseThought thought) {
    if (thought.shown <= 0) return;
    const from = _Geometry.bubbleFrom;
    canvas
      ..save()
      ..translate(from.dx, from.dy)
      ..scale(0.6 + 0.4 * thought.shown)
      ..translate(-from.dx, -from.dy)
      ..drawPath(
        _Geometry.bubble,
        Paint()
          ..color = SteadyColors.mascotThought.withValues(alpha: thought.shown),
      );
    final lit = [thought.one, thought.two, thought.three];
    for (final (i, dot) in _Geometry.bubbleDots.indexed) {
      canvas.drawCircle(
        dot,
        _Geometry.bubbleDotRadius,
        Paint()
          ..color = SteadyColors.mascotThoughtDot.withValues(
            alpha: lit[i] * thought.shown,
          ),
      );
    }
    canvas.restore();
  }

  /// The z's rise on their own, whatever his body does.
  void _paintZs(Canvas canvas) {
    for (final z in pose.zs) {
      final at = Offset.lerp(_Geometry.zFrom, _Geometry.zTo, z.rise)!;
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(z.size);
      _stroke(
        canvas,
        _Geometry.z(),
        1.6,
        SteadyColors.steps.withValues(alpha: z.opacity),
      );
      canvas.restore();
    }
  }

  void _paintShadow(Canvas canvas) {
    final c = _Geometry.shadow.center;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(pose.shadowScale, 1)
      ..translate(-c.dx, -c.dy)
      ..drawOval(_Geometry.shadow, Paint()..color = SteadyColors.mascotShadow)
      ..restore();
  }

  void _paintBody(Canvas canvas) {
    Paint fill(Color color) => Paint()..color = color;

    if (tail && pose.tail) {
      canvas.drawPath(_Geometry.tail(), fill(SteadyColors.mascotSage));
    }
    final reach = _Geometry.reach * pose.reach;
    if (pose.reach > 0) {
      canvas.drawRRect(
        _Geometry.outNeck.shift(reach),
        fill(SteadyColors.mascotNeck),
      );
    }
    // The legs lift on their own (a step, a tuck in the air).
    canvas
      ..save()
      ..translate(0, -pose.backLegLift)
      ..drawRRect(
        RRect.fromRectAndRadius(_Geometry.backLeg, _Geometry.legRadius),
        fill(SteadyColors.mascotOliveSage),
      )
      ..restore()
      ..save()
      ..translate(0, -pose.frontLegLift)
      ..drawRRect(
        RRect.fromRectAndRadius(_Geometry.frontLeg, _Geometry.legRadius),
        fill(SteadyColors.mascotOliveSage),
      )
      ..restore()
      ..drawOval(_Geometry.rim, fill(SteadyColors.mascotShellRim));

    // The dome: the top half of the ellipse, lit from above.
    final dome = Path()
      ..addArc(_Geometry.dome, math.pi, math.pi)
      ..close();
    canvas
      // He breathes from the base of the shell.
      ..save()
      ..translate(0, _Geometry.domeBase)
      ..scale(1, pose.shell)
      ..translate(0, -_Geometry.domeBase)
      ..drawPath(
        dome,
        Paint()
          ..shader = ui.Gradient.linear(
            _Geometry.dome.topCenter,
            Offset(_Geometry.dome.center.dx, _Geometry.domeBase),
            const [
              SteadyColors.mascotShellLight,
              SteadyColors.accentTeal,
              SteadyColors.mascotShellDeep,
            ],
            const [0, 0.5, 1],
          ),
      )
      ..save()
      ..translate(_Geometry.highlightCenter.dx, _Geometry.highlightCenter.dy)
      ..rotate(_Geometry.highlightRotation)
      ..drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: _Geometry.highlightSize.width,
          height: _Geometry.highlightSize.height,
        ),
        fill(SteadyColors.mascotShellHighlight),
      )
      ..restore()
      ..restore()
      // The head nods and shakes about the neck.
      ..save()
      ..translate(pose.headDx + reach.dx, pose.headDy + reach.dy)
      ..translate(_Geometry.neck.dx, _Geometry.neck.dy)
      ..rotate(pose.headNod)
      ..translate(-_Geometry.neck.dx, -_Geometry.neck.dy)
      ..drawCircle(
        _Geometry.headCenter,
        _Geometry.headRadius,
        fill(SteadyColors.mascotSage),
      );
    if (pose.cheeks > 0) {
      const color = SteadyColors.mascotCheek;
      canvas.drawOval(
        _Geometry.cheek,
        Paint()..color = color.withValues(alpha: color.a * pose.cheeks),
      );
    }
    if (pose.happy) {
      _paintHappyFace(canvas);
    } else {
      _paintCalmFace(canvas);
    }
    canvas.restore();
  }

  void _paintCalmFace(Canvas canvas) {
    if (pose.eyeOpen <= _Geometry.eyeShutBelow) {
      _stroke(
        canvas,
        _Geometry.shutEye().shift(Offset(pose.eyeDx, pose.eyeDy)),
        1.3,
        SteadyColors.bgBase,
      );
    } else {
      _paintOpenEye(canvas);
    }
    if (small) return;
    if (pose.yawn > 0) {
      canvas.drawOval(
        Rect.fromCenter(
          center: _Geometry.yawnCenter,
          width: _Geometry.yawnSize.width * pose.yawn,
          height: _Geometry.yawnSize.height * pose.yawn,
        ),
        Paint()..color = SteadyColors.mascotYawn,
      );
    } else {
      _stroke(canvas, _Geometry.smile(), 0.9, SteadyColors.mascotSageDeep);
    }
  }

  void _paintOpenEye(Canvas canvas) {
    const center = _Geometry.eyeCenter;
    canvas
      ..save()
      ..translate(center.dx + pose.eyeDx, center.dy + pose.eyeDy)
      ..scale(pose.eyeScale, pose.eyeScale * pose.eyeOpen)
      ..translate(-center.dx, -center.dy)
      ..drawCircle(
        center,
        small ? _Geometry.smallEyeRadius : _Geometry.eyeRadius,
        Paint()..color = SteadyColors.bgBase,
      );
    if (!small) {
      canvas.drawCircle(
        _Geometry.catchlightCenter,
        _Geometry.catchlightRadius,
        Paint()..color = SteadyColors.textPrimary,
      );
    }
    canvas.restore();
  }

  void _paintHappyFace(Canvas canvas) {
    _stroke(canvas, _Geometry.happyEye(), 1.5, SteadyColors.bgBase);
    _stroke(canvas, _Geometry.happySmile(), 1.2, SteadyColors.mascotSmile);
  }

  static void _stroke(Canvas canvas, Path path, double width, Color color) =>
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = color,
      );

  @override
  bool shouldRepaint(_TortoisePainter oldDelegate) =>
      oldDelegate.pose != pose ||
      oldDelegate.tail != tail ||
      oldDelegate.small != small ||
      oldDelegate.stones != stones ||
      oldDelegate.dropFrom != dropFrom ||
      oldDelegate.drop != drop;
}

class _StonePainter extends CustomPainter {
  const _StonePainter(this.index);

  final int index;

  @override
  void paint(Canvas canvas, Size size) {
    final stone = _Geometry.stones[index];
    final scale = size.width / (stone.rx * 2);
    canvas
      ..save()
      ..scale(scale)
      // Put the stone's centre at the box's centre, then draw it as the
      // tortoise does.
      ..translate(stone.rx - stone.center.dx, stone.ry - stone.center.dy);
    _paintStone(canvas, index);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StonePainter oldDelegate) => oldDelegate.index != index;
}

/// One z over a sleeping tortoise: how far up it has gone (0 to 1), how big
/// it is and how see-through.
typedef TortoiseZ = ({double rise, double size, double opacity});

/// His thought bubble: how far in it is (0 to 1), and how lit each of its
/// three dots is.
typedef TortoiseThought = ({
  double shown,
  double one,
  double two,
  double three,
});

/// How the tortoise's parts are posed in one frame of a dance (#316) or a
/// reaction (#517), and the face he has in it, in the drawing's own units
/// (the tortoise is about 100 wide). [rest] is the usual tortoise, with his
/// calm face. The stones follow the body, then move by their own offsets, so
/// they can lag a beat behind.
@immutable
class TortoisePose {
  /// Creates a pose; every field defaults to rest.
  const TortoisePose({
    this.dx = 0,
    this.dy = 0,
    this.rotation = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.backLegLift = 0,
    this.frontLegLift = 0,
    this.headNod = 0,
    this.headDx = 0,
    this.shadowScale = 1,
    this.stoneDx = const [0, 0, 0],
    this.stoneDy = const [0, 0, 0],
    this.stoneAngle = const [0, 0, 0],
    this.happy = false,
    this.cheeks = 0,
    this.tail = true,
    this.shell = 1,
    this.headDy = 0,
    this.eyeOpen = 1,
    this.eyeScale = 1,
    this.yawn = 0,
    this.zs = const [],
    this.eyeDx = 0,
    this.eyeDy = 0,
    this.thought,
    this.reach = 0,
    this.facing = 1,
  });

  /// [t] of the way (0 to 1) from [a] to [b], so he moves from one thing to
  /// the next without a jump. What can't be part way (which face, the tail)
  /// changes in the middle, and z's fade.
  factory TortoisePose.lerp(TortoisePose a, TortoisePose b, double t) {
    if (t <= 0) return a;
    if (t >= 1) return b;
    double mix(double from, double to) => from + (to - from) * t;
    List<double> all(List<double> from, List<double> to) => [
      for (var i = 0; i < from.length; i++) mix(from[i], to[i]),
    ];
    final near = t < 0.5 ? a : b;
    return TortoisePose(
      dx: mix(a.dx, b.dx),
      dy: mix(a.dy, b.dy),
      rotation: mix(a.rotation, b.rotation),
      scaleX: mix(a.scaleX, b.scaleX),
      scaleY: mix(a.scaleY, b.scaleY),
      backLegLift: mix(a.backLegLift, b.backLegLift),
      frontLegLift: mix(a.frontLegLift, b.frontLegLift),
      headNod: mix(a.headNod, b.headNod),
      headDx: mix(a.headDx, b.headDx),
      shadowScale: mix(a.shadowScale, b.shadowScale),
      stoneDx: all(a.stoneDx, b.stoneDx),
      stoneDy: all(a.stoneDy, b.stoneDy),
      stoneAngle: all(a.stoneAngle, b.stoneAngle),
      happy: near.happy,
      cheeks: mix(a.cheeks, b.cheeks),
      tail: near.tail,
      shell: mix(a.shell, b.shell),
      headDy: mix(a.headDy, b.headDy),
      eyeOpen: mix(a.eyeOpen, b.eyeOpen),
      eyeScale: mix(a.eyeScale, b.eyeScale),
      yawn: mix(a.yawn, b.yawn),
      zs: [
        for (final z in a.zs)
          (rise: z.rise, size: z.size, opacity: z.opacity * (1 - t)),
        for (final z in b.zs)
          (rise: z.rise, size: z.size, opacity: z.opacity * t),
      ],
      eyeDx: mix(a.eyeDx, b.eyeDx),
      eyeDy: mix(a.eyeDy, b.eyeDy),
      thought: switch ((a.thought, b.thought)) {
        (null, null) => null,
        (final from, final to) => (
          shown: mix(from?.shown ?? 0, to?.shown ?? 0),
          one: (to ?? from)!.one,
          two: (to ?? from)!.two,
          three: (to ?? from)!.three,
        ),
      },
      reach: mix(a.reach, b.reach),
      facing: mix(a.facing, b.facing),
    );
  }

  /// Standing still.
  static const rest = TortoisePose();

  /// The body's sideways and vertical move (up is negative).
  final double dx;

  /// See [dx].
  final double dy;

  /// The body's tilt, in radians, about its feet.
  final double rotation;

  /// Squash and stretch, about the feet.
  final double scaleX;

  /// See [scaleX].
  final double scaleY;

  /// How far the back and front legs lift (a step, or a tuck).
  final double backLegLift;

  /// See [backLegLift].
  final double frontLegLift;

  /// The head's nod, in radians, about the neck.
  final double headNod;

  /// The head's sideways shake.
  final double headDx;

  /// The ground shadow's width, 1 at rest.
  final double shadowScale;

  /// Each stone's own offset from the body, bottom first.
  final List<double> stoneDx;

  /// See [stoneDx].
  final List<double> stoneDy;

  /// Each stone's own rocking, in radians.
  final List<double> stoneAngle;

  /// Whether he has his happy face: eyes curved up and a wider smile.
  final bool happy;

  /// How pink his cheeks are, 0 to 1.
  final double cheeks;

  /// Whether his tail shows, where it's drawn at all.
  final bool tail;

  /// The shell's height, from its base: he breathes.
  final double shell;

  /// The head's vertical move (up is negative).
  final double headDy;

  /// How far open his eye is, 0 to 1.
  final double eyeOpen;

  /// How big his eye is, 1 at rest.
  final double eyeScale;

  /// How far into a yawn his mouth is, 0 to 1. It hides the smile.
  final double yawn;

  /// The z's over him while he's asleep.
  final List<TortoiseZ> zs;

  /// How far his eye has moved on his head: he looks somewhere.
  final double eyeDx;

  /// See [eyeDx].
  final double eyeDy;

  /// The bubble over him while he thinks, or `null` for none.
  final TortoiseThought? thought;

  /// How far out his neck is, 0 to 1.
  final double reach;

  /// Which way he faces: 1 is right, -1 is left, and between them he's
  /// turning.
  final double facing;

  /// This pose with his head and eye somewhere else, for a small reaction
  /// on top of whatever he's doing.
  TortoisePose withHead({
    required double headDy,
    required double headNod,
    required double eyeOpen,
    double? eyeScale,
  }) => TortoisePose(
    dx: dx,
    dy: dy,
    rotation: rotation,
    scaleX: scaleX,
    scaleY: scaleY,
    backLegLift: backLegLift,
    frontLegLift: frontLegLift,
    headNod: headNod,
    headDx: headDx,
    shadowScale: shadowScale,
    stoneDx: stoneDx,
    stoneDy: stoneDy,
    stoneAngle: stoneAngle,
    happy: happy,
    cheeks: cheeks,
    tail: tail,
    shell: shell,
    headDy: headDy,
    eyeOpen: eyeOpen,
    eyeScale: eyeScale ?? this.eyeScale,
    yawn: yawn,
    zs: zs,
    eyeDx: eyeDx,
    eyeDy: eyeDy,
    thought: thought,
    reach: reach,
    facing: facing,
  );

  @override
  bool operator ==(Object other) =>
      other is TortoisePose &&
      other.dx == dx &&
      other.dy == dy &&
      other.rotation == rotation &&
      other.scaleX == scaleX &&
      other.scaleY == scaleY &&
      other.backLegLift == backLegLift &&
      other.frontLegLift == frontLegLift &&
      other.headNod == headNod &&
      other.headDx == headDx &&
      other.shadowScale == shadowScale &&
      _same(other.stoneDx, stoneDx) &&
      _same(other.stoneDy, stoneDy) &&
      _same(other.stoneAngle, stoneAngle) &&
      other.happy == happy &&
      other.cheeks == cheeks &&
      other.tail == tail &&
      other.shell == shell &&
      other.headDy == headDy &&
      other.eyeOpen == eyeOpen &&
      other.eyeScale == eyeScale &&
      other.yawn == yawn &&
      listEquals(other.zs, zs) &&
      other.eyeDx == eyeDx &&
      other.eyeDy == eyeDy &&
      other.thought == thought &&
      other.reach == reach &&
      other.facing == facing;

  @override
  int get hashCode => Object.hashAll([
    dx,
    dy,
    rotation,
    scaleX,
    scaleY,
    backLegLift,
    frontLegLift,
    headNod,
    headDx,
    shadowScale,
    ...stoneDx,
    ...stoneDy,
    ...stoneAngle,
    happy,
    cheeks,
    tail,
    shell,
    headDy,
    eyeOpen,
    eyeScale,
    yawn,
    ...zs,
    eyeDx,
    eyeDy,
    thought,
    reach,
    facing,
  ]);

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The three dances of the Story card's video (#316). The same dance
/// whatever the week was, so it's never a reward for a good one.
enum TortoiseDance {
  /// Sways side to side, the legs step in turn, the head nods.
  twoStep,

  /// A squash-and-stretch hop, the shadow shrinking as he lifts.
  hop,

  /// A fast side-to-side wiggle and a quick head shake.
  shimmy,
}

/// The pose [dance] has at [t], 0 to 1 over one loop. It is periodic:
/// `tortoiseDanceAt(d, 0) == tortoiseDanceAt(d, 1)` (to rounding), so the
/// clip loops without a jump. The stones sit higher, so they move a little
/// more than the shell, each a beat behind the one below.
TortoisePose tortoiseDanceAt(TortoiseDance dance, double t) {
  const tau = 2 * math.pi;
  double wave(double cycles, [double lag = 0]) =>
      math.sin(tau * (cycles * t - lag));
  double up(double v) => v > 0 ? v : 0;
  List<double> stones(double Function(int i) f) => [
    for (var i = 0; i < 3; i++) f(i),
  ];

  switch (dance) {
    case TortoiseDance.twoStep:
      // Three sways in the clip, each a left-right pair of steps.
      final sway = wave(3);
      return TortoisePose(
        dx: 1.6 * sway,
        rotation: 0.05 * sway,
        backLegLift: 2.4 * up(sway),
        frontLegLift: 2.4 * up(-sway),
        headNod: 0.1 * wave(6),
        stoneDx: stones((i) => (0.8 + 0.5 * i) * wave(3, 0.06 * (i + 1))),
        stoneAngle: stones((i) => (0.04 + 0.02 * i) * wave(3, 0.06 * (i + 1))),
      );
    case TortoiseDance.hop:
      // Two hops: crouch, lift, land.
      final s = wave(2);
      final air = up(s);
      final crouch = up(-s);
      return TortoisePose(
        dy: -9 * air,
        scaleY: 1 - 0.09 * crouch + 0.06 * air,
        scaleX: 1 + 0.07 * crouch - 0.04 * air,
        backLegLift: 3 * air,
        frontLegLift: 3 * air,
        shadowScale: 1 - 0.35 * air,
        stoneDy: stones((i) => -(1.2 + 0.8 * i) * up(wave(2, 0.07 * (i + 1)))),
        stoneAngle: stones((i) => (0.03 + 0.02 * i) * wave(2, 0.07 * (i + 1))),
      );
    case TortoiseDance.shimmy:
      final w = wave(8);
      return TortoisePose(
        dx: 1.2 * w,
        rotation: 0.025 * w,
        headDx: 1.3 * wave(12),
        stoneDx: stones((i) => (0.7 + 0.5 * i) * wave(8, 0.05 * (i + 1))),
        stoneAngle: stones((i) => (0.05 + 0.03 * i) * wave(16, 0.05 * i)),
      );
  }
}

/// A tortoise [size] tall in [pose], for a dance frame (#316). It leaves the
/// tail off by default, as it is while he dances. Not animated by itself:
/// whoever renders the clip drives [pose].
class PosedTortoise extends StatelessWidget {
  /// Creates a posed tortoise carrying [stones] of its three.
  const PosedTortoise({
    required this.pose,
    this.size = 120,
    this.stones = SteadyTortoise.maxStones,
    this.tail = false,
    this.semanticsLabel = 'A tortoise dancing',
    super.key,
  });

  /// The pose to draw.
  final TortoisePose pose;

  /// The height.
  final double size;

  /// How many stones it carries, 0 to 3.
  final int stones;

  /// Whether to draw the tail.
  final bool tail;

  /// What screen readers hear.
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      image: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: CustomPaint(
        size: Size(SteadyTortoise.widthFor(size), size),
        painter: _TortoisePainter(
          small: false,
          stones: stones,
          dropFrom: stones,
          drop: const AlwaysStoppedAnimation<double>(1),
          pose: pose,
          tail: tail,
        ),
      ),
    );
  }
}

/// The clear space a dance frame keeps around the tortoise, so a hop or a
/// sway isn't cut off: a fraction of its width on each side, and of its
/// height above and below.
const ({double side, double vertical}) tortoiseFramePadding = (
  side: 0.15,
  vertical: 0.2,
);

/// [dance] as [frames] see-through PNGs, one loop, for laying over a video.
/// Each is the tortoise [height] pixels tall, centred, with
/// [tortoiseFramePadding] around it.
Future<List<Uint8List>> renderTortoiseDanceFrames(
  TortoiseDance dance, {
  required double height,
  int frames = 72,
}) async {
  final width = SteadyTortoise.widthFor(height);
  final padded = Size(
    width * (1 + 2 * tortoiseFramePadding.side),
    height * (1 + 2 * tortoiseFramePadding.vertical),
  );
  final result = <Uint8List>[];
  for (var i = 0; i < frames; i++) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..translate(
        width * tortoiseFramePadding.side,
        height * tortoiseFramePadding.vertical,
      );
    _TortoisePainter(
      small: false,
      stones: SteadyTortoise.maxStones,
      dropFrom: SteadyTortoise.maxStones,
      drop: const AlwaysStoppedAnimation<double>(1),
      pose: tortoiseDanceAt(dance, i / frames),
      tail: false,
    ).paint(canvas, Size(width, height));
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      padded.width.ceil(),
      padded.height.ceil(),
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    result.add(png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes));
  }
  return result;
}

import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';

/// Charles meditating (#434): facing you, eyes closed, a small smile. The
/// craving flow's breathing exercises, and its square in the + sheet.
///
/// Decorative: screen readers skip it, so put the words beside it.
class MeditatingCharles extends StatelessWidget {
  /// Creates the drawing, [size] square.
  const MeditatingCharles({this.size = 170, super.key});

  /// Its width and height.
  final double size;

  @override
  Widget build(BuildContext context) =>
      _Cartoon(size: size, paint: _paintMeditatingCharles);
}

/// Charles's head, looking up at a speech bubble (#432): "Talk to Charles"
/// in the + sheet. Decorative, like [MeditatingCharles].
class TalkingCharles extends StatelessWidget {
  /// Creates the drawing, [size] square.
  const TalkingCharles({this.size = 34, super.key});

  /// Its width and height.
  final double size;

  @override
  Widget build(BuildContext context) =>
      _Cartoon(size: size, paint: _paintTalkingCharles);
}

/// Charles's face in a circle (#433): beside his replies in a chat, and on
/// the Friday nudge. Decorative, like [MeditatingCharles].
class CharlesFace extends StatelessWidget {
  /// Creates the face, [size] across.
  const CharlesFace({
    this.size = 34,
    this.lookUp = 0,
    this.eyeOpen = 1,
    super.key,
  });

  /// Its diameter.
  final double size;

  /// How far up he looks, in degrees: 0 is straight ahead.
  final double lookUp;

  /// How far open his eye is, 0 to 1.
  final double eyeOpen;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipOval(
      child: ColoredBox(
        color: SteadyColors.bgInputAlt,
        child: CustomPaint(
          size: Size.square(size),
          painter: _CartoonPainter(
            lookUp == 0 && eyeOpen == 1
                ? _paintCharlesFace
                : (canvas) => _paintCharlesFace(
                    canvas,
                    lookUp: lookUp,
                    eyeOpen: eyeOpen,
                  ),
          ),
        ),
      ),
    ),
  );
}

/// A blue dumbbell, tipped up (#432): "Log a workout" in the + sheet.
/// Decorative, like [MeditatingCharles].
class CartoonDumbbell extends StatelessWidget {
  /// Creates the drawing, [size] square.
  const CartoonDumbbell({this.size = 34, super.key});

  /// Its width and height.
  final double size;

  @override
  Widget build(BuildContext context) =>
      _Cartoon(size: size, paint: _paintDumbbell);
}

/// A smiling salad bowl (#432): "Create a meal" in the + sheet. Decorative,
/// like [MeditatingCharles].
class CartoonSaladBowl extends StatelessWidget {
  /// Creates the drawing, [size] square.
  const CartoonSaladBowl({this.size = 34, super.key});

  /// Its width and height.
  final double size;

  @override
  Widget build(BuildContext context) =>
      _Cartoon(size: size, paint: _paintSaladBowl);
}

/// A still drawing in a 64 by 64 space, scaled to [size].
class _Cartoon extends StatelessWidget {
  const _Cartoon({required this.size, required this.paint});

  final double size;
  final void Function(Canvas canvas) paint;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _CartoonPainter(paint),
    ),
  );
}

class _CartoonPainter extends CustomPainter {
  const _CartoonPainter(this.draw);

  final void Function(Canvas canvas) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.shortestSide / 64);
    draw(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CartoonPainter oldDelegate) => oldDelegate.draw != draw;
}

Paint _fill(Color color) => Paint()..color = color;

Paint _line(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeWidth = width;

Rect _oval(double cx, double cy, double rx, double ry) =>
    Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2);

/// A soft highlight: an oval turned [degrees].
void _shine(
  Canvas canvas,
  double cx,
  double cy,
  double rx,
  double ry,
  double degrees,
) {
  canvas
    ..save()
    ..translate(cx, cy)
    ..rotate(degrees * math.pi / 180)
    ..drawOval(_oval(0, 0, rx, ry), _fill(SteadyColors.mascotShellHighlight))
    ..restore();
}

/// A smile, or a closed eye: a shallow curve from left to right.
Path _curve(double x1, double x2, double y, double dip) => Path()
  ..moveTo(x1, y)
  ..quadraticBezierTo((x1 + x2) / 2, y + dip, x2, y);

void _paintMeditatingCharles(Canvas canvas) {
  canvas
    // The shell behind him, then his front.
    ..drawOval(_oval(32, 37, 21, 19), _fill(SteadyColors.mascotShellDeep))
    ..drawOval(_oval(32, 35.5, 19, 17), _fill(SteadyColors.accentTeal))
    ..drawOval(_oval(32, 42, 13.5, 14), _fill(SteadyColors.mascotBelly))
    // Arms, resting on his knees.
    ..drawPath(
      Path()
        ..moveTo(17, 34)
        ..cubicTo(11, 39, 10, 45, 14, 50)
        ..moveTo(47, 34)
        ..cubicTo(53, 39, 54, 45, 50, 50),
      _line(SteadyColors.mascotSage, 6.5),
    )
    // Crossed legs.
    ..drawOval(_oval(42, 55, 15, 5.5), _fill(SteadyColors.mascotOliveSage))
    ..drawOval(_oval(22, 56, 15, 5.5), _fill(SteadyColors.mascotSage))
    ..drawCircle(const Offset(32, 17), 13, _fill(SteadyColors.mascotSage));
  _shine(canvas, 26, 9.5, 3.6, 2, -30);
  canvas
    ..drawPath(_curve(23.5, 29.5, 16.5, 3), _line(SteadyColors.bgBase, 2))
    ..drawPath(_curve(34.5, 40.5, 16.5, 3), _line(SteadyColors.bgBase, 2))
    ..drawPath(_curve(28.8, 35.2, 21.5, 3.2), _line(SteadyColors.bgBase, 1.8));
}

/// Charles from the shoulders up, facing right.
void _paintCharlesHead(Canvas canvas, {double lookUp = 0, double eyeOpen = 1}) {
  canvas
    ..drawPath(
      Path()
        ..moveTo(2, 62)
        ..cubicTo(2, 44, 12, 36, 25, 37)
        ..lineTo(31, 62)
        ..close(),
      _fill(SteadyColors.accentTeal),
    )
    ..drawPath(
      Path()
        ..moveTo(20, 62)
        ..cubicTo(20, 53, 25, 48, 34, 48)
        ..lineTo(42, 62)
        ..close(),
      _fill(SteadyColors.mascotOliveSage),
    )
    // The head turns about the neck.
    ..save()
    ..translate(19, 40.4)
    ..rotate(-lookUp * math.pi / 180)
    ..translate(-19, -40.4)
    ..drawCircle(const Offset(33, 38), 18, _fill(SteadyColors.mascotSage));
  _shine(canvas, 25, 28, 5, 2.8, -32);
  // Looking up, his eye moves on his head too.
  final up = (lookUp / 7.5).clamp(0.0, 1.0);
  final eye = Offset(39 + 1.2 * up, 35 - 1.4 * up);
  if (eyeOpen <= 0.15) {
    canvas.drawPath(
      _curve(eye.dx - 5, eye.dx + 5, eye.dy, 4.6),
      _line(SteadyColors.bgBase, 2.6),
    );
  } else {
    canvas
      ..save()
      ..translate(eye.dx, eye.dy)
      ..scale(1, eyeOpen)
      ..drawCircle(Offset.zero, 3.6, _fill(SteadyColors.bgBase))
      ..drawCircle(
        const Offset(1.3, -1.3),
        1.3,
        _fill(SteadyColors.textPrimary),
      )
      ..restore();
  }
  canvas
    ..drawPath(
      _curve(32, 43.5, 44.5, 4.5),
      _line(SteadyColors.mascotSageDeep, 2.2),
    )
    ..restore();
}

/// Charles's head filling the 64 by 64 space: the 50 by 48 around it,
/// scaled up and centred.
void _paintCharlesFace(Canvas canvas, {double lookUp = 0, double eyeOpen = 1}) {
  canvas
    ..save()
    ..scale(64 / 50)
    ..translate(-4, -13);
  _paintCharlesHead(canvas, lookUp: lookUp, eyeOpen: eyeOpen);
  canvas.restore();
}

void _paintTalkingCharles(Canvas canvas) {
  _paintCharlesHead(canvas);
  canvas
    // The bubble, then its tail.
    ..drawRRect(
      RRect.fromLTRBR(38, 3, 63, 21, const Radius.circular(6)),
      _fill(SteadyColors.textPrimary),
    )
    ..drawPath(
      Path()
        ..moveTo(46, 20)
        ..lineTo(53, 20)
        ..lineTo(46, 27)
        ..close(),
      _fill(SteadyColors.textPrimary),
    );
  for (final x in [44.5, 50.5, 56.5]) {
    canvas.drawCircle(Offset(x, 12), 1.9, _fill(SteadyColors.mascotShellRim));
  }
}

void _paintDumbbell(Canvas canvas) {
  void bar(double x, double y, double w, double h, double r, Color color) =>
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        _fill(color),
      );

  canvas
    ..save()
    ..translate(32, 34)
    ..rotate(-24 * math.pi / 180)
    ..translate(-32, -34);
  bar(18, 30, 28, 8, 3, SteadyColors.textSecondary);
  bar(18, 30, 28, 3, 1.5, SteadyColors.textPrimary.withValues(alpha: 0.6));
  for (final x in [1.0, 55.0]) {
    bar(x, 26, 8, 16, 3.5, SteadyColors.mascotBlueDeep);
  }
  for (final x in [7.0, 44.0]) {
    bar(x, 18, 13, 32, 5, SteadyColors.steps);
    bar(x + 3, 22, 3, 13, 1.5, SteadyColors.mascotShellHighlight);
  }
  canvas.restore();
}

void _paintSaladBowl(Canvas canvas) {
  canvas
    // Two layers of leaves, a tomato and half an egg.
    ..drawPath(
      Path()
        ..moveTo(10, 31)
        ..cubicTo(5, 21, 12, 14, 20, 17)
        ..cubicTo(21, 9, 33, 8, 35, 16)
        ..cubicTo(42, 10, 52, 14, 50, 22)
        ..cubicTo(56, 23, 56, 29, 53, 31)
        ..close(),
      _fill(SteadyColors.mascotOliveSage),
    )
    ..drawPath(
      Path()
        ..moveTo(14, 31)
        ..cubicTo(12, 23, 19, 19, 25, 24)
        ..cubicTo(29, 17, 38, 19, 38, 26)
        ..cubicTo(43, 22, 49, 25, 48, 31)
        ..close(),
      _fill(SteadyColors.mascotSage),
    )
    ..drawCircle(const Offset(21, 25.5), 6, _fill(SteadyColors.protein))
    ..drawCircle(const Offset(43, 26), 6, _fill(SteadyColors.textPrimary))
    ..drawCircle(const Offset(43, 26), 3, _fill(SteadyColors.fat))
    // The foot, the bowl, its shaded side.
    ..drawRRect(
      RRect.fromLTRBR(23, 52, 41, 58, const Radius.circular(3)),
      _fill(SteadyColors.mascotShellRim),
    )
    ..drawPath(
      Path()
        ..moveTo(7, 32)
        ..lineTo(57, 32)
        ..cubicTo(57, 46, 47, 55, 32, 55)
        ..cubicTo(17, 55, 7, 46, 7, 32)
        ..close(),
      _fill(SteadyColors.accentTeal),
    )
    ..drawPath(
      Path()
        ..moveTo(57, 32)
        ..cubicTo(57, 46, 47, 55, 32, 55)
        ..cubicTo(29, 55, 26.3, 54.6, 23.8, 53.9)
        ..cubicTo(40, 53, 48, 44, 49, 32)
        ..close(),
      _fill(SteadyColors.mascotShellRim.withValues(alpha: 0.55)),
    )
    // The face, then the rim over the food.
    ..drawCircle(const Offset(25.5, 42), 2.1, _fill(SteadyColors.bgBase))
    ..drawCircle(const Offset(38.5, 42), 2.1, _fill(SteadyColors.bgBase))
    ..drawPath(_curve(28.5, 35.5, 45.5, 3.3), _line(SteadyColors.bgBase, 1.8))
    ..drawRRect(
      RRect.fromLTRBR(4, 29, 60, 35.5, const Radius.circular(3.25)),
      _fill(SteadyColors.accentTealHover),
    );
  _shine(canvas, 17, 41.5, 2.6, 5, -24);
}

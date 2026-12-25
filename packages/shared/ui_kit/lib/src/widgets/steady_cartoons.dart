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

void _paintMeditatingCharles(Canvas canvas) {
  // A closed eye or the smile: a shallow curve from left to right.
  Path curve(double x1, double x2, double y, double dip) => Path()
    ..moveTo(x1, y)
    ..quadraticBezierTo((x1 + x2) / 2, y + dip, x2, y);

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
    ..drawPath(curve(23.5, 29.5, 16.5, 3), _line(SteadyColors.bgBase, 2))
    ..drawPath(curve(34.5, 40.5, 16.5, 3), _line(SteadyColors.bgBase, 2))
    ..drawPath(curve(28.8, 35.2, 21.5, 3.2), _line(SteadyColors.bgBase, 1.8));
}

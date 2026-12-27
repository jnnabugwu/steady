import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/steady_palette.dart';

/// The landscape a cairn stands in (#492): sky, a hill, and the ground, which
/// is the screen's own color, so what follows it reads as standing on the
/// same ground.
///
/// As tall as [child], whose bottom edge is the ground. Spans the width it's
/// given; the sky carries on above it, for a list pulled down past its top.
class SteadyLandscape extends StatelessWidget {
  /// Creates the landscape behind [child].
  const SteadyLandscape({
    required this.child,
    this.hillHeight = lowHill,
    super.key,
  });

  /// What stands on the ground.
  final Widget child;

  /// How far the hill rises above the ground, at the left. From [highHill]
  /// it has room for something to stand on it.
  final double hillHeight;

  /// A hill in the distance.
  static const lowHill = 84.0;

  /// A hill tall enough for a finished week's cairn to stand on, above the
  /// new one.
  static const highHill = 176.0;

  /// The strip of ground under [child]'s bottom edge.
  static const groundDepth = 14.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.steadyColors;
    return CustomPaint(
      painter: _LandscapePainter(
        sky: colors.sky,
        hill: colors.hill,
        ground: colors.bgScreen,
        hillHeight: hillHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: groundDepth),
        child: child,
      ),
    );
  }
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter({
    required this.sky,
    required this.hill,
    required this.ground,
    required this.hillHeight,
  });

  final Color sky;
  final Color hill;
  final Color ground;
  final double hillHeight;

  /// How far the sky carries on above.
  static const _above = 1000.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final bottom = size.height;
    final g = bottom - SteadyLandscape.groundDepth;
    final h = hillHeight;
    canvas
      ..drawRect(Rect.fromLTRB(0, -_above, w, bottom), Paint()..color = sky)
      ..drawPath(
        Path()
          ..moveTo(0, g - h)
          ..cubicTo(w * .14, g - h * 1.08, w * .3, g - h * .98, w * .48, g - h)
          ..cubicTo(w * .68, g - h - 4, w * .8, g - h - 34, w, g - h - 28)
          ..lineTo(w, bottom)
          ..lineTo(0, bottom)
          ..close(),
        Paint()..color = hill,
      )
      ..drawPath(
        Path()
          ..moveTo(0, g + 4)
          ..cubicTo(w * .28, g - 6, w * .67, g + 12, w, g + 2)
          // A pixel past the edge, so no seam shows under it.
          ..lineTo(w, bottom + 1)
          ..lineTo(0, bottom + 1)
          ..close(),
        Paint()..color = ground,
      );
  }

  @override
  bool shouldRepaint(_LandscapePainter old) =>
      old.sky != sky ||
      old.hill != hill ||
      old.ground != ground ||
      old.hillHeight != hillHeight;
}

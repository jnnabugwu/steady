import 'package:shadcn_flutter/shadcn_flutter.dart';

// Internal painters shared by the Native Glass widgets. Not exported from
// `ui_kit.dart`: callers get the look through the widgets, not the paint.

/// Paints CSS's `box-shadow: inset 0 1px 0 <color>`: the sliver between the
/// surface's inner rounded rect (inside its 1px border) and the same rect
/// moved down 1px, so the highlight follows the top corners' curve. Flutter
/// has no inset shadow, so the glass widgets draw it with this as a
/// foreground painter.
class GlassHighlightPainter extends CustomPainter {
  /// Creates a highlight for a surface with outer corner [radius].
  const GlassHighlightPainter({required this.radius, required this.color});

  /// The surface's outer corner radius. A radius of at least half the
  /// shortest side gives a full pill or circle.
  final double radius;

  /// The highlight colour.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Inside the 1px border.
    final inner = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      Radius.circular(radius - 1),
    );
    final highlight = Path.combine(
      PathOperation.difference,
      Path()..addRRect(inner),
      Path()..addRRect(inner.shift(const Offset(0, 1))),
    );
    canvas.drawPath(highlight, Paint()..color = color);
  }

  @override
  bool shouldRepaint(GlassHighlightPainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.color != color;
}

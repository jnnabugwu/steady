import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';

/// Draws a sticker's shapes, in the drawing's own units ([view]).
///
/// A sticker is drawn twice: first with [edge] on, where every shape is
/// white and a little fatter, then in colour on top. Together the fat shapes
/// make the white die-cut edge, the same width whatever a part's scale.
class StickerPen {
  /// Creates a pen for one pass over a sticker.
  StickerPen(this._canvas, {required this.edge});

  /// The part of the drawing a sticker shows.
  static const Rect view = Rect.fromLTWH(-6, -8, 120, 106);

  /// The die-cut edge's width.
  static const double edgeWidth = 1.7;

  static const Color _white = SteadyColors.stickerWhite;

  final Canvas _canvas;

  /// Whether this pass draws the white edge.
  final bool edge;

  /// How big a unit is just now, for an edge that doesn't scale.
  double _scale = 1;

  void _fill(Path path, Color color, [ui.Shader? shader]) {
    if (edge) {
      _canvas
        ..drawPath(path, Paint()..color = _white)
        ..drawPath(path, _stroke(_white, 2 * edgeWidth / _scale));
    } else {
      _canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..shader = shader,
      );
    }
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color;

  /// An ellipse about ([x], [y]), turned by [turn] degrees.
  void oval(
    double x,
    double y,
    double rx,
    double ry,
    Color color, {
    double turn = 0,
  }) {
    void draw() => _fill(
      Path()..addOval(
        Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
      ),
      color,
    );
    turn == 0 ? draw() : this.turn(turn, x, y, draw);
  }

  /// A circle about ([x], [y]).
  void dot(double x, double y, double r, Color color) =>
      oval(x, y, r, r, color);

  /// A rounded box from its top left corner.
  void box(double x, double y, double w, double h, double r, Color color) =>
      _fill(
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(math.min(r, math.min(w, h) / 2)),
          ),
        ),
        color,
      );

  /// A filled shape, in SVG path notation.
  void shape(String d, Color color, {List<Color>? topToBottom}) {
    final path = stickerPath(d);
    final bounds = path.getBounds();
    _fill(
      path,
      color,
      topToBottom == null
          ? null
          : ui.Gradient.linear(
              bounds.topCenter,
              bounds.bottomCenter,
              topToBottom,
              const [0, 0.5, 1],
            ),
    );
  }

  /// A line with round ends, in SVG path notation.
  void line(String d, Color color, double width) => _canvas.drawPath(
    stickerPath(d),
    _stroke(edge ? _white : color, width + (edge ? 2 * edgeWidth / _scale : 0)),
  );

  /// Draws [draw] moved by ([dx], [dy]) and scaled by [k]; [flip] mirrors it
  /// left to right first.
  void at(
    double dx,
    double dy,
    VoidCallback draw, {
    double k = 1,
    bool flip = false,
  }) {
    final before = _scale;
    _canvas
      ..save()
      ..translate(dx, dy)
      ..scale(flip ? -k : k, k);
    _scale = before * k;
    draw();
    _scale = before;
    _canvas.restore();
  }

  /// Draws [draw] turned by [degrees] about ([x], [y]).
  void turn(double degrees, double x, double y, VoidCallback draw) {
    _canvas
      ..save()
      ..translate(x, y)
      ..rotate(degrees * math.pi / 180)
      ..translate(-x, -y);
    draw();
    _canvas.restore();
  }
}

final _paths = <String, Path>{};

/// The path [d] describes: SVG's notation, with the commands the stickers
/// use (M L H V Q T C A and Z, absolute or relative). Kept once read, since
/// stickers are drawn again and again.
@visibleForTesting
Path stickerPath(String d) => _paths[d] ??= _read(d);

final _token = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)');

Path _read(String d) {
  final tokens = [for (final match in _token.allMatches(d)) match[0]!];
  final path = Path();
  var i = 0;
  var x = 0.0;
  var y = 0.0;
  var startX = 0.0;
  var startY = 0.0;
  // The last quadratic control point, which T reflects.
  double? controlX;
  double? controlY;
  var command = '';
  double next() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (RegExp('[A-Za-z]').hasMatch(tokens[i])) command = tokens[i++];
    final relative = command == command.toLowerCase();
    final fromX = relative ? x : 0.0;
    final fromY = relative ? y : 0.0;
    double? newControlX;
    double? newControlY;
    switch (command.toUpperCase()) {
      case 'M':
        x = fromX + next();
        y = fromY + next();
        startX = x;
        startY = y;
        path.moveTo(x, y);
        // More pairs after a move are lines.
        command = relative ? 'l' : 'L';
      case 'L':
        x = fromX + next();
        y = fromY + next();
        path.lineTo(x, y);
      case 'H':
        x = fromX + next();
        path.lineTo(x, y);
      case 'V':
        y = fromY + next();
        path.lineTo(x, y);
      case 'Q':
        newControlX = fromX + next();
        newControlY = fromY + next();
        x = fromX + next();
        y = fromY + next();
        path.quadraticBezierTo(newControlX, newControlY, x, y);
      case 'T':
        newControlX = 2 * x - (controlX ?? x);
        newControlY = 2 * y - (controlY ?? y);
        x = fromX + next();
        y = fromY + next();
        path.quadraticBezierTo(newControlX, newControlY, x, y);
      case 'C':
        final x1 = fromX + next();
        final y1 = fromY + next();
        final x2 = fromX + next();
        final y2 = fromY + next();
        x = fromX + next();
        y = fromY + next();
        path.cubicTo(x1, y1, x2, y2, x, y);
      case 'A':
        final radius = Radius.elliptical(next(), next());
        final rotation = next();
        final large = next() == 1;
        final clockwise = next() == 1;
        x = fromX + next();
        y = fromY + next();
        path.arcToPoint(
          Offset(x, y),
          radius: radius,
          rotation: rotation,
          largeArc: large,
          clockwise: clockwise,
        );
      case 'Z':
        path.close();
        x = startX;
        y = startY;
      default:
        throw FormatException('Not a sticker path command', d);
    }
    controlX = newControlX;
    controlY = newControlY;
  }
  return path;
}

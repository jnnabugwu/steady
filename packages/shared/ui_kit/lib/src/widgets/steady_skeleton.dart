import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';
import 'package:ui_kit/src/widgets/glass_card.dart';

/// Placeholder blocks in the shape of content that's coming
/// (`docs/ux_practices.md`, "Skeletons"), so nothing jumps when it
/// arrives. shadcn_flutter 0.0.55 has no skeleton widget; this is Steady's.
///
/// - [SteadySkeleton.box]: a rounded block (a tile, an image, a button).
/// - [SteadySkeleton.line]: a line of text, at the width text tends to
///   have ([widthFactor]), not always full width.
/// - [SteadySkeleton.circle]: an avatar, an icon or a ring.
/// - [SteadySkeleton.card]: a `GlassCard` holding a title and [lines]
///   text lines, or any blocks given as its [child].
///
/// Blocks are [SteadyPalette.placeholder] with a slow shimmer, one sweep
/// every [SteadyShimmer.period]. Blocks under the same [SteadyShimmer]
/// sweep together, as one band across that area; a block or card with no
/// [SteadyShimmer] above it brings its own. With Reduce Motion on
/// (`MediaQuery.disableAnimationsOf`) the blocks are static.
///
/// A skeleton is decoration: it's hidden from VoiceOver
/// ([ExcludeSemantics]). The progress bar beside it carries the
/// semantics.
class SteadySkeleton extends StatelessWidget {
  /// A rounded block, [width] by [height], with corner [radius]. A `null`
  /// dimension takes the most the parent allows, so give [height] inside a
  /// column.
  const SteadySkeleton.box({
    this.width,
    this.height,
    this.radius = SteadyRadii.tile,
    super.key,
  }) : _shape = _SkeletonShape.box,
       widthFactor = 1,
       lines = 0,
       padding = null,
       child = null;

  /// A line of text, [height] tall with fully rounded ends: [width] wide,
  /// or [widthFactor] of the width the parent allows.
  const SteadySkeleton.line({
    this.width,
    this.widthFactor = 1,
    this.height = lineHeight,
    super.key,
  }) : assert(
         widthFactor > 0 && widthFactor <= 1,
         'widthFactor runs from 0 (exclusive) to 1.',
       ),
       _shape = _SkeletonShape.line,
       radius = 0,
       lines = 0,
       padding = null,
       child = null;

  /// A circle [diameter] across.
  const SteadySkeleton.circle({required double diameter, super.key})
    : _shape = _SkeletonShape.circle,
      width = diameter,
      height = diameter,
      radius = diameter / 2,
      widthFactor = 1,
      lines = 0,
      padding = null,
      child = null;

  /// A `GlassCard` (same fill, border, radius and default padding) holding
  /// placeholder content: [child] if given, otherwise a short title line
  /// and [lines] text lines of varying widths.
  const SteadySkeleton.card({
    this.lines = 2,
    this.padding,
    this.child,
    super.key,
  }) : assert(lines >= 0, 'A card skeleton has zero or more lines.'),
       _shape = _SkeletonShape.card,
       width = null,
       height = null,
       radius = SteadyRadii.card,
       widthFactor = 1;

  final _SkeletonShape _shape;

  /// The block's width; `null` takes the width the parent allows (times
  /// [widthFactor] for a line).
  final double? width;

  /// The block's height; `null` takes the height the parent allows.
  final double? height;

  /// The corner radius (a line's ends are always fully rounded).
  final double radius;

  /// For a line with no [width]: its share of the width the parent allows.
  final double widthFactor;

  /// For a card with no [child]: how many text lines under the title.
  final int lines;

  /// For a card: space inside its border; the `GlassCard` default (18)
  /// when `null`.
  final EdgeInsetsGeometry? padding;

  /// For a card: the blocks it holds, in place of the title and [lines].
  final Widget? child;

  /// A text line's height.
  static const double lineHeight = 12;

  /// The widths a card's text lines take, in turn: the uneven edge real
  /// text has.
  static const List<double> lineWidths = [0.92, 0.74, 0.84, 0.6];

  @override
  Widget build(BuildContext context) {
    final content = switch (_shape) {
      _SkeletonShape.card => GlassCard(
        padding: padding,
        child: SteadyShimmer.ensure(
          context,
          child:
              child ??
              SizedBox(
                width: double.infinity,
                child: _DefaultCardLines(lines: lines),
              ),
        ),
      ),
      _SkeletonShape.line when width == null => FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: widthFactor,
        child: _block(context),
      ),
      _ => _block(context),
    };
    return ExcludeSemantics(child: content);
  }

  Widget _block(BuildContext context) => SteadyShimmer.ensure(
    context,
    child: _SkeletonBlock(
      width: width,
      height: height,
      // A line's ends are fully rounded.
      radius: _shape == _SkeletonShape.line
          ? (height ?? lineHeight) / 2
          : radius,
      circle: _shape == _SkeletonShape.circle,
    ),
  );
}

enum _SkeletonShape { box, line, circle, card }

/// A card skeleton's default content: a title, then [lines] text lines.
class _DefaultCardLines extends StatelessWidget {
  const _DefaultCardLines({required this.lines});

  final int lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SteadySkeleton.line(widthFactor: 0.4, height: 14),
        for (var i = 0; i < lines; i++) ...[
          SizedBox(height: i == 0 ? 16 : 10),
          SteadySkeleton.line(
            widthFactor:
                SteadySkeleton.lineWidths[i % SteadySkeleton.lineWidths.length],
          ),
        ],
      ],
    );
  }
}

/// One shimmer sweep shared by every skeleton block below it: the band
/// crosses this widget's whole area once every [period], so blocks side
/// by side (or in different cards) shimmer as one. Static with Reduce
/// Motion on.
///
/// `SteadyLoading` puts one around its skeleton; a screen composing its
/// own skeleton from several cards can too. Skeleton blocks with none
/// above them bring their own.
class SteadyShimmer extends StatefulWidget {
  /// Creates a shimmer area around [child].
  const SteadyShimmer({required this.child, super.key});

  /// The skeleton blocks (and anything else) inside the area.
  final Widget child;

  /// How long one sweep takes.
  static const period = Duration(milliseconds: 1500);

  /// Wraps [child] in a [SteadyShimmer] unless [context] already has one
  /// above it.
  static Widget ensure(BuildContext context, {required Widget child}) =>
      context.dependOnInheritedWidgetOfExactType<_ShimmerScope>() == null
      ? SteadyShimmer(child: child)
      : child;

  @override
  State<SteadyShimmer> createState() => _SteadyShimmerState();
}

class _SteadyShimmerState extends State<SteadyShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: SteadyShimmer.period,
  );
  final GlobalKey _area = GlobalKey();

  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_still) {
      _sweep
        ..stop()
        ..value = 0;
    } else if (!_sweep.isAnimating) {
      // The repeat never completes; its future is dropped on purpose.
      _sweep.repeat().ignore();
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  RenderBox? _areaBox() =>
      _area.currentContext?.findRenderObject() as RenderBox?;

  @override
  Widget build(BuildContext context) {
    return _ShimmerScope(
      sweep: _still ? null : _sweep,
      area: _areaBox,
      child: _ShimmerArea(key: _area, child: widget.child),
    );
  }
}

/// A plain box marking the shimmer's area, so blocks can find where they
/// sit inside it.
class _ShimmerArea extends SingleChildRenderObjectWidget {
  const _ShimmerArea({required super.child, super.key});

  @override
  RenderProxyBox createRenderObject(BuildContext context) => RenderProxyBox();
}

class _ShimmerScope extends InheritedWidget {
  const _ShimmerScope({
    required this.sweep,
    required this.area,
    required super.child,
  });

  /// The sweep, 0 to 1, or `null` when static (Reduce Motion).
  final Animation<double>? sweep;

  /// The area the band crosses.
  final RenderBox? Function() area;

  @override
  bool updateShouldNotify(_ShimmerScope oldWidget) => sweep != oldWidget.sweep;
}

class _SkeletonBlock extends LeafRenderObjectWidget {
  const _SkeletonBlock({
    required this.width,
    required this.height,
    required this.radius,
    required this.circle,
  });

  final double? width;
  final double? height;
  final double radius;
  final bool circle;

  @override
  _RenderSkeletonBlock createRenderObject(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ShimmerScope>();
    return _RenderSkeletonBlock(
      width: width,
      height: height,
      radius: radius,
      circle: circle,
      colors: context.steadyColors,
      sweep: scope?.sweep,
      area: scope?.area,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSkeletonBlock renderObject,
  ) {
    final scope = context.dependOnInheritedWidgetOfExactType<_ShimmerScope>();
    renderObject
      ..width = width
      ..height = height
      ..radius = radius
      ..circle = circle
      ..colors = context.steadyColors
      ..sweep = scope?.sweep
      ..area = scope?.area;
  }
}

class _RenderSkeletonBlock extends RenderBox {
  _RenderSkeletonBlock({
    required this._width,
    required this._height,
    required this._radius,
    required this._circle,
    required this._colors,
    required this._sweep,
    required this._area,
  });

  double? get width => _width;
  double? _width;
  set width(double? value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  double? get height => _height;
  double? _height;
  set height(double? value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  double get radius => _radius;
  double _radius;
  set radius(double value) {
    if (value == _radius) return;
    _radius = value;
    markNeedsPaint();
  }

  bool get circle => _circle;
  bool _circle;
  set circle(bool value) {
    if (value == _circle) return;
    _circle = value;
    markNeedsPaint();
  }

  SteadyPalette get colors => _colors;
  SteadyPalette _colors;
  set colors(SteadyPalette value) {
    if (value == _colors) return;
    _colors = value;
    markNeedsPaint();
  }

  Animation<double>? get sweep => _sweep;
  Animation<double>? _sweep;
  set sweep(Animation<double>? value) {
    if (value == _sweep) return;
    if (attached) _sweep?.removeListener(markNeedsPaint);
    _sweep = value;
    if (attached) _sweep?.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  RenderBox? Function()? get area => _area;
  RenderBox? Function()? _area;
  set area(RenderBox? Function()? value) {
    _area = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _sweep?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _sweep?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    double resolve(double? given, double max) =>
        given ?? (max.isFinite ? max : 0);
    return constraints.constrain(
      Size(
        resolve(_width, constraints.maxWidth),
        resolve(_height, constraints.maxHeight),
      ),
    );
  }

  @override
  bool hitTestSelf(Offset position) => false;

  @override
  void paint(PaintingContext context, Offset offset) {
    final rect = offset & size;
    final shape = _circle
        ? RRect.fromRectAndRadius(rect, Radius.circular(size.shortestSide / 2))
        : RRect.fromRectAndRadius(
            rect,
            Radius.circular(math.min(_radius, size.shortestSide / 2)),
          );
    final canvas = context.canvas
      ..drawRRect(shape, Paint()..color = _colors.placeholder);

    final band = _bandRect(offset);
    if (band == null) return;
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = LinearGradient(
          colors: [
            _colors.shimmer.withValues(alpha: 0),
            _colors.shimmer,
            _colors.shimmer.withValues(alpha: 0),
          ],
        ).createShader(band),
    );
  }

  /// Where the shimmer's band is, in this block's paint coordinates, or
  /// `null` when there's no sweep (static) or the area isn't laid out.
  Rect? _bandRect(Offset offset) {
    final sweep = _sweep;
    final area = _area?.call();
    if (sweep == null || area == null || !area.attached || !area.hasSize) {
      return null;
    }
    final origin = localToGlobal(Offset.zero, ancestor: area);
    final areaWidth = area.size.width;
    final bandWidth = math.max(areaWidth * 0.4, 96).toDouble();
    // The band's left edge travels from fully left of the area to fully
    // right of it.
    final left = -bandWidth + (areaWidth + bandWidth) * sweep.value;
    return Rect.fromLTWH(
      offset.dx - origin.dx + left,
      offset.dy,
      bandWidth,
      size.height,
    );
  }
}

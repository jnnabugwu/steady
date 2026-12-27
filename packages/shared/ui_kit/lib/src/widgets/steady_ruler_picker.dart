import 'dart:async';

import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/steady_palette.dart';

/// A number picked on a sliding ruler: the value large above, and a ruler
/// under a fixed centre line that the person drags or flicks. Made for a
/// weight ("284.4 lbs"), and works for any value with a fixed step.
///
/// - The ruler snaps to a tick: a flick coasts, then settles on the
///   nearest one, so the value is always a whole number of [step]s
///   from [min].
/// - The value is the tick under the line, checked every frame the ruler
///   moves; each time it changes, a selection haptic plays and [onChanged]
///   is called. A fast flick can pass several ticks in one frame: that's one
///   change, one haptic, since several in the same frame would land as one
///   anyway, and the values in between were never on screen.
/// - Every [majorEvery] ticks is a longer tick (with the defaults, each
///   whole pound).
/// - The ruler's ends fade out.
/// - VoiceOver reads it as an adjustable slider: [label], then the value
///   with its [unit]; swiping up or down moves one tick.
///
/// The unit is fixed by the caller: there's no imperial/metric switch.
///
/// A new [value] from the parent moves the ruler to it, unless the person
/// is dragging it.
class SteadyRulerPicker extends StatefulWidget {
  /// Creates a ruler from [min] to [max] in steps of [step], at [value].
  const SteadyRulerPicker({
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.label,
    this.step = 0.1,
    this.majorEvery = 10,
    this.unit,
    super.key,
  }) : assert(max > min, 'SteadyRulerPicker needs max above min.'),
       assert(step > 0, 'SteadyRulerPicker needs a positive step.'),
       assert(majorEvery > 0, 'SteadyRulerPicker needs majorEvery above 0.');

  /// The value shown. Snapped to the nearest tick and clamped to
  /// [min]..[max].
  final double value;

  /// The ruler's first tick.
  final double min;

  /// The ruler's last tick.
  final double max;

  /// The distance in value between two ticks, e.g. 0.1. The value is shown
  /// with as many decimals as [step] has.
  final double step;

  /// How many ticks apart the long ticks are: 10 at a 0.1 step puts one on
  /// each whole number.
  final int majorEvery;

  /// Shown after the value ("lbs") and read with it. `null` shows the
  /// number alone.
  final String? unit;

  /// What VoiceOver calls the picker, e.g. "Current weight".
  final String label;

  /// Called with the new value each time the ruler passes a tick.
  final ValueChanged<double> onChanged;

  /// Space between two ticks.
  static const double tickSpacing = 9;

  /// Height of a short tick.
  static const double minorTickHeight = 28;

  /// Height of a long tick.
  static const double majorTickHeight = 48;

  /// Height of the centre line, and of the ruler.
  static const double indicatorHeight = 68;

  /// The value's text style: SF Pro Display, 56px, bold, tabular figures
  /// so the digits don't shift as they change.
  static TextStyle valueStyle(BuildContext context) => TextStyle(
    fontFamily: SteadyType.displayFontFamily,
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 56,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.2,
    height: 1.1,
    color: context.steadyColors.textPrimary,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  /// The unit's text style, after the value.
  static TextStyle unitStyle(BuildContext context) => TextStyle(
    fontFamily: SteadyType.displayFontFamily,
    fontFamilyFallback: SteadyType.fontFamilyFallback,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: context.steadyColors.textSecondary,
  );

  @override
  State<SteadyRulerPicker> createState() => _SteadyRulerPickerState();
}

class _SteadyRulerPickerState extends State<SteadyRulerPicker> {
  late ScrollController _controller;
  late int _index;
  bool _dragging = false;

  int get _tickCount => ((widget.max - widget.min) / widget.step).round() + 1;

  int get _decimals {
    final text = widget.step.toString();
    final dot = text.indexOf('.');
    if (dot == -1 || text.contains('e')) return 0;
    final fraction = text.substring(dot + 1);
    return fraction == '0' ? 0 : fraction.length;
  }

  int _indexOf(double value) =>
      ((value - widget.min) / widget.step).round().clamp(0, _tickCount - 1);

  double _valueAt(int index) => double.parse(
    (widget.min + index * widget.step).toStringAsFixed(_decimals),
  );

  String _format(int index) => _valueAt(index).toStringAsFixed(_decimals);

  @override
  void initState() {
    super.initState();
    _index = _indexOf(widget.value);
    _controller = ScrollController(
      initialScrollOffset: _index * SteadyRulerPicker.tickSpacing,
    )..addListener(_onScroll);
  }

  @override
  void didUpdateWidget(SteadyRulerPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = _indexOf(widget.value);
    if (index == _index || _dragging) return;
    _index = index;
    if (_controller.hasClients) {
      _controller.jumpTo(index * SteadyRulerPicker.tickSpacing);
    }
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    final index = (_controller.offset / SteadyRulerPicker.tickSpacing)
        .round()
        .clamp(0, _tickCount - 1);
    if (index == _index) return;
    setState(() => _index = index);
    unawaited(HapticFeedback.selectionClick());
    widget.onChanged(_valueAt(index));
  }

  /// The settling curve stops within the scroll tolerance of a tick, a
  /// fraction of a pixel away; once scrolling ends, close that gap so the
  /// tick sits exactly under the centre line.
  void _alignToTick() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final position = _controller.position;
      if (position.isScrollingNotifier.value) return;
      final target = _index * SteadyRulerPicker.tickSpacing;
      if (position.pixels != target) _controller.jumpTo(target);
    });
  }

  void _moveBy(int ticks) {
    final index = (_index + ticks).clamp(0, _tickCount - 1);
    if (index == _index || !_controller.hasClients) return;
    _controller.jumpTo(index * SteadyRulerPicker.tickSpacing);
  }

  String _spoken(int index) {
    final unit = widget.unit;
    return unit == null ? _format(index) : '${_format(index)} $unit';
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    return Semantics(
      container: true,
      slider: true,
      label: widget.label,
      value: _spoken(_index),
      increasedValue: _index < _tickCount - 1 ? _spoken(_index + 1) : null,
      decreasedValue: _index > 0 ? _spoken(_index - 1) : null,
      onIncrease: _index < _tickCount - 1 ? () => _moveBy(1) : null,
      onDecrease: _index > 0 ? () => _moveBy(-1) : null,
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 24,
          children: [
            Text.rich(
              key: const Key('rulerPickerValue'),
              TextSpan(
                children: [
                  TextSpan(
                    text: _format(_index),
                    style: SteadyRulerPicker.valueStyle(context),
                  ),
                  if (unit != null)
                    TextSpan(
                      text: ' $unit',
                      style: SteadyRulerPicker.unitStyle(context),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: SteadyRulerPicker.indicatorHeight,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  return NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollStartNotification) {
                        _dragging = notification.dragDetails != null;
                      } else if (notification is ScrollEndNotification) {
                        _dragging = false;
                        _alignToTick();
                      }
                      return false;
                    },
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: ShaderMask(
                              blendMode: BlendMode.dstIn,
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  Color(0x00FFFFFF),
                                  Color(0xFFFFFFFF),
                                  Color(0xFFFFFFFF),
                                  Color(0x00FFFFFF),
                                ],
                                stops: [0, 0.22, 0.78, 1],
                              ).createShader(bounds),
                              child: CustomPaint(
                                painter: _RulerPainter(
                                  colors: context.steadyColors,
                                  controller: _controller,
                                  tickCount: _tickCount,
                                  majorEvery: widget.majorEvery,
                                  majorOffset: _majorOffset,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SingleChildScrollView(
                          key: const Key('rulerPickerScroll'),
                          controller: _controller,
                          scrollDirection: Axis.horizontal,
                          physics: const _SnapToTickPhysics(
                            spacing: SteadyRulerPicker.tickSpacing,
                          ),
                          child: SizedBox(
                            width:
                                (_tickCount - 1) *
                                    SteadyRulerPicker.tickSpacing +
                                width,
                            height: SteadyRulerPicker.indicatorHeight,
                          ),
                        ),
                        const Positioned.fill(
                          child: IgnorePointer(
                            child: Center(child: _CentreLine()),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Which tick index the long ticks count from, so they land on whole
  /// multiples of `step * majorEvery` (each whole pound), not on every
  /// tenth tick from [SteadyRulerPicker.min].
  int get _majorOffset {
    final firstTick = (widget.min / widget.step).round();
    return (-firstTick) % widget.majorEvery;
  }
}

/// The fixed line the ruler slides under: [SteadyColors.accentTeal], as
/// tall as the ruler.
class _CentreLine extends StatelessWidget {
  const _CentreLine();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('rulerPickerCentreLine'),
      width: 3,
      height: SteadyRulerPicker.indicatorHeight,
      decoration: BoxDecoration(
        color: context.steadyColors.accentTeal,
        borderRadius: BorderRadius.circular(1.5),
      ),
    );
  }
}

/// Draws only the ticks in view, bottom-aligned, as the ruler scrolls.
class _RulerPainter extends CustomPainter {
  _RulerPainter({
    required this.colors,
    required this.controller,
    required this.tickCount,
    required this.majorEvery,
    required this.majorOffset,
  }) : super(repaint: controller);

  final SteadyPalette colors;
  final ScrollController controller;
  final int tickCount;
  final int majorEvery;
  final int majorOffset;

  late final Paint _minor = Paint()
    ..color = colors.textMuted
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round;

  late final Paint _major = Paint()
    ..color = colors.textSecondary
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final offset = controller.hasClients ? controller.offset : 0.0;
    const spacing = SteadyRulerPicker.tickSpacing;
    final centre = size.width / 2;
    // Tick i sits at centre + i * spacing - offset.
    final first = math.max(0, ((offset - centre) / spacing).floor());
    final last = math.min(tickCount - 1, ((offset + centre) / spacing).ceil());
    for (var i = first; i <= last; i++) {
      final x = centre + i * spacing - offset;
      final major = (i - majorOffset) % majorEvery == 0;
      final height = major
          ? SteadyRulerPicker.majorTickHeight
          : SteadyRulerPicker.minorTickHeight;
      canvas.drawLine(
        Offset(x, size.height - 1),
        Offset(x, size.height - height),
        major ? _major : _minor,
      );
    }
  }

  @override
  bool shouldRepaint(_RulerPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.tickCount != tickCount ||
      oldDelegate.majorEvery != majorEvery ||
      oldDelegate.majorOffset != majorOffset ||
      oldDelegate.controller != controller;
}

/// Lets a flick coast, then settles on a tick: the friction
/// simulation's resting point is rounded to the nearest tick, and the
/// ruler slows to stop there (the approach of Flutter's
/// `FixedExtentScrollPhysics`).
class _SnapToTickPhysics extends ScrollPhysics {
  const _SnapToTickPhysics({required this.spacing, super.parent});

  final double spacing;

  @override
  _SnapToTickPhysics applyTo(ScrollPhysics? ancestor) => _SnapToTickPhysics(
    spacing: spacing,
    parent: buildParent(const BouncingScrollPhysics().applyTo(ancestor)),
  );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final tolerance = toleranceFor(position);
    // Out of range (a bounce at an end): let the parent bring it back.
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final coast = super.createBallisticSimulation(position, velocity);
    final resting = (coast?.x(double.infinity) ?? position.pixels).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    final target = ((resting / spacing).round() * spacing).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (velocity.abs() < tolerance.velocity &&
        (target - position.pixels).abs() < tolerance.distance) {
      return null;
    }
    final current = (position.pixels / spacing).round() * spacing;
    if (target == current || velocity.abs() < tolerance.velocity) {
      return SpringSimulation(
        spring,
        position.pixels,
        target,
        velocity,
        tolerance: tolerance,
      );
    }
    return FrictionSimulation.through(
      position.pixels,
      target,
      velocity,
      tolerance.velocity * velocity.sign,
    );
  }
}

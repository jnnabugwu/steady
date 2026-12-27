import 'dart:async';
import 'dart:math' as math;

import 'package:cravings_presentation/src/breathing_exercise.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

/// A breathing exercise with Charles (#434): the step ("Breathe in"), a
/// count, the time left, and a shape that moves with the breath. "Skip" and
/// "Done early" are always there.
///
/// The line at the top, [pictureLine], keeps the guided imagery this
/// replaced: picturing somewhere else is what has evidence for easing a
/// craving in the moment (docs/research/craving_support.md §2, moderate,
/// from lab studies). Paced breathing for food cravings isn't covered
/// there, and nobody has tested the mix, so no claim is made that it works.
///
/// **Reduced motion** (`MediaQuery.disableAnimationsOf`): nothing moves. The
/// circle keeps one size, and the box lights the current side instead of
/// moving a dot. The words and the count still lead.
///
/// **Screen readers**: each step is announced as it starts, in two words at
/// most, so one has finished before the next. The count is silent, and
/// focusing the progress line reads the time left in 15-second steps.
///
/// **Haptics**: a light tap at each step, for eyes closed. iOS's own System
/// Haptics switch turns it off.
///
/// **Leaving the app** pauses it, and coming back carries on from there.
class CravingBreather extends StatefulWidget {
  /// Creates the breather. [onEnded] is called once: when it runs out, or
  /// on "Skip" or "Done early".
  const CravingBreather({
    required this.exercise,
    required this.onEnded,
    super.key,
  });

  /// What both exercises ask for while breathing.
  static const pictureLine = 'Picture a calm place while you breathe.';

  /// Which exercise.
  final BreathingExercise exercise;

  /// Called once when it ends, however it ends.
  final VoidCallback onEnded;

  @override
  State<CravingBreather> createState() => _CravingBreatherState();
}

class _CravingBreatherState extends State<CravingBreather>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // A Ticker, not an AnimationController: a controller runs 20 times faster
  // under reduced motion, and this clock has to keep real time.
  late final Ticker _ticker = createTicker(_onTick);

  /// Time breathed before the last pause.
  Duration _banked = Duration.zero;

  /// Time breathed in all. The shape repaints from it on every frame.
  final ValueNotifier<Duration> _elapsed = ValueNotifier(Duration.zero);

  late BreathMoment _moment = widget.exercise.at(Duration.zero);
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker.start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _announceStep();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_ended) return;
    if (state == AppLifecycleState.resumed) {
      if (!_ticker.isActive) _ticker.start();
    } else if (_ticker.isActive) {
      _banked = _elapsed.value;
      _ticker.stop();
    }
  }

  void _onTick(Duration sinceStart) {
    if (_ended) return;
    final elapsed = _banked + sinceStart;
    _elapsed.value = elapsed;
    if (elapsed >= widget.exercise.total) {
      _end();
      return;
    }
    final moment = widget.exercise.at(elapsed);
    if (moment.readsLike(_moment)) return;
    final newStep =
        moment.round != _moment.round || moment.stepIndex != _moment.stepIndex;
    setState(() => _moment = moment);
    if (newStep) {
      unawaited(HapticFeedback.lightImpact());
      _announceStep();
    }
  }

  /// Says the current step, only while a screen reader is on.
  void _announceStep() {
    if (!MediaQuery.accessibleNavigationOf(context)) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        _moment.step.label,
        Directionality.of(context),
      ),
    );
  }

  void _end() {
    if (_ended) return;
    _ended = true;
    _ticker.stop();
    widget.onEnded();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final left = _moment.secondsLeft;
    final clock = '${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}';
    final roundLine =
        '${widget.exercise.roundName} ${_moment.round} of '
        '${BreathingExercise.rounds}';
    // Rounded up to 15 seconds, so focusing it gives a calm estimate.
    final spokenSeconds = ((left + 14) ~/ 15) * 15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Text(
                    CravingBreather.pictureLine,
                    textAlign: TextAlign.center,
                    style: context.steadyType.body,
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ExcludeSemantics(
                      child: SizedBox.square(
                        // Leaves room for the words on a small iPhone.
                        dimension: math.min(300, constraints.maxHeight * 0.5),
                        child: CustomPaint(
                          key: const Key('cravingBreatherShape'),
                          painter: switch (widget.exercise) {
                            BreathingExercise.inAndOut => BreathCirclePainter(
                              colors: context.steadyColors,
                              exercise: widget.exercise,
                              elapsed: _elapsed,
                              still: still,
                            ),
                            BreathingExercise.box => BreathBoxPainter(
                              colors: context.steadyColors,
                              exercise: widget.exercise,
                              elapsed: _elapsed,
                              still: still,
                            ),
                          },
                          child: const FractionallySizedBox(
                            widthFactor: 0.5,
                            heightFactor: 0.5,
                            child: FittedBox(child: MeditatingCharles()),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Semantics(
                    container: true,
                    header: true,
                    child: Text(
                      _moment.step.label,
                      key: const Key('cravingBreatherStep'),
                      textAlign: TextAlign.center,
                      style: context.steadyType.headline,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(
                    child: Text(
                      '${_moment.count}',
                      key: const Key('cravingBreatherCount'),
                      textAlign: TextAlign.center,
                      style: context.steadyType.metricValue.copyWith(
                        color: context.steadyColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    container: true,
                    label: '$roundLine, about $spokenSeconds seconds left',
                    child: ExcludeSemantics(
                      child: Text(
                        '$roundLine · $clock left',
                        key: const Key('cravingBreatherProgress'),
                        textAlign: TextAlign.center,
                        style: context.steadyType.body.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: GhostButton(
                  key: const Key('cravingBreatherSkip'),
                  onPressed: _end,
                  child: const Center(child: Text('Skip')),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlineButton(
                  key: const Key('cravingBreatherDoneEarly'),
                  onPressed: _end,
                  child: const Center(child: Text('Done early')),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A circle that grows on the way in and shrinks on the way out, inside a
/// faint one it never passes.
@visibleForTesting
class BreathCirclePainter extends CustomPainter {
  /// Creates the painter; it repaints as [elapsed] moves, unless [still].
  BreathCirclePainter({
    required this.colors,
    required this.exercise,
    required this.elapsed,
    required this.still,
  }) : super(repaint: still ? null : elapsed);

  /// The colors to draw in.
  final SteadyPalette colors;

  /// The exercise it follows.
  final BreathingExercise exercise;

  /// How far in.
  final ValueListenable<Duration> elapsed;

  /// Whether motion is reduced: one size throughout.
  final bool still;

  /// How full the circle is now, 0 (breathed out) to 1 (breathed in).
  double get fullness {
    if (still) return 0.6;
    final moment = exercise.at(elapsed.value);
    final eased = Curves.easeInOut.transform(moment.progress);
    return switch (moment.step) {
      BreathStep.breatheIn => eased,
      BreathStep.breatheOut => 1 - eased,
      BreathStep.hold => 1,
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    // The smallest still clears Charles, who takes up half the width.
    final radius = outer * (0.72 + 0.26 * fullness);
    canvas
      ..drawCircle(center, outer, Paint()..color = colors.accentTealTint(0.08))
      ..drawCircle(center, radius, Paint()..color = colors.accentTealTint(0.14))
      ..drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = colors.accentTeal,
      );
  }

  @override
  bool shouldRepaint(BreathCirclePainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.still != still ||
      oldDelegate.exercise != exercise;
}

/// A rounded box with a dot that goes along one side per step: up on the
/// way in, across, down on the way out, and back.
@visibleForTesting
class BreathBoxPainter extends CustomPainter {
  /// Creates the painter. With [still], it only changes with the step.
  BreathBoxPainter({
    required this.colors,
    required this.exercise,
    required this.elapsed,
    required this.still,
  }) : _stepIndex = exercise.at(elapsed.value).stepIndex,
       super(repaint: still ? null : elapsed);

  /// The colors to draw in.
  final SteadyPalette colors;

  /// The exercise it follows.
  final BreathingExercise exercise;

  /// How far in.
  final ValueListenable<Duration> elapsed;

  /// Whether motion is reduced: the current side lights up, with no dot.
  final bool still;

  final int _stepIndex;

  /// The lit part of the outline, as fractions of the way round from the
  /// bottom left corner, clockwise.
  ({double from, double to}) get lit {
    final sides = exercise.steps.length;
    if (still) {
      return (from: _stepIndex / sides, to: (_stepIndex + 1) / sides);
    }
    final moment = exercise.at(elapsed.value);
    return (from: 0, to: (moment.stepIndex + moment.progress) / sides);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / 300;
    final box = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: 272 * unit,
      height: 272 * unit,
    );
    final outline = _outline(box, 44 * unit);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 5 * unit;
    canvas
      ..drawPath(outline, Paint()..color = colors.steps.withValues(alpha: 0.08))
      ..drawPath(outline, stroke..color = colors.stepsDimmed);

    final metric = outline.computeMetrics().first;
    final (:from, :to) = lit;
    canvas.drawPath(
      metric.extractPath(from * metric.length, to * metric.length),
      stroke..color = SteadyColors.mascotBlueLight,
    );
    if (still) return;
    final dot = metric.getTangentForOffset(to * metric.length);
    if (dot != null) {
      canvas.drawCircle(
        dot.position,
        10 * unit,
        Paint()..color = colors.textPrimary,
      );
    }
  }

  /// The box, starting halfway round its bottom left corner and going up,
  /// so each quarter of the path is one side, corner to corner.
  static Path _outline(Rect box, double radius) {
    const quarter = math.pi / 2;
    Rect corner(Offset center) =>
        Rect.fromCircle(center: center, radius: radius);
    final inner = box.deflate(radius);
    return Path()
      ..arcTo(corner(inner.bottomLeft), quarter * 1.5, quarter / 2, true)
      ..arcTo(corner(inner.topLeft), quarter * 2, quarter, false)
      ..arcTo(corner(inner.topRight), quarter * 3, quarter, false)
      ..arcTo(corner(inner.bottomRight), 0, quarter, false)
      ..arcTo(corner(inner.bottomLeft), quarter, quarter / 2, false)
      ..close();
  }

  @override
  bool shouldRepaint(BreathBoxPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.still != still ||
      oldDelegate.exercise != exercise ||
      oldDelegate._stepIndex != _stepIndex;
}

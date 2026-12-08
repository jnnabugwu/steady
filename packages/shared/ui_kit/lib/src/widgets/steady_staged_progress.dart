import 'dart:math' as math;

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/widgets/steady_progress_bar.dart';

/// The real stages of a wait, each ending at a fixed mark on the bar
/// (`docs/ux_practices.md`, "Progress: real, or none"). A food estimate's
/// stages might be sending, estimating and ready: `[0.15, 0.9, 1]`.
///
/// - When stage `i` ends, the bar is at `marks[i]`.
/// - Inside a stage it can't measure (waiting on the model), the bar eases
///   from the last mark toward the next one, quickly at first, then ever
///   more slowly. It covers at most [maxShare] of the gap, so it never
///   reaches the next mark, or the end, until that stage really ends.
@immutable
class SteadyStagedProgress {
  /// Creates the stages ending at [marks]: strictly increasing, each in
  /// (0, 1], the last exactly 1. [halfLife] is how long the bar takes to
  /// cover half of what's left of a stage's share.
  const SteadyStagedProgress(
    this.marks, {
    this.halfLife = const Duration(seconds: 2),
  });

  /// Where each stage ends, in order.
  final List<double> marks;

  /// How long the bar takes to cover half the rest of a stage's share.
  final Duration halfLife;

  /// The most of the gap to the next mark the bar covers before the stage
  /// ends: it stops short of the mark.
  static const double maxShare = 0.9;

  /// The number of stages.
  int get stageCount => marks.length;

  /// Where the bar starts [stage]: the previous stage's mark, or 0.
  double startOf(int stage) {
    _checkMarks();
    if (stage <= 0) return 0;
    return marks[math.min(stage, marks.length) - 1];
  }

  /// Where the bar is [elapsed] into [stage] (0-based). A [stage] of
  /// [stageCount] or more means every stage has ended: 1.
  double valueAt(int stage, Duration elapsed) {
    _checkMarks();
    if (stage >= marks.length) return 1;
    final from = startOf(stage);
    final to = marks[stage];
    final halves = elapsed.inMicroseconds / halfLife.inMicroseconds;
    final eased = 1 - math.pow(0.5, math.max(0, halves));
    return from + (to - from) * maxShare * eased;
  }

  void _checkMarks() {
    assert(marks.isNotEmpty, 'SteadyStagedProgress needs at least one mark.');
    assert(marks.last == 1, 'The last stage ends at 1.');
    assert(() {
      for (var i = 0; i < marks.length; i++) {
        final previous = i == 0 ? 0.0 : marks[i - 1];
        if (marks[i] <= previous || marks[i] > 1) return false;
      }
      return true;
    }(), 'Marks increase strictly, each in (0, 1].');
  }
}

/// A [SteadyProgressBar] driven by [SteadyStagedProgress]: at [stage]'s
/// start mark when the stage begins, easing toward its end mark while it
/// runs, never reaching it until [stage] moves on. A [stage] of
/// [SteadyStagedProgress.stageCount] shows a full bar.
class SteadyStagedProgressBar extends StatefulWidget {
  /// Creates a staged bar, read as [label], at [stage] of [stages].
  const SteadyStagedProgressBar({
    required this.stages,
    required this.stage,
    required this.label,
    super.key,
  });

  /// The stages and their marks.
  final SteadyStagedProgress stages;

  /// The stage that's running now, 0-based.
  final int stage;

  /// What VoiceOver reads; see [SteadyProgressBar.label].
  final String label;

  @override
  State<SteadyStagedProgressBar> createState() =>
      _SteadyStagedProgressBarState();
}

class _SteadyStagedProgressBarState extends State<SteadyStagedProgressBar>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);

  /// Time in the current stage. The ticker restarts at every stage change,
  /// so its elapsed time is the stage's own, even after it was muted (under
  /// a covered route) when the stage changed.
  Duration _inStage = Duration.zero;

  bool get _done => widget.stage >= widget.stages.stageCount;

  @override
  void initState() {
    super.initState();
    if (!_done) _ticker.start();
  }

  @override
  void didUpdateWidget(SteadyStagedProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stage == oldWidget.stage) return;
    _ticker.stop();
    _inStage = Duration.zero;
    if (!_done) _ticker.start();
  }

  void _tick(Duration elapsed) => setState(() => _inStage = elapsed);

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SteadyProgressBar(
      label: widget.label,
      value: widget.stages.valueAt(widget.stage, _inStage),
    );
  }
}

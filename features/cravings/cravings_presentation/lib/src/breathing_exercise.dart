import 'package:flutter/foundation.dart';

/// What to do during one step of a breath.
enum BreathStep {
  /// Breathe in.
  breatheIn('Breathe in'),

  /// Hold, with full or empty lungs.
  hold('Hold'),

  /// Breathe out.
  breatheOut('Breathe out');

  BreathStep(this.label);

  /// The words on the screen, and what a screen reader hears.
  final String label;
}

/// The two breathing exercises the craving flow offers (#434).
///
/// Each finishes on a whole breath, so its length is worked out from its
/// steps ([total]) and never picked by hand.
enum BreathingExercise {
  /// In for 4, out for 6, six breaths: a minute. Offered first; it has no
  /// holds, so it suits anyone who finds holding their breath uncomfortable.
  inAndOut(
    title: 'In and out',
    summary: 'In for 4, out for 6',
    lengthLabel: '1 min',
    roundName: 'Breath',
    steps: [
      (step: BreathStep.breatheIn, seconds: 4),
      (step: BreathStep.breatheOut, seconds: 6),
    ],
  ),

  /// In, hold, out, hold, 4 seconds each, six boxes: 96 seconds. A round
  /// 90 would cut the last box off.
  box(
    title: 'Box breathing',
    summary: 'In, hold, out, hold, 4 each',
    lengthLabel: '1½ min',
    roundName: 'Box',
    steps: [
      (step: BreathStep.breatheIn, seconds: 4),
      (step: BreathStep.hold, seconds: 4),
      (step: BreathStep.breatheOut, seconds: 4),
      (step: BreathStep.hold, seconds: 4),
    ],
  );

  BreathingExercise({
    required this.title,
    required this.summary,
    required this.lengthLabel,
    required this.roundName,
    required this.steps,
  });

  /// How many times [steps] repeats.
  static const rounds = 6;

  /// Its name.
  final String title;

  /// The pattern, in a few words.
  final String summary;

  /// About how long it takes, as the choice shows it.
  final String lengthLabel;

  /// What one round is called: "Breath 2 of 6", "Box 2 of 6".
  final String roundName;

  /// One round, in order.
  final List<({BreathStep step, int seconds})> steps;

  /// How long one round takes.
  Duration get round =>
      Duration(seconds: steps.fold(0, (sum, s) => sum + s.seconds));

  /// How long the whole exercise takes.
  Duration get total => round * rounds;

  /// Where the exercise is, [elapsed] in. Before the start is the start; at
  /// [total] or later is the end of the last step.
  BreathMoment at(Duration elapsed) {
    final now = elapsed < Duration.zero
        ? Duration.zero
        : (elapsed > total ? total : elapsed);
    final finished = now == total;
    final roundIndex = finished
        ? rounds - 1
        : now.inMicroseconds ~/ round.inMicroseconds;
    var into = now - round * roundIndex;
    var index = 0;
    while (index < steps.length - 1 &&
        into >= Duration(seconds: steps[index].seconds)) {
      into -= Duration(seconds: steps[index].seconds);
      index++;
    }
    final length = Duration(seconds: steps[index].seconds);
    return BreathMoment(
      round: roundIndex + 1,
      stepIndex: index,
      step: steps[index].step,
      progress: into.inMicroseconds / length.inMicroseconds,
      count: _ceilSeconds(length - into),
      secondsLeft: _ceilSeconds(total - now),
    );
  }

  static int _ceilSeconds(Duration d) =>
      (d.inMicroseconds / Duration.microsecondsPerSecond).ceil();
}

/// One moment of a [BreathingExercise].
@immutable
class BreathMoment {
  /// Creates a [BreathMoment].
  const BreathMoment({
    required this.round,
    required this.stepIndex,
    required this.step,
    required this.progress,
    required this.count,
    required this.secondsLeft,
  });

  /// Which breath or box, from 1.
  final int round;

  /// Which of the exercise's steps, from 0. Box breathing holds twice, so
  /// [step] alone doesn't say which side of the box this is.
  final int stepIndex;

  /// What to do.
  final BreathStep step;

  /// How far through the step, 0 to 1.
  final double progress;

  /// Seconds left in the step, counting down to 1.
  final int count;

  /// Seconds left in the whole exercise.
  final int secondsLeft;

  /// Whether [other] shows the same words and numbers.
  bool readsLike(BreathMoment other) =>
      round == other.round &&
      stepIndex == other.stepIndex &&
      count == other.count &&
      secondsLeft == other.secondsLeft;
}

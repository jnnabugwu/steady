import 'package:cravings_presentation/cravings_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// The step at each whole second, written as one letter per second.
  String pattern(BreathingExercise exercise) => [
    for (var s = 0; s < exercise.total.inSeconds; s++)
      switch (exercise.at(Duration(seconds: s)).step) {
        BreathStep.breatheIn => 'i',
        BreathStep.hold => 'h',
        BreathStep.breatheOut => 'o',
      },
  ].join();

  test('In and out is six breaths of 4 in and 6 out: 1:00', () {
    expect(BreathingExercise.inAndOut.total, const Duration(minutes: 1));
    expect(pattern(BreathingExercise.inAndOut), 'iiiioooooo' * 6);
  });

  test('Box breathing is six boxes of 4 each: 1:36', () {
    expect(
      BreathingExercise.box.total,
      const Duration(minutes: 1, seconds: 36),
    );
    expect(pattern(BreathingExercise.box), 'iiiihhhhoooohhhh' * 6);
  });

  for (final exercise in BreathingExercise.values) {
    test('${exercise.name} ends on a whole breath', () {
      expect(exercise.at(exercise.total - const Duration(seconds: 1)).round, 6);
      final end = exercise.at(exercise.total);
      expect(end.round, BreathingExercise.rounds);
      expect(end.stepIndex, exercise.steps.length - 1);
      expect(end.progress, 1);
      expect(end.secondsLeft, 0);
    });

    test('${exercise.name} counts each step down to 1, never 0', () {
      for (var ms = 0; ms < exercise.total.inMilliseconds; ms += 100) {
        final moment = exercise.at(Duration(milliseconds: ms));
        final seconds = exercise.steps[moment.stepIndex].seconds;
        expect(moment.count, inInclusiveRange(1, seconds), reason: '$ms ms');
        expect(moment.progress, inInclusiveRange(0, 1), reason: '$ms ms');
      }
    });

    test('${exercise.name} holds at its ends outside its length', () {
      expect(exercise.at(const Duration(seconds: -1)).round, 1);
      expect(
        exercise.at(exercise.total + const Duration(hours: 1)).secondsLeft,
        0,
      );
    });
  }
}

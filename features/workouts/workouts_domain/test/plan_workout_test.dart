import 'package:flutter_test/flutter_test.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// What's inside a plan item (#558): workouts, what they train, exercises.
void main() {
  const squat = PlanExercise(
    id: 'e1',
    name: 'Goblet squat',
    reps: PlannedReps(text: '12–15', count: 12),
  );
  const day1 = PlanWorkout(id: 'd1', name: 'Day 1', exercises: [squat]);
  const lift = PlanItem(
    id: 'lift',
    name: 'Lift',
    timesPerWeek: 3,
    workouts: [
      day1,
      PlanWorkout(id: 'd2', name: 'Day 2'),
      PlanWorkout(id: 'd3', name: 'Day 3'),
    ],
  );

  group('PlannedReps', () {
    for (final (text, count) in [
      ('8', 8),
      ('12–15', 12),
      ('12-15', 12),
      ('12 to 15', 12),
      ('8 each', 8),
      ('10 per side', 10),
      ('10+', 10),
      ('20 steps', 20),
      // Not reps, or not a number of them.
      ('45 sec', null),
      ('45sec', null),
      ('30-second hold', null),
      ('30–45 sec', null),
      ('30"', null),
      ('2 min', null),
      ('400m', null),
      ('1.5 miles', null),
      ('1:30', null),
      ('3 x 10', null),
      ('70%', null),
      ('Down & back', null),
      ('Up to 10', null),
      ('To failure', null),
      ('0', null),
      ('2026', null),
    ]) {
      test('"$text" is kept as written, with ${count ?? 'no number'}', () {
        final reps = PlannedReps.written(text);
        expect(reps.text, text);
        expect(reps.count, count);
        expect(reps.isValid, isTrue);
      });
    }

    test('needs some words', () {
      expect(PlannedReps.written('  ').isValid, isFalse);
    });
  });

  group('WorkoutFocus', () {
    test('the built-in words are the built-in focus, whatever the case', () {
      expect(WorkoutFocus.named(' upper BODY '), WorkoutFocus.upperBody);
      expect(WorkoutFocus.named('Grip').isBuiltIn, isFalse);
    });

    test('their own is 1 to 20 characters', () {
      expect(WorkoutFocus.named(' ').isValid, isFalse);
      expect(WorkoutFocus.named('a' * 20).isValid, isTrue);
      expect(WorkoutFocus.named('a' * 21).isValid, isFalse);
      // Characters, not UTF-16 units.
      expect(WorkoutFocus.named('💪' * 20).isValid, isTrue);
    });

    test('a workout has several, never the same one twice', () {
      final both = day1
          .withFocus(WorkoutFocus.lowerBody)
          .withFocus(const WorkoutFocus('Grip'));
      expect(both.focuses.map((f) => f.name), ['Lower body', 'Grip']);
      expect(both.withFocus(const WorkoutFocus('grip')), both);
      expect(both.withFocus(WorkoutFocus('a' * 21)), both);
      expect(
        day1
            .copyWith(
              focuses: const [WorkoutFocus('Grip'), WorkoutFocus('GRIP ')],
            )
            .isValid,
        isFalse,
      );
    });

    test('their own are offered on every other workout, once each', () {
      final plan = WorkoutPlan(
        items: [
          lift.copyWith(
            workouts: [
              day1.withFocus(const WorkoutFocus('Grip')),
              const PlanWorkout(
                id: 'd2',
                name: 'Day 2',
                focuses: [
                  WorkoutFocus.fullBody,
                  WorkoutFocus('grip'),
                  WorkoutFocus('Balance'),
                ],
              ),
            ],
          ),
        ],
      );
      expect(plan.ownFocuses.map((f) => f.name), ['Grip', 'Balance']);
    });
  });

  group('isValid', () {
    test('one item holds all its workouts, and 5 is still the most items', () {
      expect(const WorkoutPlan(items: [lift]).isValid, isTrue);
      expect(const WorkoutPlan(items: [lift]).workouts, hasLength(3));
      expect(
        WorkoutPlan(
          items: [
            for (var i = 0; i < 6; i++)
              PlanItem(id: '$i', name: 'Item', timesPerWeek: 1),
          ],
        ).isValid,
        isFalse,
      );
    });

    test('two workouts never share an id, across items too', () {
      const other = PlanItem(
        id: 'core',
        name: 'Core',
        timesPerWeek: 1,
        workouts: [day1],
      );
      expect(const WorkoutPlan(items: [other]).isValid, isTrue);
      expect(const WorkoutPlan(items: [lift, other]).isValid, isFalse);
    });

    test('a workout needs a name, a real weekday and real rounds', () {
      expect(day1.copyWith(name: ' ').isValid, isFalse);
      expect(day1.copyWith(weekday: 7).isValid, isTrue);
      expect(day1.copyWith(weekday: 0).isValid, isFalse);
      expect(day1.copyWith(rounds: 3).isValid, isTrue);
      expect(day1.copyWith(rounds: 0).isValid, isFalse);
      expect(day1.copyWith(exercises: [squat, squat]).isValid, isFalse);
    });

    test('an exercise needs a name, and 1 or more sets', () {
      expect(squat.isValid, isTrue);
      expect(squat.copyWith(name: '').isValid, isFalse);
      expect(squat.copyWith(sets: 0).isValid, isFalse);
      expect(
        day1.copyWith(exercises: [squat.copyWith(sets: 0)]).isValid,
        isFalse,
      );
    });
  });

  test('ids never repeat within a screen, or come from a name', () {
    final now = DateTime(2026, 12, 7);
    expect(newPlanWorkoutId(now, 0), isNot(newPlanWorkoutId(now, 1)));
    expect(newPlanExerciseId(now, 0), isNot(newPlanExerciseId(now, 1)));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// Workouts logged by hand (#340): kept on the phone, no calories.
void main() {
  // Friday 2026-12-04 to Thursday 2026-12-10.
  final window = (first: DateTime(2026, 12, 4), last: DateTime(2026, 12, 10));
  const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 3);
  const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 2);
  const plan = WorkoutPlan(items: [lift, tennis]);

  var n = 0;
  LoggedWorkout logged(
    DateTime day, {
    String name = 'Run',
    String? item,
    String? type,
    int? minutes,
  }) => LoggedWorkout(
    id: 'l${n++}',
    date: day,
    name: name,
    loggedAt: day,
    planItemId: item,
    activityType: type,
    minutes: minutes,
  );

  WorkoutWeek week({
    List<LoggedWorkout> logged = const [],
    List<WorkoutAnswer> answers = const [],
    List<HealthWorkout> workouts = const [],
    Map<String, String?> links = const {},
  }) => workoutWeek(
    plan: plan,
    links: links,
    workouts: workouts,
    answers: answers,
    window: window,
    logged: logged,
  );

  group('LoggedWorkout.isValid', () {
    test('needs a name', () {
      expect(logged(DateTime(2026, 12, 5), name: '  ').isValid, isFalse);
      expect(logged(DateTime(2026, 12, 5)).isValid, isTrue);
    });

    test('minutes are optional, 1 to 1440', () {
      final day = DateTime(2026, 12, 5);
      expect(logged(day, minutes: 0).isValid, isFalse);
      expect(logged(day, minutes: 1).isValid, isTrue);
      expect(logged(day, minutes: 1440).isValid, isTrue);
      expect(logged(day, minutes: 1441).isValid, isFalse);
    });
  });

  group('workoutWeek', () {
    test('counts toward its plan item, two on one day as two', () {
      final day = DateTime(2026, 12, 5);
      final w = week(
        logged: [
          logged(day, item: 'lift'),
          logged(day, item: 'lift'),
        ],
      );
      expect(w.items.first.count, 2);
      expect(w.items.first.remaining, 1);
      expect(w.otherLogged, isEmpty);
    });

    test('with no item, counts toward the item its type is linked to', () {
      final w = week(
        links: {'tennis': 'tennis'},
        logged: [logged(DateTime(2026, 12, 6), type: 'tennis')],
      );
      expect(w.items[1].logged, hasLength(1));
    });

    test('no item and no linked type: Other, without a plan too', () {
      final w = workoutWeek(
        plan: WorkoutPlan.empty,
        links: const {},
        workouts: const [],
        answers: const [],
        window: window,
        logged: [logged(DateTime(2026, 12, 6), name: 'Swim')],
      );
      expect(w.items, isEmpty);
      expect(w.otherLogged.single.name, 'Swim');
      expect(w.allLogged, hasLength(1));
    });

    test('outside the week: not counted', () {
      final w = week(
        logged: [
          logged(DateTime(2026, 12, 3), item: 'lift'),
          logged(DateTime(2026, 12, 11), item: 'lift'),
        ],
      );
      expect(w.items.first.count, 0);
    });

    test('a "yes" on a day it was logged for that item is not counted '
        'again', () {
      final day = DateTime(2026, 12, 5);
      final w = week(
        logged: [logged(day, item: 'lift')],
        answers: [
          WorkoutAnswer(date: day, planItemId: 'lift', answeredAt: day),
        ],
      );
      expect(w.items.first.saidYes, isEmpty);
      expect(w.items.first.count, 1);
    });

    test('counts next to a recorded workout of the same item', () {
      final day = DateTime(2026, 12, 5);
      final w = week(
        links: {'traditionalStrengthTraining': 'lift'},
        workouts: [
          HealthWorkout(
            activityType: 'traditionalStrengthTraining',
            start: DateTime(2026, 12, 5, 7),
            end: DateTime(2026, 12, 5, 8),
            durationSeconds: 3600,
          ),
        ],
        logged: [logged(day, item: 'lift')],
      );
      expect(w.items.first.count, 2);
    });
  });

  group('WorkoutsData', () {
    const data = WorkoutsData(plan: plan);

    test('withLoggedWorkout keeps day order and replaces by id', () {
      final later = logged(DateTime(2026, 12, 8, 18), item: 'lift');
      final earlier = logged(DateTime(2026, 12, 5));
      var d = data.withLoggedWorkout(later).withLoggedWorkout(earlier);
      expect(d.logged.map((w) => w.id), [earlier.id, later.id]);
      // Kept at local midnight.
      expect(d.logged.last.date, DateTime(2026, 12, 8));

      d = d.withLoggedWorkout(later.copyWith(minutes: 30));
      expect(d.logged, hasLength(2));
      expect(d.logged.last.minutes, 30);
    });

    test('withLoggedWorkout refuses one that is not valid', () {
      expect(
        data.withLoggedWorkout(logged(DateTime(2026, 12, 5), name: '')),
        data,
      );
    });

    test('an item not in the plan is dropped: it counts under Other', () {
      final d = data.withLoggedWorkout(
        logged(DateTime(2026, 12, 5), item: 'gone'),
      );
      expect(d.logged.single.planItemId, isNull);
    });

    test('removing a plan item keeps its logged workouts, as Other', () {
      final d = data
          .withLoggedWorkout(logged(DateTime(2026, 12, 5), item: 'tennis'))
          .withPlan(const WorkoutPlan(items: [lift]));
      expect(d.logged.single.planItemId, isNull);
      expect(workoutWeekOf(d, const [], window).otherLogged, hasLength(1));
    });

    test('withoutLoggedWorkout removes by id', () {
      final w = logged(DateTime(2026, 12, 5));
      expect(
        data.withLoggedWorkout(w).withoutLoggedWorkout(w.id).logged,
        isEmpty,
      );
    });
  });

  group('alreadyRecorded', () {
    final run = HealthWorkout(
      activityType: 'running',
      start: DateTime(2026, 12, 5, 7),
      end: DateTime(2026, 12, 5, 8),
      durationSeconds: 3600,
    );

    test('same type, same day', () {
      expect(
        alreadyRecorded(
          workouts: [run],
          links: const {},
          day: DateTime(2026, 12, 5),
          activityType: 'running',
        ),
        run,
      );
    });

    test('a type linked to the plan item being logged', () {
      expect(
        alreadyRecorded(
          workouts: [run],
          links: const {'running': 'lift'},
          day: DateTime(2026, 12, 5),
          planItemId: 'lift',
        ),
        run,
      );
    });

    test('another day, another type, or nothing to match on: null', () {
      expect(
        alreadyRecorded(
          workouts: [run],
          links: const {},
          day: DateTime(2026, 12, 6),
          activityType: 'running',
        ),
        isNull,
      );
      expect(
        alreadyRecorded(
          workouts: [run],
          links: const {},
          day: DateTime(2026, 12, 5),
          activityType: 'swimming',
        ),
        isNull,
      );
      expect(
        alreadyRecorded(
          workouts: [run],
          links: const {},
          day: DateTime(2026, 12, 5),
        ),
        isNull,
      );
    });
  });
}

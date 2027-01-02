import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart' show WeightUnit;
import 'package:workouts_domain/workouts_domain.dart';

/// Runs the shared `WorkoutsRepository` contract against whatever [build]
/// constructs, each test on a fresh, empty store: `FileWorkoutsRepository`
/// on a temp file and the domain's `InMemoryWorkoutsRepository`, so the
/// in-memory one that presentation tests use behaves like the real store by
/// construction (both share the `WorkoutsData` rules; this checks the
/// stores apply them).
///
/// What a file does across launches, or when it's damaged, is the file
/// store's own tests. Lives under `lib/testing/` so `app/` can import it.
/// Test-only: never import it from `lib/src/`.
void runWorkoutsRepositoryContractTests(WorkoutsRepository Function() build) {
  late WorkoutsRepository store;

  setUp(() => store = build());

  WorkoutsData ok(Result<WorkoutsData> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };

  Failure failureOf(Result<WorkoutsData> result) => switch (result) {
    Err(:final failure) => failure,
    Ok(:final value) => fail('Expected Err, got Ok($value)'),
  };

  const lift = PlanItem(
    id: 'lift',
    name: 'Lift',
    timesPerWeek: 3,
    days: [1, 3],
  );
  const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 2);
  const plan = WorkoutPlan(items: [lift, tennis]);

  WorkoutAnswer yes(String id, DateTime day) => WorkoutAnswer(
    date: day,
    planItemId: id,
    answeredAt: DateTime(2026, 12, 6, 21),
  );

  test('a new store reads as no plan, no links, no answers', () async {
    expect(ok(await store.read()), WorkoutsData.empty);
  });

  test('saves a plan and reads it back', () async {
    expect(ok(await store.savePlan(plan)).plan, plan);
    expect(ok(await store.read()).plan, plan);
  });

  test('refuses an invalid plan and keeps the one it had', () async {
    await store.savePlan(plan);
    final tooMany = WorkoutPlan(
      items: [
        for (var i = 0; i < 6; i++)
          PlanItem(id: '$i', name: 'Item $i', timesPerWeek: 1),
      ],
    );
    expect(
      failureOf(await store.savePlan(tooMany)),
      isA<WorkoutPlanInvalidFailure>(),
    );
    expect(ok(await store.read()).plan, plan);
  });

  test(
    'a type is unlinked until chosen; "not in the plan" is a choice',
    () async {
      await store.savePlan(plan);
      expect(ok(await store.read()).isLinked('pickleball'), isFalse);
      await store.linkWorkoutType('pickleball', 'tennis');
      final data = ok(await store.linkWorkoutType('running', null));
      expect(data.planItemIdFor('pickleball'), 'tennis');
      expect(data.isLinked('running'), isTrue);
      expect(data.planItemIdFor('running'), isNull);
      expect(ok(await store.read()), data);
    },
  );

  test('saving a plan links an item named like a Health type', () async {
    final data = ok(await store.savePlan(plan));
    expect(data.links, {'tennis': 'tennis'});
    expect(ok(await store.read()), data);
  });

  test('a link to an item that is not in the plan is not stored', () async {
    await store.savePlan(plan);
    final data = ok(await store.linkWorkoutType('pickleball', 'nope'));
    expect(data.isLinked('pickleball'), isFalse);
  });

  test('keeps a yes, one per day and item', () async {
    await store.savePlan(plan);
    await store.saveAnswer(yes('lift', DateTime(2026, 12, 5)));
    await store.saveAnswer(yes('lift', DateTime(2026, 12, 6)));
    final data = ok(await store.saveAnswer(yes('lift', DateTime(2026, 12, 5))));
    expect(data.answers, hasLength(2));
    // Compared by instant: a file keeps the moment, not the DateTime's zone.
    List<(DateTime, String, int)> key(WorkoutsData d) => [
      for (final a in d.answers)
        (a.date, a.planItemId, a.answeredAt.millisecondsSinceEpoch),
    ];
    expect(key(ok(await store.read())), key(data));
  });

  test('a yes for an item not in the plan is not stored', () async {
    await store.savePlan(plan);
    final data = ok(await store.saveAnswer(yes('nope', DateTime(2026, 12, 5))));
    expect(data.answers, isEmpty);
  });

  test('takes a yes back', () async {
    await store.savePlan(plan);
    await store.saveAnswer(yes('lift', DateTime(2026, 12, 5)));
    await store.saveAnswer(yes('tennis', DateTime(2026, 12, 5)));
    final data = ok(await store.removeAnswer(DateTime(2026, 12, 5), 'lift'));
    expect(data.answers.single.planItemId, 'tennis');
  });

  test(
    'removing a plan item unlinks its types and drops its answers',
    () async {
      await store.savePlan(plan);
      await store.linkWorkoutType('tennis', 'tennis');
      await store.linkWorkoutType('running', null);
      await store.saveAnswer(yes('tennis', DateTime(2026, 12, 5)));
      final data = ok(await store.savePlan(const WorkoutPlan(items: [lift])));
      expect(data.isLinked('tennis'), isFalse);
      expect(data.isLinked('running'), isTrue);
      expect(data.answers, isEmpty);
      expect(ok(await store.read()), data);
    },
  );

  test('a day is the calendar day, whatever the time of day', () async {
    await store.savePlan(plan);
    await store.saveAnswer(yes('lift', DateTime(2026, 12, 5, 23, 30)));
    final data = ok(await store.removeAnswer(DateTime(2026, 12, 5, 1), 'lift'));
    expect(data.answers, isEmpty);
  });

  group('logged workouts (#340)', () {
    LoggedWorkout run(String id, DateTime day, {String? item}) => LoggedWorkout(
      id: id,
      date: day,
      name: 'Run',
      loggedAt: DateTime(2026, 12, 6, 18),
      planItemId: item,
      minutes: 30,
    );

    test('saves one with no plan, and reads it back', () async {
      final saved = ok(
        await store.saveLoggedWorkout(run('l1', DateTime(2026, 12, 6))),
      );
      expect(saved.logged.single.id, 'l1');
      expect(ok(await store.read()).logged, saved.logged);
    });

    test('two on one day stay two', () async {
      await store.saveLoggedWorkout(run('l1', DateTime(2026, 12, 6)));
      await store.saveLoggedWorkout(run('l2', DateTime(2026, 12, 6)));
      expect(ok(await store.read()).logged, hasLength(2));
    });

    test('refuses one with no name, and stores nothing', () async {
      final result = await store.saveLoggedWorkout(
        run('l1', DateTime(2026, 12, 6)).copyWith(name: ''),
      );
      expect(failureOf(result), isA<LoggedWorkoutInvalidFailure>());
      expect(ok(await store.read()).logged, isEmpty);
    });

    test('removes one by id', () async {
      await store.saveLoggedWorkout(run('l1', DateTime(2026, 12, 6)));
      await store.saveLoggedWorkout(run('l2', DateTime(2026, 12, 7)));
      final left = ok(await store.removeLoggedWorkout('l1'));
      expect(left.logged.single.id, 'l2');
    });

    test('a plan item removed from the plan leaves it under Other', () async {
      await store.savePlan(plan);
      await store.saveLoggedWorkout(
        run('l1', DateTime(2026, 12, 6), item: 'tennis'),
      );
      await store.savePlan(const WorkoutPlan(items: [lift]));
      expect(ok(await store.read()).logged.single.planItemId, isNull);
    });
  });

  group('workouts from the plan (#558)', () {
    const day1 = PlanWorkout(
      id: 'd1',
      name: 'Day 1',
      weekday: DateTime.monday,
      activityType: 'traditionalStrengthTraining',
      focuses: [WorkoutFocus.lowerBody, WorkoutFocus('Grip')],
      note: 'Skip if you hiked that day',
      rounds: 2,
      exercises: [
        PlanExercise(
          id: 'squat',
          name: 'Goblet squat',
          sets: 3,
          reps: PlannedReps(text: '12–15', count: 12),
          note: 'Slow on the way down',
        ),
        PlanExercise(
          id: 'carry',
          name: 'Farmer carry',
          reps: PlannedReps(text: 'Down & back'),
        ),
      ],
    );
    final full = WorkoutPlan(
      items: [
        lift.copyWith(workouts: const [day1]),
        tennis,
      ],
    );
    WorkoutSession start(DateTime now) =>
        WorkoutSession.start(item: full.items.first, workout: day1, now: now);
    const set = LoggedSet(
      weight: LiftedWeight(42.5, WeightUnit.pounds),
      reps: 12,
    );

    test('a plan keeps its workouts and exercises', () async {
      await store.savePlan(full);
      expect(ok(await store.read()).plan, full);
    });

    test('refuses a plan with an invalid workout', () async {
      final bad = WorkoutPlan(
        items: [
          lift.copyWith(workouts: [day1.copyWith(name: ' ')]),
        ],
      );
      expect(
        failureOf(await store.savePlan(bad)),
        isA<WorkoutPlanInvalidFailure>(),
      );
      expect(ok(await store.read()), WorkoutsData.empty);
    });

    test('keeps a session as it goes, one per id', () async {
      await store.savePlan(full);
      var session = start(DateTime(2026, 12, 7, 18));
      await store.saveSession(session);
      expect(ok(await store.read()).unfinishedSessions, [session]);

      session = session
          .withSet('squat', set)
          .withSet(
            'squat',
            const LoggedSet(
              weight: LiftedWeight(20, WeightUnit.kilograms),
              reps: 8,
            ),
          )
          .withSet('carry', const LoggedSet());
      await store.saveSession(session);
      expect(ok(await store.read()).sessions, [session]);

      session = session.finish(DateTime(2026, 12, 7, 19));
      await store.saveSession(session);
      final data = ok(await store.read());
      expect(data.sessions, [session]);
      expect(data.unfinishedSessions, isEmpty);
    });

    test('keeps them oldest first, and removes one by id', () async {
      final later = start(DateTime(2026, 12, 9, 18));
      final earlier = start(DateTime(2026, 12, 7, 18));
      await store.saveSession(later);
      await store.saveSession(earlier);
      expect(ok(await store.read()).sessions, [earlier, later]);
      await store.removeSession(later.id);
      expect(ok(await store.read()).sessions, [earlier]);
    });

    test('refuses a set that is out of range, and keeps what it had', () async {
      final session = start(DateTime(2026, 12, 7, 18)).withSet('squat', set);
      await store.saveSession(session);
      for (final bad in [
        const LoggedSet(reps: 0),
        const LoggedSet(weight: LiftedWeight(0, WeightUnit.pounds)),
        const LoggedSet(weight: LiftedWeight(double.nan, WeightUnit.pounds)),
        const LoggedSet(weight: LiftedWeight(12, WeightUnit.stones)),
      ]) {
        expect(
          failureOf(await store.saveSession(session.withSet('squat', bad))),
          isA<WorkoutSessionInvalidFailure>(),
        );
      }
      expect(ok(await store.read()).sessions, [session]);
    });

    test('editing, replacing or emptying the plan, and everything else, '
        'keeps every session', () async {
      await store.savePlan(full);
      final done = start(DateTime(2026, 12, 7, 18))
          .withSet('squat', set)
          .finish(DateTime(2026, 12, 7, 19));
      final underway = start(DateTime(2026, 12, 9, 18)).withSet('squat', set);
      await store.saveSession(done);
      await store.saveSession(underway);

      await store.savePlan(
        WorkoutPlan(
          items: [
            lift.copyWith(
              name: 'Gym',
              workouts: [day1.copyWith(name: 'Legs', exercises: const [])],
            ),
          ],
        ),
      );
      expect(ok(await store.read()).sessions, [done, underway]);
      await store.savePlan(const WorkoutPlan(items: [tennis]));
      expect(ok(await store.read()).sessions, [done, underway]);
      await store.savePlan(WorkoutPlan.empty);
      await store.linkWorkoutType('running', null);
      expect(ok(await store.read()).sessions, [done, underway]);
    });
  });
}

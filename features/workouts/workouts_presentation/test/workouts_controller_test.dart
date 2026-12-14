import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 3);


/// A UTC instant on local 2026-12-05 whose UTC day is not the 5th, or `null`
/// where the zone is UTC (no such instant exists).
DateTime? utcOffTheLocalDay() {
  final offset = DateTime(2026, 12, 5, 12).timeZoneOffset;
  if (offset == Duration.zero) return null;
  final local = offset.isNegative
      ? DateTime(2026, 12, 5, 23, 30)
      : DateTime(2026, 12, 5, 0, 30);
  return local.toUtc();
}

void main() {
  late InMemoryWorkoutsRepository repo;
  late ProviderContainer container;

  ProviderContainer build() {
    final c = ProviderContainer(
      overrides: [
        workoutsRepositoryProvider.overrideWithValue(repo),
        workoutsClockProvider.overrideWithValue(
          () => DateTime(2026, 12, 6, 21),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    repo = InMemoryWorkoutsRepository();
    container = build();
  });

  test('answerYes keeps the local day of a UTC instant', () async {
    final u = utcOffTheLocalDay();
    if (u == null) return markTestSkipped('the zone is UTC');
    await container.read(workoutsControllerProvider.future);
    final controller = container.read(workoutsControllerProvider.notifier);
    await controller.savePlan(const WorkoutPlan(items: [lift]));
    await controller.answerYes(u, 'lift');
    final data = container.read(workoutsControllerProvider).requireValue;
    expect(data.answers.single.date, DateTime(2026, 12, 5));
  });

  test('reads no plan when nothing is stored', () async {
    expect(
      await container.read(workoutsControllerProvider.future),
      WorkoutsData.empty,
    );
  });

  test('a read failure is an AsyncError carrying the Failure', () async {
    repo.failWith = const WorkoutsStorageFailure('no');
    final c = build();
    await expectLater(
      c.read(workoutsControllerProvider.future),
      throwsA(isA<WorkoutsStorageFailure>()),
    );
  });

  test('each event stores and moves the state', () async {
    await container.read(workoutsControllerProvider.future);
    final controller = container.read(workoutsControllerProvider.notifier);

    await controller.savePlan(const WorkoutPlan(items: [lift]));
    await controller.linkWorkoutType('running', null);
    await controller.answerYes(DateTime(2026, 12, 5, 13), 'lift');

    final data = container.read(workoutsControllerProvider).requireValue;
    expect(data.plan.items, [lift]);
    expect(data.isLinked('running'), isTrue);
    expect(data.answers.single.date, DateTime(2026, 12, 5));
    expect(data.answers.single.answeredAt, DateTime(2026, 12, 6, 21));
    expect(repo.data, data);

    await controller.withdrawYes(DateTime(2026, 12, 5), 'lift');
    expect(
      container.read(workoutsControllerProvider).requireValue.answers,
      isEmpty,
    );
  });

  test('a failed write keeps the state and returns the Err', () async {
    await container.read(workoutsControllerProvider.future);
    final controller = container.read(workoutsControllerProvider.notifier);
    await controller.savePlan(const WorkoutPlan(items: [lift]));

    repo.failWith = const WorkoutsStorageFailure('disk full');
    final result = await controller.linkWorkoutType('running', null);

    expect(result, isA<Err<WorkoutsData>>());
    final state = container.read(workoutsControllerProvider);
    expect(state.requireValue.plan.items, [lift]);
    expect(state.requireValue.isLinked('running'), isFalse);
  });

  group('workoutWindowContaining', () {
    test('is the Friday to Thursday week of the day', () {
      final expected = (
        first: DateTime(2026, 12, 4),
        last: DateTime(2026, 12, 10),
      );
      for (final day in [4, 5, 6, 7, 8, 9, 10]) {
        expect(workoutWindowContaining(DateTime(2026, 12, day, 15)), expected);
      }
      expect(
        workoutWindowContaining(DateTime(2026, 12, 11)).first,
        DateTime(2026, 12, 11),
      );
    });

    test('stays on local midnights across a DST change', () {
      // US clocks went forward on 2026-03-08, a Sunday.
      final w = workoutWindowContaining(DateTime(2026, 3, 8));
      expect(w.first, DateTime(2026, 3, 6));
      expect(w.last, DateTime(2026, 3, 12));
    });
  });
}

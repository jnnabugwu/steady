import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';

const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 3, days: [1, 3]);
const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 2);

WorkoutAnswer yes(String id, DateTime day) =>
    WorkoutAnswer(date: day, planItemId: id, answeredAt: day);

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
  group('PlanItem and WorkoutPlan', () {
    test('times a week is 1 to 7', () {
      expect(
        () => PlanItem(id: 'a', name: 'A', timesPerWeek: 0),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => PlanItem(id: 'a', name: 'A', timesPerWeek: 8),
        throwsA(isA<AssertionError>()),
      );
      expect(const PlanItem(id: 'a', name: 'A', timesPerWeek: 7), isNotNull);
    });

    test('a plan is valid with at most 5 items, named, distinct ids', () {
      final five = [
        for (var i = 0; i < 5; i++)
          PlanItem(id: '$i', name: 'Item $i', timesPerWeek: 1),
      ];
      expect(WorkoutPlan(items: five).isValid, isTrue);
      expect(
        WorkoutPlan(
          items: [
            ...five,
            const PlanItem(id: '6', name: 'Six', timesPerWeek: 1),
          ],
        ).isValid,
        isFalse,
      );
      expect(
        const WorkoutPlan(
          items: [PlanItem(id: 'a', name: '  ', timesPerWeek: 1)],
        ).isValid,
        isFalse,
      );
      expect(
        const WorkoutPlan(
          items: [
            PlanItem(id: 'a', name: 'A', timesPerWeek: 1),
            PlanItem(id: 'a', name: 'B', timesPerWeek: 1),
          ],
        ).isValid,
        isFalse,
      );
      expect(
        const WorkoutPlan(
          items: [
            PlanItem(id: 'a', name: 'A', timesPerWeek: 1, days: [0]),
          ],
        ).isValid,
        isFalse,
      );
    });

    test('plannedOn follows the days, and none means no fixed days', () {
      expect(lift.plannedOn(DateTime.monday), isTrue);
      expect(lift.plannedOn(DateTime.tuesday), isFalse);
      expect(tennis.plannedOn(DateTime.monday), isFalse);
    });
  });

  group('WorkoutsData rules', () {
    const base = WorkoutsData(plan: WorkoutPlan(items: [lift, tennis]));

    test(
      'a type is unlinked until chosen, and "not in the plan" is a choice',
      () {
        expect(base.isLinked('running'), isFalse);
        final linked = base.withLink('running', null);
        expect(linked.isLinked('running'), isTrue);
        expect(linked.planItemIdFor('running'), isNull);
        expect(
          linked.withLink('tennis', 'tennis').planItemIdFor('tennis'),
          'tennis',
        );
        expect(linked.unlinkedOf(['running', 'yoga', 'yoga', 'tennis']), [
          'yoga',
          'tennis',
        ]);
      },
    );

    test('a link to an item that is not in the plan is ignored', () {
      expect(base.withLink('running', 'nope'), base);
    });

    test('removing a plan item unlinks its types and drops its answers', () {
      final d = base
          .withLink('tennis', 'tennis')
          .withLink('lifting', 'lift')
          .withLink('running', null)
          .withAnswer(yes('tennis', DateTime(2026, 12, 5)))
          .withAnswer(yes('lift', DateTime(2026, 12, 5)));
      final next = d.withPlan(const WorkoutPlan(items: [lift]));
      expect(next.isLinked('tennis'), isFalse);
      expect(next.planItemIdFor('lifting'), 'lift');
      expect(next.isLinked('running'), isTrue);
      expect(next.answers.single.planItemId, 'lift');
    });

    group("an item with a Health type's name", () {
      const lifting = WorkoutsData(plan: WorkoutPlan(items: [lift]));

      test('is linked when it is added, whatever the case', () {
        final next = lifting.withPlan(
          WorkoutPlan(
            items: [
              lift,
              tennis.copyWith(name: ' tennis '),
            ],
          ),
        );
        expect(next.links, {'tennis': 'tennis'});
      });

      test('is linked when an item is renamed to it', () {
        final next = lifting.withPlan(
          WorkoutPlan(items: [lift.copyWith(name: 'Tennis')]),
        );
        expect(next.links, {'tennis': 'lift'});
      });

      test('takes over from an earlier "not in the plan" when added', () {
        final next = lifting
            .withLink('tennis', null)
            .withPlan(const WorkoutPlan(items: [lift, tennis]));
        expect(next.planItemIdFor('tennis'), 'tennis');
      });

      test('keeps a later "not in the plan" through other edits', () {
        final next = base
            .withLink('tennis', null)
            .withPlan(
              WorkoutPlan(items: [lift, tennis.copyWith(timesPerWeek: 4)]),
            );
        expect(next.isLinked('tennis'), isTrue);
        expect(next.planItemIdFor('tennis'), isNull);
      });

      test('never takes a type from the item it counts toward', () {
        final next = lifting
            .withLink('tennis', 'lift')
            .withPlan(const WorkoutPlan(items: [lift, tennis]));
        expect(next.planItemIdFor('tennis'), 'lift');
      });

      test('no other name links anything, "Other workout" included', () {
        final next = lifting.withPlan(
          WorkoutPlan(
            items: [
              lift.copyWith(name: 'Other workout'),
              tennis.copyWith(name: 'Tennis with Sam'),
            ],
          ),
        );
        expect(next.links, isEmpty);
      });
    });

    test('a second yes for the same day and item replaces the first', () {
      final first = WorkoutAnswer(
        date: DateTime(2026, 12, 5),
        planItemId: 'lift',
        answeredAt: DateTime(2026, 12, 5, 20),
      );
      final second = WorkoutAnswer(
        date: DateTime(2026, 12, 5),
        planItemId: 'lift',
        answeredAt: DateTime(2026, 12, 6, 8),
      );
      final d = base.withAnswer(first).withAnswer(second);
      expect(d.answers, [second]);
    });

    test('a UTC yes replaces and is taken back by its local day', () {
      final u = utcOffTheLocalDay();
      if (u == null) return markTestSkipped('the zone is UTC');
      final d = base.withAnswer(yes('lift', DateTime(2026, 12, 5)));
      expect(d.withAnswer(yes('lift', u)).answers, hasLength(1));
      expect(d.withoutAnswer(u, 'lift').answers, isEmpty);
    });

    test('a replacement for an older day keeps answers oldest first', () {
      final older = WorkoutAnswer(
        date: DateTime(2026, 12, 4),
        planItemId: 'lift',
        answeredAt: DateTime(2026, 12, 4, 20),
      );
      final d = base
          .withAnswer(older)
          .withAnswer(yes('lift', DateTime(2026, 12, 6)));
      final again = older.copyWith(answeredAt: DateTime(2026, 12, 7));
      expect(d.withAnswer(again).answers.map((a) => a.date.day), [4, 6]);
      expect(d.withAnswer(again).answers.first, again);
    });

    test('a yes for an item not in the plan is ignored', () {
      expect(base.withAnswer(yes('nope', DateTime(2026, 12, 5))), base);
    });

    test('a yes can be taken back', () {
      final d = base
          .withAnswer(yes('lift', DateTime(2026, 12, 5)))
          .withAnswer(yes('lift', DateTime(2026, 12, 6)))
          .withoutAnswer(DateTime(2026, 12, 5, 13), 'lift');
      expect(d.answers.single.date, DateTime(2026, 12, 6));
    });
  });

  group('InMemoryWorkoutsRepository', () {
    test('reads empty, then follows each write', () async {
      final repo = InMemoryWorkoutsRepository();
      expect(await repo.read(), isA<Ok<WorkoutsData>>());
      final saved = await repo.savePlan(const WorkoutPlan(items: [lift]));
      expect((saved as Ok<WorkoutsData>).value.plan.items, [lift]);
      await repo.linkWorkoutType('tennis', null);
      await repo.saveAnswer(yes('lift', DateTime(2026, 12, 5)));
      final read = (await repo.read() as Ok<WorkoutsData>).value;
      expect(read.isLinked('tennis'), isTrue);
      expect(read.answers, hasLength(1));
      await repo.removeAnswer(DateTime(2026, 12, 5), 'lift');
      expect((await repo.read() as Ok<WorkoutsData>).value.answers, isEmpty);
    });

    test('refuses an invalid plan and stores nothing', () async {
      final repo = InMemoryWorkoutsRepository();
      final result = await repo.savePlan(
        const WorkoutPlan(
          items: [PlanItem(id: 'a', name: '', timesPerWeek: 1)],
        ),
      );
      expect(
        (result as Err<WorkoutsData>).failure,
        isA<WorkoutPlanInvalidFailure>(),
      );
      expect(repo.data, WorkoutsData.empty);
    });

    test('failWith fails every call', () async {
      final repo = InMemoryWorkoutsRepository()
        ..failWith = const WorkoutsStorageFailure('no');
      expect(await repo.read(), isA<Err<WorkoutsData>>());
      expect(await repo.savePlan(WorkoutPlan.empty), isA<Err<WorkoutsData>>());
    });
  });
}

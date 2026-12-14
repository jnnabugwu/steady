import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workouts_domain/workouts_domain.dart';

// Friday 2026-12-04 to Thursday 2026-12-10.
final WorkoutWindow window = (
  first: DateTime(2026, 12, 4),
  last: DateTime(2026, 12, 10),
);

const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 3);
const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 2);
const plan = WorkoutPlan(items: [lift, tennis]);

HealthWorkout workout(String type, DateTime start) => HealthWorkout(
  activityType: type,
  start: start,
  end: start.add(const Duration(hours: 1)),
  durationSeconds: 3600,
);

WorkoutAnswer yes(String itemId, DateTime day) =>
    WorkoutAnswer(date: day, planItemId: itemId, answeredAt: day);

WorkoutWeek week({
  Map<String, String?> links = const {},
  List<HealthWorkout> workouts = const [],
  List<WorkoutAnswer> answers = const [],
  WorkoutPlan thePlan = plan,
}) => workoutWeek(
  plan: thePlan,
  links: links,
  workouts: workouts,
  answers: answers,
  window: window,
);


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
  const links = {
    'traditionalStrengthTraining': 'lift',
    'tennis': 'tennis',
    'running': null,
  };

  test('a workout counts toward the item its type is linked to', () {
    final w = week(
      links: links,
      workouts: [
        workout('tennis', DateTime(2026, 12, 6, 9)),
        workout('traditionalStrengthTraining', DateTime(2026, 12, 5, 18)),
        workout('traditionalStrengthTraining', DateTime(2026, 12, 8, 7)),
      ],
    );
    expect(w.items.map((i) => i.item.id), ['lift', 'tennis']);
    expect(w.items[0].recorded, hasLength(2));
    expect(w.items[0].count, 2);
    expect(w.items[0].remaining, 1);
    expect(w.items[0].isDone, isFalse);
    expect(w.items[1].recorded.single.activityType, 'tennis');
    expect(w.other, isEmpty);
    expect(w.unlinked, isEmpty);
  });

  test('recorded workouts are oldest first', () {
    final w = week(
      links: links,
      workouts: [
        workout('tennis', DateTime(2026, 12, 9, 9)),
        workout('tennis', DateTime(2026, 12, 5, 9)),
      ],
    );
    expect(w.items[1].recorded.map((x) => x.start.day), [5, 9]);
  });

  test('"not in the plan" goes to other, and counts toward nothing', () {
    final w = week(
      links: links,
      workouts: [workout('running', DateTime(2026, 12, 5, 7))],
    );
    expect(w.other.single.activityType, 'running');
    expect(w.items.every((i) => i.count == 0), isTrue);
    expect(w.unlinked, isEmpty);
  });

  test('a type with no link is unlinked until the person chooses', () {
    final w = week(
      links: links,
      workouts: [
        workout('yoga', DateTime(2026, 12, 5, 7)),
        workout('yoga', DateTime(2026, 12, 6, 7)),
        workout('swimming', DateTime(2026, 12, 7, 7)),
      ],
    );
    expect(w.unlinked, hasLength(3));
    expect(w.unlinkedTypes, ['yoga', 'swimming']);
    expect(w.other, isEmpty);
    expect(w.items.every((i) => i.count == 0), isTrue);
  });

  test('a link to an item that left the plan reads as other', () {
    final w = week(
      links: {'tennis': 'gone'},
      workouts: [workout('tennis', DateTime(2026, 12, 5, 9))],
    );
    expect(w.other, hasLength(1));
    expect(w.unlinked, isEmpty);
  });

  test('only workouts that started in the window count, by local day', () {
    final w = week(
      links: links,
      workouts: [
        // Thursday before the window, and Friday after it.
        workout('tennis', DateTime(2026, 12, 3, 23, 59)),
        workout('tennis', DateTime(2026, 12, 11)),
        // First and last day, at both ends.
        workout('tennis', DateTime(2026, 12, 4)),
        workout('tennis', DateTime(2026, 12, 10, 23, 59)),
      ],
    );
    expect(w.items[1].recorded.map((x) => x.start.day), [4, 10]);
  });

  test('a UTC start is placed by its local day', () {
    final u = utcOffTheLocalDay();
    if (u == null) return markTestSkipped('the zone is UTC');
    expect(u.day, isNot(5));
    // Local 5 Dec is in the window; its UTC day alone may not be.
    final w = week(
      links: links,
      workouts: [workout('tennis', u)],
      answers: [yes('lift', u)],
    );
    expect(w.items[1].recorded, hasLength(1));
    expect(w.items[0].saidYes, hasLength(1));
    // Local 3 Dec 23:30 is before the window even when its UTC day is the 4th.
    final before = DateTime(2026, 12, 3, 23, 30).toUtc();
    expect(
      week(
        links: links,
        workouts: [workout('tennis', before)],
      ).items[1].recorded,
      isEmpty,
    );
    // A yes (UTC) and a recorded workout (local) on the same local day match.
    final both = week(
      links: links,
      workouts: [workout('tennis', DateTime(2026, 12, 5, 12))],
      answers: [yes('tennis', u)],
    );
    expect(both.items[1].saidYes, isEmpty);
  });

  test('two workouts of one item on one day both count', () {
    final w = week(
      links: links,
      workouts: [
        workout('tennis', DateTime(2026, 12, 5, 8)),
        workout('tennis', DateTime(2026, 12, 5, 18)),
      ],
    );
    expect(w.items[1].count, 2);
    expect(w.items[1].isDone, isTrue);
  });

  group('said yes', () {
    test('counts, and is kept apart from recorded', () {
      final w = week(
        links: links,
        workouts: [workout('tennis', DateTime(2026, 12, 5, 9))],
        answers: [yes('tennis', DateTime(2026, 12, 7))],
      );
      final t = w.items[1];
      expect(t.recorded, hasLength(1));
      expect(t.saidYes, hasLength(1));
      expect(t.count, 2);
      expect(t.remaining, 0);
    });

    test('is not counted twice on a day Health recorded the same item', () {
      final w = week(
        links: links,
        workouts: [workout('tennis', DateTime(2026, 12, 5, 9))],
        answers: [yes('tennis', DateTime(2026, 12, 5))],
      );
      expect(w.items[1].recorded, hasLength(1));
      expect(w.items[1].saidYes, isEmpty);
      expect(w.items[1].count, 1);
    });

    test('still counts on a day Health recorded a different item', () {
      final w = week(
        links: links,
        workouts: [workout('tennis', DateTime(2026, 12, 5, 9))],
        answers: [yes('lift', DateTime(2026, 12, 5))],
      );
      expect(w.items[0].saidYes, hasLength(1));
    });

    test('outside the window, or for an item not in the plan, is ignored', () {
      final w = week(
        answers: [
          yes('lift', DateTime(2026, 12, 3)),
          yes('lift', DateTime(2026, 12, 11)),
          yes('gone', DateTime(2026, 12, 6)),
        ],
      );
      expect(w.items.every((i) => i.saidYes.isEmpty), isTrue);
    });

    test('one per day and item, oldest day first, time of day ignored', () {
      final w = week(
        answers: [
          yes('lift', DateTime(2026, 12, 8)),
          yes('lift', DateTime(2026, 12, 6, 21)),
          yes('lift', DateTime(2026, 12, 6)),
        ],
      );
      expect(w.items[0].saidYes.map((a) => a.date.day), [6, 8]);
    });

    test('works with no workouts and no links at all', () {
      final w = week(answers: [yes('lift', DateTime(2026, 12, 6))]);
      expect(w.items[0].count, 1);
      expect(w.items[0].recorded, isEmpty);
    });
  });

  test('an empty plan has no items, and workouts are other or unlinked', () {
    final w = week(
      thePlan: WorkoutPlan.empty,
      links: {'tennis': null},
      workouts: [
        workout('tennis', DateTime(2026, 12, 5, 9)),
        workout('yoga', DateTime(2026, 12, 5, 9)),
      ],
    );
    expect(w.items, isEmpty);
    expect(w.other, hasLength(1));
    expect(w.unlinked, hasLength(1));
  });

  test('the window is normalized to local midnights', () {
    final w = workoutWeek(
      plan: plan,
      links: const {},
      workouts: const [],
      answers: const [],
      window: (
        first: DateTime(2026, 12, 4, 15),
        last: DateTime(2026, 12, 10, 3),
      ),
    );
    expect(w.window, window);
  });
}

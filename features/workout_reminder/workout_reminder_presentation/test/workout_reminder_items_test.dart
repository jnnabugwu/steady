import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workout_reminder_presentation/workout_reminder_presentation.dart';
import 'package:workouts_domain/workouts_domain.dart';

HealthWorkout recorded(String type, DateTime start) => HealthWorkout(
  activityType: type,
  start: start,
  end: start.add(const Duration(hours: 1)),
  durationSeconds: 3600,
);

void main() {
  const lift = PlanItem(
    id: 'lift',
    name: ' Lift ',
    timesPerWeek: 3,
    days: [DateTime.monday],
  );

  test('the week is Friday to Thursday, as local midnights', () {
    final week = workoutReminderWeekOf(DateTime(2026, 12, 14, 15));
    expect(week.first, DateTime(2026, 12, 11));
    expect(week.last, DateTime(2026, 12, 17));
    // A Friday starts its own week.
    expect(
      workoutReminderWeekOf(DateTime(2026, 12, 18)).first,
      DateTime(2026, 12, 18),
    );
    // Across a year end.
    expect(workoutReminderWeekOf(DateTime(2027, 1, 2)).first, DateTime(2027));
    expect(
      workoutReminderWeekOf(DateTime(2026, 12, 30)).last,
      DateTime(2026, 12, 31),
    );
    expect(
      workoutReminderWeekOf(DateTime(2026, 12, 25)).last,
      DateTime(2026, 12, 31),
    );
  });

  test('counts recorded workouts and yes answers by day, as the week does', () {
    final items = workoutReminderItems(
      data: WorkoutsData(
        plan: const WorkoutPlan(items: [lift]),
        links: const {'running': 'lift'},
        answers: [
          WorkoutAnswer(
            date: DateTime(2026, 12, 13),
            planItemId: 'lift',
            answeredAt: DateTime(2026, 12, 13, 21),
          ),
          // Same day as a recording: the recording counts, not the yes.
          WorkoutAnswer(
            date: DateTime(2026, 12, 12),
            planItemId: 'lift',
            answeredAt: DateTime(2026, 12, 12, 21),
          ),
        ],
      ),
      workouts: [
        recorded('running', DateTime(2026, 12, 12, 7)),
        recorded('running', DateTime(2026, 12, 12, 18)),
        // Not linked: not counted.
        recorded('cycling', DateTime(2026, 12, 13, 7)),
        // The week before.
        recorded('running', DateTime(2026, 12, 10, 7)),
      ],
      today: DateTime(2026, 12, 14),
    );
    final item = items.single;
    expect(item.name, 'Lift');
    expect(item.days, [DateTime.monday]);
    expect(item.doneByDay, {
      DateTime(2026, 12, 12): 2,
      DateTime(2026, 12, 13): 1,
    });
  });

  test('a workout logged by hand counts on its day, so the evening question '
      'is not asked (#340)', () {
    final items = workoutReminderItems(
      data: WorkoutsData(
        plan: const WorkoutPlan(items: [lift]),
        logged: [
          LoggedWorkout(
            id: 'l1',
            date: DateTime(2026, 12, 14),
            name: 'Lift',
            loggedAt: DateTime(2026, 12, 14, 18),
            planItemId: 'lift',
          ),
        ],
      ),
      workouts: const [],
      today: DateTime(2026, 12, 14),
    );
    expect(items.single.doneByDay, {DateTime(2026, 12, 14): 1});
  });

  test('a workout finished from the plan counts on its day, once with the '
      'one Health recorded (#558)', () {
    WorkoutSession session(int day, {bool finished = true}) => WorkoutSession(
      id: 's$day',
      date: DateTime(2026, 12, day),
      planItemId: 'lift',
      workoutId: 'd1',
      name: 'Day 1',
      startedAt: DateTime(2026, 12, day, 18),
      finishedAt: finished ? DateTime(2026, 12, day, 19) : null,
    );
    final items = workoutReminderItems(
      data: WorkoutsData(
        plan: const WorkoutPlan(items: [lift]),
        links: const {'running': 'lift'},
        sessions: [session(12), session(13), session(14, finished: false)],
      ),
      workouts: [recorded('running', DateTime(2026, 12, 12, 18))],
      today: DateTime(2026, 12, 14),
    );
    expect(items.single.doneByDay, {
      DateTime(2026, 12, 12): 1,
      DateTime(2026, 12, 13): 1,
    });
  });
}

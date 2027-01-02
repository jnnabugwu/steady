import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_domain/metrics_domain.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';
import 'package:workouts_domain/workouts_domain.dart';

/// The Friday-Thursday week containing [day], as local midnights: the same
/// week the cairn and the workout week use (`weekStartFor`).
WorkoutReminderWeek workoutReminderWeekOf(DateTime day) {
  final local = day.toLocal();
  final first = weekStartFor(DateTime(local.year, local.month, local.day));
  return (
    first: first,
    // Calendar arithmetic, not `Duration(days: 6)`: across a DST change that
    // would land off midnight.
    last: DateTime(first.year, first.month, first.day + 6),
  );
}

/// The plan as the reminders see it: each item with how many workouts Health
/// recorded for it, workouts logged by hand or done from the plan, and "yes"
/// answers, on each day of the week containing [today]. Counted as the
/// workout week counts them (`workoutWeekOf`), so the reminders and the card
/// never disagree about what's done.
List<WorkoutReminderItem> workoutReminderItems({
  required WorkoutsData data,
  required List<HealthWorkout> workouts,
  required DateTime today,
}) {
  final week = workoutWeekOf(data, workouts, workoutReminderWeekOf(today));
  DateTime dayOf(DateTime d) {
    final local = d.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  return [
    for (final item in week.items)
      () {
        final done = <DateTime, int>{};
        for (final w in item.recorded) {
          done.update(dayOf(w.start), (n) => n + 1, ifAbsent: () => 1);
        }
        for (final a in item.saidYes) {
          done.update(dayOf(a.date), (n) => n + 1, ifAbsent: () => 1);
        }
        for (final w in item.logged) {
          done.update(dayOf(w.date), (n) => n + 1, ifAbsent: () => 1);
        }
        for (final s in item.sessions) {
          done.update(dayOf(s.date), (n) => n + 1, ifAbsent: () => 1);
        }
        return WorkoutReminderItem(
          id: item.item.id,
          name: item.item.name.trim(),
          timesPerWeek: item.item.timesPerWeek,
          days: item.item.days,
          doneByDay: done,
        );
      }(),
  ];
}

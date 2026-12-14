import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:workout_reminder_domain/src/workout_reminder_settings.dart';

part 'workout_reminder_notices.freezed.dart';

/// How many days ahead notices are scheduled: today and the 6 after it.
///
/// Rescheduled at launch, on every return to the app and after every answer
/// or workout read, so someone who opens Steady at least once a week always
/// has the next week's. Someone who hasn't opened it for a week stops
/// getting them, on purpose (like the check-in reminder).
const int workoutReminderHorizonDays = 7;

/// The last this-many days of a Friday-Thursday week are "running out": a
/// morning note may then say what's left even with nothing planned.
const int workoutReminderRunningOutDays = 2;

/// The most items a notification names; the rest are left off the text.
const int workoutReminderMaxNamed = 3;

/// A plan item as the reminders see it, with what's already been done.
///
/// The reminder's own vocabulary, not `PlanItem`: this domain doesn't depend
/// on another feature's. `workout_reminder_presentation` builds it from the
/// plan, Health's workouts and the person's "yes" answers.
@freezed
abstract class WorkoutReminderItem with _$WorkoutReminderItem {
  /// Creates an item. [days] are `DateTime.weekday` numbers (1 Monday to 7
  /// Sunday) and may be empty: an item with no days is never a planned
  /// item, so it never triggers the evening question and never makes a
  /// "today" morning note. [doneByDay] holds, for each local midnight with
  /// something recorded or answered "yes", how many.
  const factory WorkoutReminderItem({
    required String id,
    required String name,
    required int timesPerWeek,
    @Default(<int>[]) List<int> days,
    @Default(<DateTime, int>{}) Map<DateTime, int> doneByDay,
  }) = _WorkoutReminderItem;

  const WorkoutReminderItem._();
}

/// The two notifications.
enum WorkoutReminderKind {
  /// What's planned today, or what's left when the week is running out.
  morning,

  /// "Did you get X in?", answered from the lock screen.
  evening,
}

/// One notification to schedule: at most one of each kind a day.
@freezed
abstract class WorkoutReminderNotice with _$WorkoutReminderNotice {
  /// Creates a notice that arrives at [at] (local), saying [title] and
  /// [body]. [planItemIds] are the items it's about: for the evening, the
  /// ones "Yes, I did" is a yes for.
  const factory WorkoutReminderNotice({
    required WorkoutReminderKind kind,
    required DateTime at,
    required String title,
    required String body,
    required List<String> planItemIds,
  }) = _WorkoutReminderNotice;

  const WorkoutReminderNotice._();
}

/// A Friday-Thursday week as its first and last local midnights.
typedef WorkoutReminderWeek = ({DateTime first, DateTime last});

/// Which days get which notification: today and the next
/// `workoutReminderHorizonDays - 1` days, from [now], for [settings] and
/// [items]. [weekOf] gives the week a day is in (the cairn's Friday-Thursday
/// week), so this stays free of that rule.
///
/// For each day:
///
/// - **Morning** (if on, and its time is after [now]): only when something
///   is planned that day and not done yet, or, in the last two days of the
///   week, when any item still has times left. It says what's left, never
///   what someone is behind on.
/// - **Evening** (if on, and its time is after [now]): only for items
///   **planned for that weekday** with nothing recorded or answered that day
///   and times still left in the week. Items with no days never trigger it.
///   One notification names every such item.
///
/// Nothing for a day with nothing to say, and never more than one of each
/// kind a day. Times are built from the calendar date, so they keep the
/// same clock time across a DST change.
///
/// What counts as "left" is what the data knows: a day after today has
/// nothing done yet, and the next sync, after a workout is recorded or a yes
/// is saved, drops a notice that no longer applies.
List<WorkoutReminderNotice> workoutReminderNotices({
  required DateTime now,
  required WorkoutReminderSettings settings,
  required List<WorkoutReminderItem> items,
  required WorkoutReminderWeek Function(DateTime day) weekOf,
}) {
  if (!settings.anyEnabled || items.isEmpty) return const [];
  final local = now.toLocal();
  final notices = <WorkoutReminderNotice>[];
  for (var i = 0; i < workoutReminderHorizonDays; i++) {
    final day = DateTime(local.year, local.month, local.day + i);
    final week = weekOf(day);
    final daysLeft = _daysBetween(day, week.last) + 1;
    final states = [
      for (final item in items)
        (
          item: item,
          remaining: _remainingOn(item, day, week),
          doneToday: (item.doneByDay[day] ?? 0) > 0,
        ),
    ];

    if (settings.morningEnabled) {
      final at = DateTime(
        day.year,
        day.month,
        day.day,
        settings.morningHour,
        settings.morningMinute,
      );
      if (at.isAfter(local)) {
        final planned = [
          for (final s in states)
            if (s.item.days.contains(day.weekday) &&
                !s.doneToday &&
                s.remaining > 0)
              s,
        ];
        final left = [
          for (final s in states)
            if (s.remaining > 0) s,
        ];
        final runningOut = daysLeft <= workoutReminderRunningOutDays;
        if (planned.isNotEmpty || (runningOut && left.isNotEmpty)) {
          notices.add(
            WorkoutReminderNotice(
              kind: WorkoutReminderKind.morning,
              at: at,
              title: planned.isNotEmpty
                  ? WorkoutReminderText.morningPlannedTitle([
                      for (final s in planned) s.item.name,
                    ])
                  : WorkoutReminderText.morningLeftTitle,
              body: WorkoutReminderText.morningBody(
                left: [
                  for (final s in left) (s.item.name, s.remaining),
                ],
                daysLeft: daysLeft,
              ),
              planItemIds: [
                for (final s in planned.isNotEmpty ? planned : left) s.item.id,
              ],
            ),
          );
        }
      }
    }

    if (settings.eveningEnabled) {
      final at = DateTime(
        day.year,
        day.month,
        day.day,
        settings.eveningHour,
        settings.eveningMinute,
      );
      if (at.isAfter(local)) {
        final asked = [
          for (final s in states)
            if (s.item.days.contains(day.weekday) &&
                !s.doneToday &&
                s.remaining > 0)
              s.item,
        ];
        if (asked.isNotEmpty) {
          final names = [for (final item in asked) item.name];
          notices.add(
            WorkoutReminderNotice(
              kind: WorkoutReminderKind.evening,
              at: at,
              title: WorkoutReminderText.eveningTitle(names),
              body: WorkoutReminderText.eveningBody(plural: names.length > 1),
              planItemIds: [for (final item in asked) item.id],
            ),
          );
        }
      }
    }
  }
  return notices;
}

/// Times [item] has left in [week] as of [day]: what's recorded or answered
/// from the week's first day through [day] is taken off.
int _remainingOn(
  WorkoutReminderItem item,
  DateTime day,
  WorkoutReminderWeek week,
) {
  var done = 0;
  for (final entry in item.doneByDay.entries) {
    final d = entry.key;
    if (!d.isBefore(week.first) && !d.isAfter(day)) done += entry.value;
  }
  final left = item.timesPerWeek - done;
  return left > 0 ? left : 0;
}

/// Calendar days from [from] to [to], unaffected by a DST change.
int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// The notifications' text. Plain, and never "behind", "missed", "streak" or
/// "catch up".
abstract final class WorkoutReminderText {
  /// The morning note's title on a planned day: "Lift is on for today".
  static String morningPlannedTitle(List<String> names) =>
      '${_join(names)} ${names.length == 1 ? 'is' : 'are'} on for today';

  /// The morning note's title when nothing is planned but the week is
  /// running out.
  static const morningLeftTitle = "What's left this week";

  /// The morning note's text: what's left, then the days left. "Tennis: 1
  /// more this week, 3 days left."
  static String morningBody({
    required List<(String, int)> left,
    required int daysLeft,
  }) {
    final named = left.take(workoutReminderMaxNamed).map((e) {
      final (name, remaining) = e;
      return '$name: $remaining more';
    }).join(', ');
    final more = left.length > workoutReminderMaxNamed
        ? ' and ${_others(left.length - workoutReminderMaxNamed)}'
        : '';
    final days = daysLeft == 1 ? '1 day left' : '$daysLeft days left';
    return '$named$more this week, $days.';
  }

  /// The evening question: "Did you get Lift in?".
  static String eveningTitle(List<String> names) =>
      'Did you get ${_join(names)} in?';

  /// The evening text, under the question.
  static String eveningBody({required bool plural}) => plural
      ? "They were planned for today and Apple Health doesn't have them. "
            'Press and hold to answer.'
      : "It was planned for today and Apple Health doesn't have one. "
            'Press and hold to answer.';

  static String _others(int n) => n == 1 ? '1 other' : '$n others';

  /// "A", "A and B", "A, B and C" (the first [workoutReminderMaxNamed]; a
  /// longer list ends "and N others").
  static String _join(List<String> names) {
    final shown = names.take(workoutReminderMaxNamed).toList();
    final extra = names.length - shown.length;
    if (extra > 0) return '${shown.join(', ')} and ${_others(extra)}';
    if (shown.length == 1) return shown.single;
    return '${shown.sublist(0, shown.length - 1).join(', ')} and ${shown.last}';
  }
}

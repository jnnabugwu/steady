import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workouts_domain/src/workout_answer.dart';
import 'package:workouts_domain/src/workout_plan.dart';
import 'package:workouts_domain/src/workouts_data.dart';

part 'workout_week.freezed.dart';

/// A week of local calendar days, first to last inclusive, both at local
/// midnight: the product's Friday to Thursday week. The domain doesn't pick
/// the week; callers build it from `weekStartFor` (`metrics_domain`).
typedef WorkoutWindow = ({DateTime first, DateTime last});

/// One plan item's week.
@freezed
abstract class PlanItemWeek with _$PlanItemWeek {
  /// Creates an item's week.
  const factory PlanItemWeek({
    required PlanItem item,

    /// Workouts Health recorded this week that count toward the item
    /// (their type is linked to it), oldest first.
    required List<HealthWorkout> recorded,

    /// The person's own "yes" answers this week, oldest day first. Shown
    /// apart from [recorded]. A day Health recorded this item on has no
    /// "yes" here: the recorded workout stands, so one day isn't counted
    /// twice.
    required List<WorkoutAnswer> saidYes,
  }) = _PlanItemWeek;

  const PlanItemWeek._();

  /// How many times it was done this week, recorded and said yes together.
  int get count => recorded.length + saidYes.length;

  /// How many are left of the item's times a week, never below 0.
  int get remaining =>
      item.timesPerWeek > count ? item.timesPerWeek - count : 0;

  /// Whether the week's times are done (or more).
  bool get isDone => remaining == 0;
}

/// A week of workouts against a plan: what [workoutWeek] returns.
@freezed
abstract class WorkoutWeek with _$WorkoutWeek {
  /// Creates a week.
  const factory WorkoutWeek({
    required WorkoutWindow window,

    /// One entry per plan item, in plan order.
    required List<PlanItemWeek> items,

    /// Recorded workouts the person linked to "not in the plan" (or whose
    /// item is gone from the plan), oldest first. The week view's "Other".
    required List<HealthWorkout> other,

    /// Recorded workouts of a type the person hasn't chosen for yet, oldest
    /// first. They count toward nothing until chosen.
    required List<HealthWorkout> unlinked,
  }) = _WorkoutWeek;

  const WorkoutWeek._();

  /// The workout types in [unlinked], once each, in order: what to ask.
  List<String> get unlinkedTypes =>
      {for (final w in unlinked) w.activityType}.toList();
}

/// The workout week, pure.
///
/// - A workout is in the week by the **local day it started** (`start`
///   within [window]'s first to last day, inclusive).
/// - It counts toward the plan item its type is linked to in `links`
///   (`WorkoutsData.links`). Linked to "not in the plan", or to an item no
///   longer in the plan, it's in [WorkoutWeek.other]. A type with no link
///   is in [WorkoutWeek.unlinked] and counts toward nothing.
/// - Every recorded workout counts, including two of one item on one day.
/// - A "yes" counts when it's for a plan item and a day in the window, and
///   Health recorded nothing for that item that day. It's a separate list
///   from recorded workouts, so a view can draw it differently.
/// - Nothing here is a "behind" or a streak: only what was done and what's
///   left.
WorkoutWeek workoutWeek({
  required WorkoutPlan plan,
  required Map<String, String?> links,
  required List<HealthWorkout> workouts,
  required List<WorkoutAnswer> answers,
  required WorkoutWindow window,
}) {
  final first = _day(window.first);
  final last = _day(window.last);
  bool inWindow(DateTime day) => !day.isBefore(first) && !day.isAfter(last);

  final inWeek = [
    for (final w in workouts)
      if (inWindow(_day(w.start))) w,
  ]..sort((a, b) => a.start.compareTo(b.start));

  final recordedBy = <String, List<HealthWorkout>>{};
  final other = <HealthWorkout>[];
  final unlinked = <HealthWorkout>[];
  for (final w in inWeek) {
    if (!links.containsKey(w.activityType)) {
      unlinked.add(w);
      continue;
    }
    final itemId = links[w.activityType];
    if (itemId != null && plan.itemById(itemId) != null) {
      recordedBy.putIfAbsent(itemId, () => []).add(w);
    } else {
      other.add(w);
    }
  }

  final items = <PlanItemWeek>[];
  for (final item in plan.items) {
    final recorded = recordedBy[item.id] ?? const <HealthWorkout>[];
    final recordedDays = {for (final w in recorded) _day(w.start)};
    final yes = <WorkoutAnswer>[];
    final seen = <DateTime>{};
    for (final a in answers) {
      final day = _day(a.date);
      if (a.planItemId != item.id ||
          !inWindow(day) ||
          recordedDays.contains(day) ||
          !seen.add(day)) {
        continue;
      }
      yes.add(a);
    }
    yes.sort((a, b) => _day(a.date).compareTo(_day(b.date)));
    items.add(PlanItemWeek(item: item, recorded: recorded, saidYes: yes));
  }

  return WorkoutWeek(
    window: (first: first, last: last),
    items: items,
    other: other,
    unlinked: unlinked,
  );
}

/// [workoutWeek] over the stored [data].
WorkoutWeek workoutWeekOf(
  WorkoutsData data,
  List<HealthWorkout> workouts,
  WorkoutWindow window,
) => workoutWeek(
  plan: data.plan,
  links: data.links,
  workouts: workouts,
  answers: data.answers,
  window: window,
);

DateTime _day(DateTime d) {
  final local = d.toLocal();
  return DateTime(local.year, local.month, local.day);
}

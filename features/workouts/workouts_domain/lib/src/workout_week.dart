import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workouts_domain/src/logged_workout.dart';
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
    /// apart from [recorded]. A day Health recorded this item on, or the
    /// person logged it on, has no "yes" here: that workout stands, so one
    /// day isn't counted twice.
    required List<WorkoutAnswer> saidYes,

    /// Workouts logged by hand toward the item this week (#340), oldest day
    /// first. Each counts, two on one day included.
    @Default(<LoggedWorkout>[]) List<LoggedWorkout> logged,
  }) = _PlanItemWeek;

  const PlanItemWeek._();

  /// How many times it was done this week: recorded, logged and said yes
  /// together.
  int get count => recorded.length + saidYes.length + logged.length;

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

    /// Workouts logged by hand this week that count toward no plan item
    /// (none picked, or theirs left the plan), oldest day first. Shown under
    /// "Other" with [other].
    @Default(<LoggedWorkout>[]) List<LoggedWorkout> otherLogged,
  }) = _WorkoutWeek;

  const WorkoutWeek._();

  /// Every workout logged by hand this week, toward an item or not, oldest
  /// day first.
  List<LoggedWorkout> get allLogged =>
      [for (final i in items) ...i.logged, ...otherLogged]
        ..sort((a, b) => _day(a.date).compareTo(_day(b.date)));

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
/// - A workout logged by hand (#340) is in the week by its day. It counts
///   toward its plan item; with none, toward the item its Health type is
///   linked to; otherwise it's in [WorkoutWeek.otherLogged]. Every one
///   counts, including two on one day, and next to a recorded one: the
///   person added each themselves.
/// - A "yes" counts when it's for a plan item and a day in the window, and
///   Health recorded nothing for that item that day, and nothing was logged
///   for it that day. It's a separate list
///   from recorded workouts, so a view can draw it differently.
/// - Nothing here is a "behind" or a streak: only what was done and what's
///   left.
WorkoutWeek workoutWeek({
  required WorkoutPlan plan,
  required Map<String, String?> links,
  required List<HealthWorkout> workouts,
  required List<WorkoutAnswer> answers,
  required WorkoutWindow window,
  List<LoggedWorkout> logged = const [],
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

  final loggedBy = <String, List<LoggedWorkout>>{};
  final otherLogged = <LoggedWorkout>[];
  final loggedInWeek = [
    for (final w in logged)
      if (inWindow(_day(w.date))) w,
  ];
  for (final w in loggedInWeek) {
    final byType = switch (w.activityType) {
      final type? => links[type],
      null => null,
    };
    final itemId = [w.planItemId, byType].firstWhere(
      (id) => id != null && plan.itemById(id) != null,
      orElse: () => null,
    );
    if (itemId != null) {
      loggedBy.putIfAbsent(itemId, () => []).add(w);
    } else {
      otherLogged.add(w);
    }
  }
  int byDay(LoggedWorkout a, LoggedWorkout b) =>
      _day(a.date).compareTo(_day(b.date));

  final items = <PlanItemWeek>[];
  for (final item in plan.items) {
    final recorded = recordedBy[item.id] ?? const <HealthWorkout>[];
    final itemLogged = [...?loggedBy[item.id]]..sort(byDay);
    final recordedDays = {
      for (final w in recorded) _day(w.start),
      for (final w in itemLogged) _day(w.date),
    };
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
    items.add(
      PlanItemWeek(
        item: item,
        recorded: recorded,
        saidYes: yes,
        logged: itemLogged,
      ),
    );
  }

  return WorkoutWeek(
    window: (first: first, last: last),
    items: items,
    other: other,
    unlinked: unlinked,
    otherLogged: otherLogged..sort(byDay),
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
  logged: data.logged,
);

DateTime _day(DateTime d) {
  final local = d.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// A workout Health recorded on [day]'s local day that looks like the one
/// the person is about to log by hand, or `null`: same [activityType], or a
/// type linked to [planItemId]. The log screen says "Your watch already
/// recorded this" for it (#340, #341), since [workoutWeek] counts both and
/// can't tell they're one workout. With neither given, nothing matches.
HealthWorkout? alreadyRecorded({
  required List<HealthWorkout> workouts,
  required Map<String, String?> links,
  required DateTime day,
  String? planItemId,
  String? activityType,
}) {
  final target = _day(day);
  for (final w in workouts) {
    if (_day(w.start) != target) continue;
    if (activityType != null && w.activityType == activityType) return w;
    if (planItemId != null && links[w.activityType] == planItemId) return w;
  }
  return null;
}

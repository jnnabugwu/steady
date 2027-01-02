import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workouts_domain/src/logged_workout.dart';
import 'package:workouts_domain/src/workout_answer.dart';
import 'package:workouts_domain/src/workout_plan.dart';
import 'package:workouts_domain/src/workout_session.dart';
import 'package:workouts_domain/src/workouts_data.dart';

part 'workout_week.freezed.dart';

/// A week of local calendar days, first to last inclusive, both at local
/// midnight: the product's Friday to Thursday week. The domain doesn't pick
/// the week; callers build it from `weekStartFor` (`metrics_domain`).
typedef WorkoutWindow = ({DateTime first, DateTime last});

/// A session and the workout Apple Health recorded for it: one workout,
/// counted once, as the recorded one.
typedef RecordedSession = ({HealthWorkout workout, WorkoutSession session});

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
    /// person logged it or did it from the plan on, has no "yes" here: that
    /// workout stands, so one day isn't counted twice.
    required List<WorkoutAnswer> saidYes,

    /// Workouts logged by hand toward the item this week (#340), oldest day
    /// first. Each counts, two on one day included.
    @Default(<LoggedWorkout>[]) List<LoggedWorkout> logged,

    /// Finished workouts from the plan toward the item this week (#558) that
    /// Health has no workout for, oldest first: the person's word, like
    /// [logged]. One Health did record is in [recorded] instead, and in
    /// [WorkoutWeek.recordedSessions].
    @Default(<WorkoutSession>[]) List<WorkoutSession> sessions,
  }) = _PlanItemWeek;

  const PlanItemWeek._();

  /// How many the person logged: by hand, or from the plan.
  int get loggedCount => logged.length + sessions.length;

  /// How many times it was done this week: recorded, logged and said yes
  /// together.
  int get count => recorded.length + saidYes.length + loggedCount;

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

    /// Finished workouts from the plan whose item has since left it, and
    /// that Health has no workout for, oldest first. Under "Other" too.
    @Default(<WorkoutSession>[]) List<WorkoutSession> otherSessions,

    /// This week's finished sessions that Health recorded too, oldest first,
    /// each with its workout. They're counted there, not here.
    @Default(<RecordedSession>[]) List<RecordedSession> recordedSessions,
  }) = _WorkoutWeek;

  const WorkoutWeek._();

  /// Every workout logged by hand this week, toward an item or not, oldest
  /// day first.
  List<LoggedWorkout> get allLogged =>
      [for (final i in items) ...i.logged, ...otherLogged]
        ..sort((a, b) => _day(a.date).compareTo(_day(b.date)));

  /// Every finished session this week that Health has no workout for, toward
  /// an item or not, oldest first.
  List<WorkoutSession> get unrecordedSessions =>
      [for (final i in items) ...i.sessions, ...otherSessions]
        ..sort(compareSessions);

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
/// - A finished session of a workout from the plan (#558) is in the week by
///   its day and counts once, toward its plan item, or as a logged workout
///   would once that item is gone. **It and a recorded workout that day that
///   counts toward the same item are one workout**, whichever came first:
///   each recorded workout stands for at most one session, the one that
///   started nearest to it, and only sessions left over are counted. With no
///   item, the same goes for a recorded workout of the session's own type
///   that counts toward nothing. An unfinished session isn't counted.
/// - A "yes" counts when it's for a plan item and a day in the window, and
///   Health recorded nothing for that item that day, and nothing was logged
///   or finished from the plan for it that day. It's a separate list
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
  List<WorkoutSession> sessions = const [],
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
  String? itemFor(String? planItemId, String? activityType) =>
      [planItemId, links[activityType]].firstWhere(
        (id) => id != null && plan.itemById(id) != null,
        orElse: () => null,
      );
  for (final w in loggedInWeek) {
    final itemId = itemFor(w.planItemId, w.activityType);
    if (itemId != null) {
      loggedBy.putIfAbsent(itemId, () => []).add(w);
    } else {
      otherLogged.add(w);
    }
  }
  int byDay(LoggedWorkout a, LoggedWorkout b) =>
      _day(a.date).compareTo(_day(b.date));

  final sessionsBy = <String, List<WorkoutSession>>{};
  final sessionsToNone = <WorkoutSession>[];
  for (final s in [...sessions]..sort(compareSessions)) {
    if (!s.isFinished || !inWindow(_day(s.date))) continue;
    final itemId = itemFor(s.planItemId, s.activityType);
    if (itemId != null) {
      sessionsBy.putIfAbsent(itemId, () => []).add(s);
    } else {
      sessionsToNone.add(s);
    }
  }
  final recordedSessions = <RecordedSession>[];
  List<WorkoutSession> unrecorded(
    List<WorkoutSession> sessions,
    List<HealthWorkout> workouts, {
    bool sameType = false,
  }) {
    final pairs = _pair(sessions, workouts, sameType: sameType);
    recordedSessions.addAll(pairs);
    final paired = {for (final p in pairs) p.session.id};
    return [
      for (final s in sessions)
        if (!paired.contains(s.id)) s,
    ];
  }

  final items = <PlanItemWeek>[];
  for (final item in plan.items) {
    final recorded = recordedBy[item.id] ?? const <HealthWorkout>[];
    final itemLogged = [...?loggedBy[item.id]]..sort(byDay);
    final itemSessions = unrecorded(sessionsBy[item.id] ?? const [], recorded);
    final doneDays = {
      for (final w in recorded) _day(w.start),
      for (final w in itemLogged) _day(w.date),
      for (final s in itemSessions) _day(s.date),
    };
    final yes = <WorkoutAnswer>[];
    final seen = <DateTime>{};
    for (final a in answers) {
      final day = _day(a.date);
      if (a.planItemId != item.id ||
          !inWindow(day) ||
          doneDays.contains(day) ||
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
        sessions: itemSessions,
      ),
    );
  }

  final otherSessions = unrecorded(sessionsToNone, [
    ...other,
    ...unlinked,
  ], sameType: true);

  return WorkoutWeek(
    window: (first: first, last: last),
    items: items,
    other: other,
    unlinked: unlinked,
    otherLogged: otherLogged..sort(byDay),
    otherSessions: otherSessions,
    recordedSessions: recordedSessions
      ..sort((a, b) => compareSessions(a.session, b.session)),
  );
}

/// Which of [workouts] each of [sessions] is, by local day: nearest start
/// first, each used once, so as many pairs a day as there can be. With
/// [sameType], only a workout of the session's own type.
List<RecordedSession> _pair(
  List<WorkoutSession> sessions,
  List<HealthWorkout> workouts, {
  required bool sameType,
}) {
  final candidates =
      [
        for (final (s, session) in sessions.indexed)
          for (final (w, workout) in workouts.indexed)
            if (_day(session.date) == _day(workout.start) &&
                (!sameType || session.activityType == workout.activityType))
              (
                session: s,
                workout: w,
                apart: session.startedAt.difference(workout.start).abs(),
              ),
      ]..sort((a, b) {
        for (final order in [
          a.apart.compareTo(b.apart),
          a.session.compareTo(b.session),
          a.workout.compareTo(b.workout),
        ]) {
          if (order != 0) return order;
        }
        return 0;
      });
  final usedSessions = <int>{};
  final usedWorkouts = <int>{};
  final pairs = <RecordedSession>[];
  for (final c in candidates) {
    if (usedSessions.contains(c.session) || usedWorkouts.contains(c.workout)) {
      continue;
    }
    usedSessions.add(c.session);
    usedWorkouts.add(c.workout);
    pairs.add((workout: workouts[c.workout], session: sessions[c.session]));
  }
  return pairs;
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
  sessions: data.sessions,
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

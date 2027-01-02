import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:workouts_domain/src/logged_workout.dart';
import 'package:workouts_domain/src/workout_answer.dart';
import 'package:workouts_domain/src/workout_plan.dart';
import 'package:workouts_domain/src/workout_session.dart';
import 'package:workouts_domain/src/workout_type_names.dart';

part 'workouts_data.freezed.dart';

/// Everything the workout week keeps on this phone (`workouts.json`): the
/// plan, the links, the answers, the workouts logged by hand and the sessions
/// of workouts from the plan.
///
/// The `with…` methods hold the rules, so the file store and the in-memory
/// one can't differ on them.
@freezed
abstract class WorkoutsData with _$WorkoutsData {
  /// Creates the stored data.
  const factory WorkoutsData({
    @Default(WorkoutPlan.empty) WorkoutPlan plan,

    /// Health workout type code to a plan item's id, or `null` for "not in
    /// the plan". A type with **no entry** is unlinked: the person hasn't
    /// chosen yet, so it's asked once.
    @Default(<String, String?>{}) Map<String, String?> links,

    /// The person's "yes" answers, oldest first.
    @Default(<WorkoutAnswer>[]) List<WorkoutAnswer> answers,

    /// Workouts logged by hand (#340), oldest day first.
    @Default(<LoggedWorkout>[]) List<LoggedWorkout> logged,

    /// Workouts from the plan that were started (#558), oldest first, an
    /// unfinished one included.
    @Default(<WorkoutSession>[]) List<WorkoutSession> sessions,
  }) = _WorkoutsData;

  const WorkoutsData._();

  /// No plan, links, answers, logged workouts or sessions: what a missing or
  /// unreadable file reads as.
  static const empty = WorkoutsData();

  /// Whether the person has chosen for [activityType], including "not in the
  /// plan".
  bool isLinked(String activityType) => links.containsKey(activityType);

  /// The plan item [activityType] counts toward, or `null` when it's not in
  /// the plan or unlinked (see [isLinked]).
  String? planItemIdFor(String activityType) => links[activityType];

  /// Those of [activityTypes] with no choice yet, in order, once each.
  List<String> unlinkedOf(Iterable<String> activityTypes) => {
    for (final t in activityTypes)
      if (!isLinked(t)) t,
  }.toList();

  /// Replaces the plan. A link to an item that's gone becomes unlinked (the
  /// person is asked again), and answers for it are dropped. A workout
  /// logged toward it is kept, and counts under "Other" from then on. Every
  /// session is kept exactly as it was.
  ///
  /// An item called what Health calls a type ("Tennis") gets that type's link
  /// when the type has none, so its workouts count without a visit to "What
  /// counts". A type that counts toward another item stays there. "Not in the
  /// plan" stays too, unless the item is new or was just given that name: the
  /// later choice wins. The file store reads through here with the plan
  /// unchanged, which links a plan saved before this rule.
  WorkoutsData withPlan(WorkoutPlan next) {
    final ids = {for (final item in next.items) item.id};
    final nextLinks = {
      for (final e in links.entries)
        if (e.value == null || ids.contains(e.value)) e.key: e.value,
    };
    for (final item in next.items) {
      final type = workoutTypeNamed(item.name);
      if (type == null || nextLinks[type] != null) continue;
      final before = plan.itemById(item.id);
      final justNamed = before == null || workoutTypeNamed(before.name) != type;
      if (justNamed || !nextLinks.containsKey(type)) nextLinks[type] = item.id;
    }
    // copyWith, so a field this method doesn't know about is carried over.
    return copyWith(
      plan: next,
      logged: [
        for (final w in logged)
          if (w.planItemId case final id? when !ids.contains(id))
            w.copyWith(planItemId: null)
          else
            w,
      ],
      links: nextLinks,
      answers: [
        for (final a in answers)
          if (ids.contains(a.planItemId)) a,
      ],
    );
  }

  /// Links [activityType] to the plan item [planItemId], or to "not in the
  /// plan" when it's `null`. An id that's not in the plan is ignored.
  WorkoutsData withLink(String activityType, String? planItemId) {
    if (planItemId != null && plan.itemById(planItemId) == null) return this;
    return copyWith(links: {...links, activityType: planItemId});
  }

  /// Adds [answer], replacing one for the same day and item. An item that's
  /// not in the plan is ignored.
  WorkoutsData withAnswer(WorkoutAnswer answer) {
    if (plan.itemById(answer.planItemId) == null) return this;
    // Oldest first, as documented: a replacement for an older day goes back
    // in its place, not to the end. The sort is stable (index tie-break).
    final next = [
      for (final a in answers)
        if (!a.sameSlot(answer)) a,
      answer,
    ];
    final order = {for (var i = 0; i < next.length; i++) next[i]: i};
    next.sort((a, b) {
      final byDay = _localDay(a.date).compareTo(_localDay(b.date));
      return byDay != 0 ? byDay : order[a]!.compareTo(order[b]!);
    });
    return copyWith(answers: next);
  }

  /// Adds [workout], or replaces the one with its id. Kept in day order,
  /// oldest first. Refused (unchanged) unless `workout.isValid`; a plan item
  /// that's not in the plan is dropped, so it counts under "Other".
  WorkoutsData withLoggedWorkout(LoggedWorkout workout) {
    if (!workout.isValid) return this;
    final local = workout.date.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    final item = workout.planItemId;
    final kept = workout.copyWith(
      date: day,
      name: workout.name.trim(),
      planItemId: item != null && plan.itemById(item) != null ? item : null,
    );
    final next = [
      for (final w in logged)
        if (w.id != kept.id) w,
      kept,
    ];
    final order = {for (var i = 0; i < next.length; i++) next[i].id: i};
    next.sort((a, b) {
      final byDay = _localDay(a.date).compareTo(_localDay(b.date));
      return byDay != 0 ? byDay : order[a.id]!.compareTo(order[b.id]!);
    });
    return copyWith(logged: next);
  }

  /// Removes the logged workout with [id], if there is one.
  WorkoutsData withoutLoggedWorkout(String id) => copyWith(
    logged: [
      for (final w in logged)
        if (w.id != id) w,
    ],
  );

  /// The sessions that were started and not finished, the latest first.
  List<WorkoutSession> get unfinishedSessions => [
    for (final s in sessions.reversed)
      if (!s.isFinished) s,
  ];

  /// Adds [session], or replaces the one with its id: how a start, each set,
  /// the finish and a later correction are all stored. Kept oldest first.
  /// Refused (unchanged) unless `session.isValid`.
  WorkoutsData withSession(WorkoutSession session) {
    if (!session.isValid) return this;
    return copyWith(
      sessions: [
        for (final s in sessions)
          if (s.id != session.id) s,
        session.copyWith(date: _localDay(session.date)),
      ]..sort(compareSessions),
    );
  }

  /// Removes the session with [id], if there is one.
  WorkoutsData withoutSession(String id) => copyWith(
    sessions: [
      for (final s in sessions)
        if (s.id != id) s,
    ],
  );

  /// Takes back the answer for [planItemId] on [date], if there is one.
  WorkoutsData withoutAnswer(DateTime date, String planItemId) {
    final probe = WorkoutAnswer(
      date: date,
      planItemId: planItemId,
      answeredAt: date,
    );
    return copyWith(
      answers: [
        for (final a in answers)
          if (!a.sameSlot(probe)) a,
      ],
    );
  }
}

DateTime _localDay(DateTime d) {
  final local = d.toLocal();
  return DateTime(local.year, local.month, local.day);
}

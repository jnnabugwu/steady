import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:workouts_domain/src/plan_workout.dart';
import 'package:workouts_domain/src/workout_plan.dart';

part 'workout_session.freezed.dart';

/// The most reps one set can have.
const int loggedSetMaxReps = 999;

/// The heaviest weight one set can have, in either unit.
const double loggedSetMaxWeight = 2000;

/// A new session's id: `s<microseconds since epoch at [now]>`.
String newWorkoutSessionId(DateTime now) => 's${now.microsecondsSinceEpoch}';

/// A weight that was lifted, in the unit it was logged in. Kept as logged,
/// never converted, so 135 lb stays 135 lb.
@freezed
abstract class LiftedWeight with _$LiftedWeight {
  /// Creates a weight of [value] in [unit], pounds or kilograms.
  const factory LiftedWeight(double value, WeightUnit unit) = _LiftedWeight;

  const LiftedWeight._();

  /// Whether it can be stored: more than 0, at most [loggedSetMaxWeight], in
  /// pounds or kilograms. No weight is no [LiftedWeight], never 0.
  bool get isValid =>
      value > 0 && value <= loggedSetMaxWeight && unit != WeightUnit.stones;
}

/// One set that was done. With neither weight nor reps it's ticked off: a
/// time or a distance ("45 sec", "Down & back").
@freezed
abstract class LoggedSet with _$LoggedSet {
  /// Creates a set.
  const factory LoggedSet({
    /// `null` for no weight (a plank, bodyweight).
    LiftedWeight? weight,

    /// How many, 1 to [loggedSetMaxReps], or `null` for a set that's ticked
    /// off.
    int? reps,
  }) = _LoggedSet;

  const LoggedSet._();

  /// Whether it can be stored.
  bool get isValid =>
      (weight?.isValid ?? true) &&
      (reps == null || (reps! >= 1 && reps! <= loggedSetMaxReps));
}

/// An exercise in a [WorkoutSession]: a copy of the plan's, with the sets
/// that were done.
@freezed
abstract class SessionExercise with _$SessionExercise {
  /// Creates an exercise.
  const factory SessionExercise({
    /// The exercise as the plan had it when the session started.
    required PlanExercise planned,

    /// The sets done, in order. More than planned is fine.
    @Default(<LoggedSet>[]) List<LoggedSet> sets,
  }) = _SessionExercise;

  const SessionExercise._();

  /// The plan exercise's id.
  String get id => planned.id;

  /// What it was called.
  String get name => planned.name;

  /// Whether it can be stored.
  bool get isValid => planned.isValid && sets.every((s) => s.isValid);
}

/// A workout from the plan that was started: which one, when, and each set's
/// weight and reps.
///
/// **It keeps its own copy of the workout**, names included, so editing or
/// replacing the plan never changes it. Saved on this iPhone as each set is
/// logged (`workouts.json`), so an unfinished one survives a relaunch. Steady
/// never writes it to Apple Health or CloudKit and never sends it anywhere. The
/// file is part of the person's own device backup, which can be in iCloud.
@freezed
abstract class WorkoutSession with _$WorkoutSession {
  /// Creates a session. To start one from the plan, use
  /// [WorkoutSession.start].
  const factory WorkoutSession({
    /// Stable for its life ([newWorkoutSessionId]).
    required String id,

    /// The day it's for, at local midnight.
    required DateTime date,

    /// The `PlanItem.id` it counts toward. Kept after that item leaves the
    /// plan; it then counts under "Other" (`workoutWeek`).
    required String planItemId,

    /// The [PlanWorkout.id] it was started from.
    required String workoutId,

    /// What the workout was called.
    required String name,

    /// When it was started.
    required DateTime startedAt,

    /// When it was finished, or `null` while it's underway.
    DateTime? finishedAt,

    /// The workout's type, as Apple Health's code, if it had one.
    String? activityType,

    /// What it trained.
    @Default(<WorkoutFocus>[]) List<WorkoutFocus> focuses,

    /// The workout's note.
    String? note,

    /// Times round, for a circuit.
    int? rounds,

    /// The exercises, in the plan's order, with what was done.
    @Default(<SessionExercise>[]) List<SessionExercise> exercises,
  }) = _WorkoutSession;

  /// Starts [workout], from the plan item [item], at [now]: on [now]'s local
  /// day, with nothing logged.
  factory WorkoutSession.start({
    required PlanItem item,
    required PlanWorkout workout,
    required DateTime now,
  }) {
    final local = now.toLocal();
    return WorkoutSession(
      id: newWorkoutSessionId(now),
      date: DateTime(local.year, local.month, local.day),
      planItemId: item.id,
      workoutId: workout.id,
      name: workout.name,
      startedAt: now,
      activityType: workout.activityType,
      focuses: workout.focuses,
      note: workout.note,
      rounds: workout.rounds,
      exercises: [
        for (final e in workout.exercises) SessionExercise(planned: e),
      ],
    );
  }

  const WorkoutSession._();

  /// Whether it was finished. Only a finished session counts.
  bool get isFinished => finishedAt != null;

  /// How many sets [exercise] plans here: its sets in every round.
  int plannedSetsOf(SessionExercise exercise) =>
      exercise.planned.sets * (rounds ?? 1);

  /// Logs [set] as the next one of the exercise [exerciseId].
  WorkoutSession withSet(String exerciseId, LoggedSet set) =>
      _changeSets(exerciseId, (sets) => [...sets, set]);

  /// Changes the set at [index] of the exercise [exerciseId] to [set].
  WorkoutSession withSetAt(String exerciseId, int index, LoggedSet set) =>
      _changeSets(
        exerciseId,
        (sets) => [
          for (final (i, s) in sets.indexed)
            if (i == index) set else s,
        ],
      );

  /// Takes back the set at [index] of the exercise [exerciseId].
  WorkoutSession withoutSet(String exerciseId, int index) => _changeSets(
    exerciseId,
    (sets) => [
      for (final (i, s) in sets.indexed)
        if (i != index) s,
    ],
  );

  /// Finishes it at [now], with sets left or not. A finished one keeps the
  /// time it had.
  WorkoutSession finish(DateTime now) =>
      isFinished ? this : copyWith(finishedAt: now);

  WorkoutSession _changeSets(
    String exerciseId,
    List<LoggedSet> Function(List<LoggedSet>) change,
  ) => copyWith(
    exercises: [
      for (final e in exercises)
        if (e.id == exerciseId) e.copyWith(sets: change(e.sets)) else e,
    ],
  );

  /// Whether it can be stored: it has its ids and a name, and everything
  /// copied from the plan, and every set, is valid. The times' order isn't
  /// checked: a phone whose clock moved can still finish.
  bool get isValid =>
      id.isNotEmpty &&
      planItemId.isNotEmpty &&
      exercises.every((e) => e.isValid) &&
      PlanWorkout(
        id: workoutId,
        name: name,
        activityType: activityType,
        focuses: focuses,
        note: note,
        rounds: rounds,
        exercises: [for (final e in exercises) e.planned],
      ).isValid;
}

/// An exercise the last time it was done, and the session it was in.
typedef LastTime = ({WorkoutSession session, SessionExercise exercise});

/// The last time the exercise [exerciseId], called [name], was done, or
/// `null` for never: from the latest **finished** session in [sessions] with
/// at least one set of it.
///
/// Found by id, so a renamed exercise keeps its past. With no session under
/// that id (the plan was replaced), by [name], ignoring case and the spaces
/// around it.
///
/// With [before], only sessions before that one are looked at, by day and
/// then start: what a past session, or the one underway, compares with.
LastTime? lastTimeFor({
  required List<WorkoutSession> sessions,
  required String exerciseId,
  required String name,
  WorkoutSession? before,
}) {
  final past = [
    for (final s in sessions)
      if (s.isFinished &&
          (before == null ||
              (s.id != before.id && compareSessions(s, before) < 0)))
        s,
  ]..sort((a, b) => compareSessions(b, a));

  LastTime? latest(bool Function(SessionExercise) matches) {
    for (final session in past) {
      for (final exercise in session.exercises) {
        if (exercise.sets.isNotEmpty && matches(exercise)) {
          return (session: session, exercise: exercise);
        }
      }
    }
    return null;
  }

  final wanted = name.trim().toLowerCase();
  return latest((e) => e.id == exerciseId) ??
      latest((e) => e.name.trim().toLowerCase() == wanted);
}

/// Orders sessions oldest first: by day, then by when they started.
int compareSessions(WorkoutSession a, WorkoutSession b) {
  final byDay = _day(a.date).compareTo(_day(b.date));
  return byDay != 0 ? byDay : a.startedAt.compareTo(b.startedAt);
}

DateTime _day(DateTime d) {
  final local = d.toLocal();
  return DateTime(local.year, local.month, local.day);
}

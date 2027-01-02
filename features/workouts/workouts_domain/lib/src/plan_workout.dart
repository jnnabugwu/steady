import 'package:freezed_annotation/freezed_annotation.dart';

part 'plan_workout.freezed.dart';

/// The longest name of something a workout trains that the person wrote
/// themselves, in characters.
const int workoutFocusMaxChars = 20;

/// The most sets an exercise can plan, and the most rounds a workout can
/// have. Far past any real plan: a limit for what's stored, not advice.
const int planMaxSets = 50;

/// A new [PlanWorkout]'s id: `p<microseconds since epoch at [now]>-<sequence>`,
/// with [sequence] counting up within one screen, like `newPlanItemId`. Never
/// derived from its name, and kept for the workout's life.
String newPlanWorkoutId(DateTime now, int sequence) =>
    'p${now.microsecondsSinceEpoch}-$sequence';

/// A new [PlanExercise]'s id, made as [newPlanWorkoutId] is. An exercise
/// keeps its id through every edit, a new name included: it's how "last time"
/// is found (`lastTimeFor`).
String newPlanExerciseId(DateTime now, int sequence) =>
    'e${now.microsecondsSinceEpoch}-$sequence';

/// What a workout trains: one of [builtIn], or the person's own words.
@freezed
abstract class WorkoutFocus with _$WorkoutFocus {
  /// Creates a focus called [name]. For what a person typed or a plan says,
  /// use [WorkoutFocus.named].
  const factory WorkoutFocus(String name) = _WorkoutFocus;

  /// The focus called [text]: the built-in one when it's the same words,
  /// ignoring case and the spaces around them, else the person's own.
  factory WorkoutFocus.named(String text) {
    final own = WorkoutFocus(text.trim());
    return builtIn.firstWhere(own.sameAs, orElse: () => own);
  }

  const WorkoutFocus._();

  /// "Upper body".
  static const upperBody = WorkoutFocus('Upper body');

  /// "Lower body".
  static const lowerBody = WorkoutFocus('Lower body');

  /// "Single leg".
  static const singleLeg = WorkoutFocus('Single leg');

  /// "Full body".
  static const fullBody = WorkoutFocus('Full body');

  /// The ones Steady offers on every workout, in order.
  static const List<WorkoutFocus> builtIn = [
    upperBody,
    lowerBody,
    singleLeg,
    fullBody,
  ];

  /// Whether Steady offers it itself, so it isn't the person's own.
  bool get isBuiltIn => builtIn.any(sameAs);

  /// Whether this and [other] are the same words, ignoring case.
  bool sameAs(WorkoutFocus other) => _key(name) == _key(other.name);

  /// Whether it can be stored: 1 to [workoutFocusMaxChars] characters.
  bool get isValid {
    final length = name.trim().runes.length;
    return length >= 1 && length <= workoutFocusMaxChars;
  }
}

/// How many reps an exercise plans, **as the plan wrote it**: "12–15",
/// "8 each", "45 sec", "Down & back". What's shown is always [text].
@freezed
abstract class PlannedReps with _$PlannedReps {
  /// Creates reps written as [text], with their [count] if they have one.
  const factory PlannedReps({
    /// The plan's own words, never rewritten.
    required String text,

    /// How many reps, to fill in when a set is logged: 12 for "12–15" (the
    /// low end), 8 for "8 each". `null` for a time, a distance or anything
    /// else with no number of reps ("45 sec", "Down & back", "To failure").
    int? count,
  }) = _PlannedReps;

  /// Reps from the plan's own words, with the count read out of them
  /// ([repCountIn]).
  factory PlannedReps.written(String text) =>
      PlannedReps(text: text, count: repCountIn(text));

  const PlannedReps._();

  /// Whether it can be stored: some words, and a count of 1 or more if any.
  bool get isValid => text.trim().isNotEmpty && (count == null || count! >= 1);
}

final _leadingNumber = RegExp(
  r'^\s*(\d{1,3})(?!\d)(?:\s*(?:[-–—]|to)\s*\d+)?(.*)$',
  dotAll: true,
  caseSensitive: false,
);

// What makes a leading number something other than reps: a time or distance
// ("45 sec", "30-second hold", "400m", `30"`), more of a number ("1.5 miles",
// "1:30", "1/2"), a percentage, or sets times reps ("3 x 10").
final _notReps = RegExp(
  r'^(?:\s*-?\s*(?:'
  's|secs?|seconds?|m|mins?|minutes?|h|hrs?|hours?|'
  'meters?|metres?|km|kms|mi|miles?|yds?|yards?|ft|feet|foot|'
  r'laps?|lengths?|cals?|calories|kcal)\b'
  r'|[.,:/]\d'
  r'|\s*%'
  r'|\s*[x×]\s*\d'
  '|\\s*["\'″′”’])',
  caseSensitive: false,
);

/// The number of reps [text] starts with, or `null` when it has none. A range
/// is its low end. It never guesses: a time, a distance, a fraction, or a
/// number further in ("Up to 10") is `null`.
int? repCountIn(String text) {
  final match = _leadingNumber.firstMatch(text);
  if (match == null || _notReps.hasMatch(match[2]!)) return null;
  final count = int.parse(match[1]!);
  return count >= 1 ? count : null;
}

/// One exercise in a [PlanWorkout]: "Goblet squat, 3 sets of 12–15".
@freezed
abstract class PlanExercise with _$PlanExercise {
  /// Creates an exercise.
  const factory PlanExercise({
    /// Stable for its life ([newPlanExerciseId]).
    required String id,

    /// What the plan calls it.
    required String name,

    /// How many reps, as the plan wrote them.
    required PlannedReps reps,

    /// How many sets, 1 to [planMaxSets]. In a circuit, sets in each round.
    @Default(1) int sets,

    /// The plan's note for it ("Slow on the way down").
    String? note,
  }) = _PlanExercise;

  const PlanExercise._();

  /// Whether it can be stored.
  bool get isValid =>
      id.isNotEmpty &&
      name.trim().isNotEmpty &&
      reps.isValid &&
      sets >= 1 &&
      sets <= planMaxSets;
}

/// One workout inside a plan item: "Day 1" of "Lift, 3 times". Steady never
/// writes one; it's the person's own plan (#556).
@freezed
abstract class PlanWorkout with _$PlanWorkout {
  /// Creates a workout.
  const factory PlanWorkout({
    /// Stable for its life ([newPlanWorkoutId]): sessions point at it.
    required String id,

    /// What the plan calls it.
    required String name,

    /// The day it's planned for, `DateTime.monday`..`sunday` (1 to 7), or
    /// `null` for no fixed day.
    int? weekday,

    /// Its workout type, as Apple Health's code (`workoutTypeName`), or
    /// `null` when it has none. It doesn't decide what the workout counts
    /// toward: its plan item does.
    String? activityType,

    /// What it trains, in order, without duplicates ([withFocus]).
    @Default(<WorkoutFocus>[]) List<WorkoutFocus> focuses,

    /// The plan's own note ("Skip if you swim that day").
    String? note,

    /// How many times round, for a circuit, 1 to [planMaxSets]. `null`: not
    /// a circuit.
    int? rounds,

    /// The exercises, in the plan's order.
    @Default(<PlanExercise>[]) List<PlanExercise> exercises,
  }) = _PlanWorkout;

  const PlanWorkout._();

  /// Adds [focus], unless it can't be stored or is already there ignoring
  /// case.
  PlanWorkout withFocus(WorkoutFocus focus) =>
      !focus.isValid || focuses.any(focus.sameAs)
      ? this
      : copyWith(focuses: [...focuses, focus]);

  /// Whether it can be stored: a name, a real weekday, different focuses,
  /// and valid exercises whose ids are all different.
  bool get isValid =>
      id.isNotEmpty &&
      name.trim().isNotEmpty &&
      (weekday == null || (weekday! >= 1 && weekday! <= 7)) &&
      (rounds == null || (rounds! >= 1 && rounds! <= planMaxSets)) &&
      focuses.every((f) => f.isValid) &&
      {for (final f in focuses) _key(f.name)}.length == focuses.length &&
      exercises.every((e) => e.isValid) &&
      {for (final e in exercises) e.id}.length == exercises.length;
}

String _key(String name) => name.trim().toLowerCase();

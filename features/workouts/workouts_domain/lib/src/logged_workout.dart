import 'package:freezed_annotation/freezed_annotation.dart';

part 'logged_workout.freezed.dart';

/// The most minutes a logged workout can have: one day.
const int loggedWorkoutMaxMinutes = 24 * 60;

/// A new logged workout's id: `l<microseconds since epoch at [now]>`. Never
/// derived from its name, so two runs on one day stay two.
String newLoggedWorkoutId(DateTime now) => 'l${now.microsecondsSinceEpoch}';

/// A workout the person logged by hand, from the + sheet (#340, tracking
/// #344): for anyone without a watch, or without a plan.
///
/// Kept on this iPhone only (`workouts.json`), never written to Apple Health
/// and never in Apple Fitness. **No calories, estimated or typed**
/// (`docs/technical_decisions.md`, "Addendum: logging a workout by hand"):
/// it counts as one time, and minutes are optional with no goal.
@freezed
abstract class LoggedWorkout with _$LoggedWorkout {
  /// Creates a logged workout.
  const factory LoggedWorkout({
    /// Stable for its life ([newLoggedWorkoutId]): undo and delete use it.
    required String id,

    /// The day it was done, at local midnight.
    required DateTime date,

    /// What the person called it: a plan item's name, an activity from
    /// onboarding, a Health workout type's name, or their own words.
    required String name,

    /// When it was logged.
    required DateTime loggedAt,

    /// The plan item it counts toward, if the person picked one. `null`
    /// once that item leaves the plan: it then counts under "Other".
    String? planItemId,

    /// The Health workout type code it was picked as, if any (`running`).
    /// With no [planItemId], it counts toward the item that type is linked
    /// to.
    String? activityType,

    /// How long it took, if the person said: 1 to [loggedWorkoutMaxMinutes].
    int? minutes,
  }) = _LoggedWorkout;

  const LoggedWorkout._();

  /// Whether it can be stored: a name, and minutes in range when given.
  bool get isValid =>
      name.trim().isNotEmpty &&
      (minutes == null ||
          (minutes! >= 1 && minutes! <= loggedWorkoutMaxMinutes));
}

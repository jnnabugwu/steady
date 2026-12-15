import 'package:freezed_annotation/freezed_annotation.dart';

part 'health_workout.freezed.dart';

/// The code for a workout type Steady has no name for. A type Apple adds
/// later, or one Steady doesn't map, is this code: never dropped.
const String otherWorkoutType = 'other';

/// One workout read from Apple Health (`HKWorkout`), live and in memory
/// only (CLAUDE.md §1, §7: never `DailyMetricRecord`, CloudKit or a file).
/// Steady never writes a workout to Health.
///
/// A workout is recorded by another app or a watch; this is what Health
/// says, and nothing here is a number Steady worked out.
@freezed
abstract class HealthWorkout with _$HealthWorkout {
  /// Creates a workout.
  const factory HealthWorkout({
    /// Steady's stable code for the `HKWorkoutActivityType`, lowercase
    /// camelCase (`running`, `traditionalStrengthTraining`, `tennis`).
    /// Unmapped types are [otherWorkoutType]. A code, once shipped, never
    /// changes meaning, since a plan will link to it.
    required String activityType,

    /// When the workout started.
    required DateTime start,

    /// When it ended.
    required DateTime end,

    /// The workout's own duration in seconds, as Health reports it (paused
    /// time is not counted), which can be less than `end - start`.
    required int durationSeconds,

    /// The name of the app or watch that recorded it ("Apple Watch",
    /// "Strava"), or `null` when Health gave none.
    String? sourceName,

    /// Active energy in kilocalories, only when the workout recorded it.
    /// `null` is "not recorded", never zero.
    int? activeKcal,
  }) = _HealthWorkout;

  const HealthWorkout._();

  /// The workout's duration.
  Duration get duration => Duration(seconds: durationSeconds);
}

/// A workout type found in Apple Health in a window, with how many were
/// recorded. What the plan's links and onboarding's suggestions come from.
@freezed
abstract class RecordedWorkoutType with _$RecordedWorkoutType {
  /// Creates a type with its count.
  const factory RecordedWorkoutType({
    /// A [HealthWorkout.activityType] code.
    required String activityType,

    /// How many workouts of this type were recorded, at least 1.
    required int count,
  }) = _RecordedWorkoutType;
}

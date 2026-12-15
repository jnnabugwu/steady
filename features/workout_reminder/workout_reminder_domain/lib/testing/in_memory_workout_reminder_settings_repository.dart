import 'package:failures/failures.dart';
import 'package:workout_reminder_domain/workout_reminder_domain.dart';

/// A [WorkoutReminderSettingsRepository] in memory, for tests.
class InMemoryWorkoutReminderSettingsRepository
    implements WorkoutReminderSettingsRepository {
  /// Creates a store holding [settings].
  InMemoryWorkoutReminderSettingsRepository([
    this.settings = WorkoutReminderSettings.initial,
  ]);

  /// The stored settings.
  WorkoutReminderSettings settings;

  /// When set, every call fails with it.
  Failure? failWith;

  @override
  ResultFuture<WorkoutReminderSettings> read() async =>
      failWith != null ? Err(failWith!) : Ok(settings);

  @override
  ResultFuture<WorkoutReminderSettings> save(
    WorkoutReminderSettings next,
  ) async {
    if (failWith != null) return Err(failWith!);
    return Ok(settings = next);
  }
}

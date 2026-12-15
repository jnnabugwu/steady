import 'package:failures/failures.dart';
import 'package:workout_reminder_domain/src/workout_reminder_settings.dart';

/// Where the workout reminders' settings are kept: on this iPhone only.
abstract class WorkoutReminderSettingsRepository {
  /// The stored settings. `WorkoutReminderSettings.initial` (both off) if
  /// there are none, or if what's stored isn't something Steady wrote.
  /// `Err(WorkoutReminderStorageFailure)` if the storage itself can't be
  /// read.
  ResultFuture<WorkoutReminderSettings> read();

  /// Stores [settings] and returns them.
  ResultFuture<WorkoutReminderSettings> save(WorkoutReminderSettings settings);
}

/// The workout reminders' settings couldn't be read or written.
class WorkoutReminderStorageFailure extends Failure {
  /// Creates a [WorkoutReminderStorageFailure].
  const WorkoutReminderStorageFailure(super.message, {super.cause});
}

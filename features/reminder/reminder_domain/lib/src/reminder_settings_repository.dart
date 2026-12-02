import 'package:failures/failures.dart';
import 'package:reminder_domain/src/reminder_settings.dart';

/// Where the reminder's setting is kept: on this iPhone only.
abstract class ReminderSettingsRepository {
  /// The stored setting, or `ReminderSettings.initial` if there's none (or
  /// it can't be read).
  ResultFuture<ReminderSettings> read();

  /// Stores [settings] and returns them.
  ResultFuture<ReminderSettings> save(ReminderSettings settings);
}

/// The reminder's setting couldn't be read or written.
class ReminderStorageFailure extends Failure {
  /// Creates a [ReminderStorageFailure].
  const ReminderStorageFailure(super.message, {super.cause});
}

import 'package:failures/failures.dart';
import 'package:reminder_domain/src/reminder_settings.dart';

/// Where the reminder's setting is kept: on this iPhone only.
abstract class ReminderSettingsRepository {
  /// The stored setting. `ReminderSettings.initial` (off) if there's none,
  /// or if what's stored isn't a setting Steady wrote.
  /// `Err(ReminderStorageFailure)` if the storage itself can't be read.
  ResultFuture<ReminderSettings> read();

  /// Whether the person has ever answered about the reminder, on or off:
  /// anything was stored, even if it can't be read now. `false` means they
  /// were never asked, so Today may offer it (#396).
  ResultFuture<bool> answered();

  /// Stores [settings] and returns them.
  ResultFuture<ReminderSettings> save(ReminderSettings settings);
}

/// The reminder's setting couldn't be read or written.
class ReminderStorageFailure extends Failure {
  /// Creates a [ReminderStorageFailure].
  const ReminderStorageFailure(super.message, {super.cause});
}

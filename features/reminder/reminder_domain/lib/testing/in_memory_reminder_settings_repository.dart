import 'package:failures/failures.dart';
import 'package:reminder_domain/reminder_domain.dart';

/// A [ReminderSettingsRepository] in memory, for tests.
class InMemoryReminderSettingsRepository implements ReminderSettingsRepository {
  /// Creates a store holding [settings].
  InMemoryReminderSettingsRepository([
    this.settings = ReminderSettings.initial,
  ]);

  /// The stored setting.
  ReminderSettings settings;

  /// When set, every call fails with it.
  Failure? failWith;

  @override
  ResultFuture<ReminderSettings> read() async =>
      failWith != null ? Err(failWith!) : Ok(settings);

  @override
  ResultFuture<ReminderSettings> save(ReminderSettings next) async {
    if (failWith != null) return Err(failWith!);
    return Ok(settings = next);
  }
}

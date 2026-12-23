import 'package:failures/failures.dart';
import 'package:reminder_domain/reminder_domain.dart';

/// A [ReminderSettingsRepository] in memory, for tests.
class InMemoryReminderSettingsRepository implements ReminderSettingsRepository {
  /// Creates a store holding [settings], or an empty one (never answered).
  InMemoryReminderSettingsRepository([ReminderSettings? settings])
    : settings = settings ?? ReminderSettings.initial,
      _answered = settings != null;

  /// The stored setting.
  ReminderSettings settings;

  bool _answered;

  /// When set, every call fails with it.
  Failure? failWith;

  @override
  ResultFuture<ReminderSettings> read() async =>
      failWith != null ? Err(failWith!) : Ok(settings);

  @override
  ResultFuture<bool> answered() async =>
      failWith != null ? Err(failWith!) : Ok(_answered);

  @override
  ResultFuture<ReminderSettings> save(ReminderSettings next) async {
    if (failWith != null) return Err(failWith!);
    _answered = true;
    return Ok(settings = next);
  }
}

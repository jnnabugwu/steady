/// The check-in reminder (#211): an evening notification, iPhone only and
/// off until turned on, answered from the lock screen with Logged fully,
/// Partial or Skipped.
///
/// `package:reminder_domain/testing.dart` has in-memory fakes of both
/// interfaces, for tests here and in `app/`.
library;

export 'src/reminder_answer.dart';
export 'src/reminder_schedule.dart';
export 'src/reminder_scheduler.dart';
export 'src/reminder_settings.dart';
export 'src/reminder_settings_repository.dart';

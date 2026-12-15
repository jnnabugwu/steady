/// The workout reminders (#295, tracking #297): an opt-in morning note and
/// an opt-in evening question, both local notifications on this iPhone and
/// separate from the check-in reminder.
///
/// `workoutReminderNotices` is the pure rule for which days get which
/// notification. `package:workout_reminder_domain/testing.dart` has
/// in-memory fakes of both interfaces.
library;

export 'src/workout_reminder_answer.dart';
export 'src/workout_reminder_copy.dart';
export 'src/workout_reminder_notices.dart';
export 'src/workout_reminder_scheduler.dart';
export 'src/workout_reminder_settings.dart';
export 'src/workout_reminder_settings_repository.dart';

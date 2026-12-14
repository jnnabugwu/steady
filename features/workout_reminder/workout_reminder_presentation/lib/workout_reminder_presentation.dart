/// The workout reminders' presentation layer (#295): providers, the sync
/// that saves "Yes, I did" answers given on the lock screen and schedules the
/// next week, and the controller behind the Settings switches. iPhone only.
/// The switches themselves are drawn by the plan screens (#292) and
/// onboarding's screen 9 (#293), through the app layer's
/// `setWorkoutReminders`.
library;

export 'src/providers.dart';
export 'src/workout_reminder_items.dart';
export 'src/workout_reminder_settings_controller.dart';
export 'src/workout_reminder_sync.dart';

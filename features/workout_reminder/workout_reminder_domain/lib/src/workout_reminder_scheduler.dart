import 'package:failures/failures.dart';
import 'package:workout_reminder_domain/src/workout_reminder_answer.dart';
import 'package:workout_reminder_domain/src/workout_reminder_notices.dart';

/// Whether iOS lets Steady show notifications.
enum WorkoutReminderPermission {
  /// The permission sheet hasn't been shown yet.
  notDetermined,

  /// The person said no, or turned Steady's notifications off in iOS
  /// Settings. Only iOS Settings can change it now.
  denied,

  /// Steady may show notifications.
  allowed,
}

/// The phone's notifications, for the workout reminders: the permission, the
/// scheduled notices, and the answers given on them.
///
/// The iOS side is `steady/workout_reminder` (`workout_reminder_data`). Every
/// rule (which days, what they say) is the caller's: this only does what it's
/// told.
abstract class WorkoutReminderScheduler {
  /// Whether Steady may show notifications. Never asks.
  ResultFuture<WorkoutReminderPermission> permission();

  /// Shows iOS's permission sheet if it hasn't been shown, and returns the
  /// answer. Once it has, returns the current permission without asking.
  ResultFuture<WorkoutReminderPermission> requestPermission();

  /// Replaces every scheduled workout notification with [notices]. An empty
  /// list cancels them all.
  ResultFuture<Unit> schedule(List<WorkoutReminderNotice> notices);

  /// "Yes, I did" answers given on a notification and not yet cleared,
  /// oldest first, at most one per day (the latest).
  ResultFuture<List<WorkoutReminderAnswer>> pendingAnswers();

  /// Forgets [answers], once each is saved. One answered again for the same
  /// day since it was read (a different `answeredAt`) is kept.
  ResultFuture<Unit> clearAnswers(List<WorkoutReminderAnswer> answers);

  /// Emits when an answer arrives while Steady is running.
  Stream<void> get answersArrived;

  /// Opens Steady's page in iOS Settings, where its notifications can be
  /// turned back on.
  ResultFuture<Unit> openNotificationSettings();
}

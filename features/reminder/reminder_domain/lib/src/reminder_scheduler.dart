import 'package:failures/failures.dart';
import 'package:reminder_domain/src/reminder_answer.dart';

/// Whether iOS lets Steady show notifications.
enum ReminderPermission {
  /// The permission sheet hasn't been shown yet.
  notDetermined,

  /// The person said no, or turned Steady's notifications off in iOS
  /// Settings. Only iOS Settings can change it now.
  denied,

  /// Steady may show notifications.
  allowed,
}

/// The phone's notifications, for the check-in reminder: its permission,
/// the scheduled reminders, and the answers given on them.
///
/// The iOS side is `steady/checkin_reminder` (`reminder_data`). Every rule
/// (which days, what they say) is the caller's: this only does what it's
/// told.
abstract class ReminderScheduler {
  /// Whether Steady may show notifications. Never asks.
  ResultFuture<ReminderPermission> permission();

  /// Shows iOS's permission sheet if it hasn't been shown, and returns the
  /// answer. Once it has, returns the current permission without asking.
  ResultFuture<ReminderPermission> requestPermission();

  /// Replaces every scheduled check-in reminder with one at each of [times]
  /// (local), for the day each falls on, saying [title] and [body]. An
  /// empty list cancels them all.
  /// A time whose day (local midnight) is in [promises] asks about that
  /// week's promise (#398) instead of [title] and [body].
  ResultFuture<Unit> schedule(
    List<DateTime> times, {
    required String title,
    required String body,
    Map<DateTime, String> promises = const {},
  });

  /// Answers given on a notification and not yet cleared, oldest first, at
  /// most one per day (the latest).
  ResultFuture<List<ReminderAnswer>> pendingAnswers();

  /// Forgets [answers], once each is saved. One answered again for the same
  /// day since it was read (a different `answeredAt`) is kept.
  ResultFuture<Unit> clearAnswers(List<ReminderAnswer> answers);

  /// Emits when an answer arrives while Steady is running.
  Stream<void> get answersArrived;

  /// Opens Steady's page in iOS Settings, where its notifications can be
  /// turned back on.
  ResultFuture<Unit> openNotificationSettings();
}

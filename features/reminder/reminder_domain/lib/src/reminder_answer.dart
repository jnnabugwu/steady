import 'package:freezed_annotation/freezed_annotation.dart';

part 'reminder_answer.freezed.dart';

/// The three answers the notification offers, named like the check-in
/// card's options ("Logged fully", "Partial", "Skipped").
///
/// The reminder's own vocabulary, not `CheckInStatus`: this domain doesn't
/// depend on another feature's. `reminder_presentation` maps it when it
/// saves an answer as a check-in.
enum ReminderChoice {
  /// "Logged fully".
  logged,

  /// "Partial".
  partial,

  /// "Skipped".
  skipped,
}

/// An answer given on the notification, waiting to be saved as that day's
/// check-in.
///
/// iOS can deliver it with Steady in the background and Flutter not
/// running, so the native side keeps it until the app saves it and clears
/// it (`ReminderScheduler.pendingAnswers`, `clearAnswers`).
@freezed
abstract class ReminderAnswer with _$ReminderAnswer {
  /// Creates an answer for [date] (local midnight), given at [answeredAt].
  const factory ReminderAnswer({
    required DateTime date,
    required ReminderChoice choice,
    required DateTime answeredAt,
  }) = _ReminderAnswer;

  const ReminderAnswer._();
}

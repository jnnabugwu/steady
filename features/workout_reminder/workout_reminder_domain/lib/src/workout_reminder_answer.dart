import 'package:freezed_annotation/freezed_annotation.dart';

part 'workout_reminder_answer.freezed.dart';

/// A "Yes, I did" given on the evening notification, waiting to be saved as
/// a "yes" for each item it asked about.
///
/// iOS can deliver it with Steady in the background and Flutter not
/// running, so the native side keeps it until the app saves it and clears
/// it (`WorkoutReminderScheduler.pendingAnswers`, `clearAnswers`). "Not
/// today" is never kept: it saves nothing.
@freezed
abstract class WorkoutReminderAnswer with _$WorkoutReminderAnswer {
  /// Creates an answer for [date] (local midnight) to the items
  /// [planItemIds], given at [answeredAt].
  const factory WorkoutReminderAnswer({
    required DateTime date,
    required List<String> planItemIds,
    required DateTime answeredAt,
  }) = _WorkoutReminderAnswer;

  const WorkoutReminderAnswer._();
}

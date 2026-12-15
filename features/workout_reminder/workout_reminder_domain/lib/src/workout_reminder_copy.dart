/// What the settings lines and the notifications say. Never "behind",
/// "missed", "streak" or "catch up": the plan is something to look back on,
/// not a score (`docs/technical_decisions.md`, "A workout week").
abstract final class WorkoutReminderCopy {
  /// Under the morning switch, before iOS's permission sheet.
  static const morningLine =
      'A note on the days you planned a workout, and near the end of the '
      'week when some are left. It stays on this phone.';

  /// Under the evening switch, before iOS's permission sheet.
  static const eveningLine =
      'On a planned day, one question that evening if Apple Health has no '
      'workout: Yes, I did, or Not today, from the lock screen. It stays on '
      'this phone.';

  /// The evening notification's "Yes" action. Fixed on the native side too,
  /// since iOS needs the titles before Flutter runs.
  static const yesAction = 'Yes, I did';

  /// The evening notification's other action. Saves nothing.
  static const notTodayAction = 'Not today';
}

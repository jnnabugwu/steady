import 'package:reminder_domain/src/reminder_settings.dart';

/// How many days ahead reminders are scheduled: today and the 6 after it.
///
/// Rescheduled at launch, on every return to the app and after every
/// check-in, so someone who opens Steady at least once a week always has
/// the next week's. Someone who hasn't opened it for a week stops getting
/// them, on purpose.
const int reminderHorizonDays = 7;

/// What the notification says. The three answers' titles are fixed on the
/// native side, since iOS needs them before Flutter runs.
abstract final class ReminderCopy {
  /// The banner's title. The check-in card's own eyebrow.
  static const title = "Tonight's check-in";

  /// The banner's text. The check-in card's question, plus how to answer.
  static const body = 'How did tracking go today? Press and hold to answer.';
}

/// When to remind: one local time per day, at [settings]' time, for today
/// and the next `reminderHorizonDays - 1` days.
///
/// - Nothing when the reminder is off.
/// - A day in [checkedInDays] (local midnights) is left out: it's already
///   answered.
/// - A time that's not after [now] is left out, so tonight's is dropped
///   once its time has passed.
///
/// Each time is built from the calendar date and the setting's hour and
/// minute, so it stays at the same clock time across a DST change.
List<DateTime> reminderTimes({
  required DateTime now,
  required ReminderSettings settings,
  required Set<DateTime> checkedInDays,
}) {
  if (!settings.enabled) return const [];
  final local = now.toLocal();
  return [
    for (var i = 0; i < reminderHorizonDays; i++)
      if (DateTime(local.year, local.month, local.day + i) case final day
          when !checkedInDays.contains(day))
        if (DateTime(
              day.year,
              day.month,
              day.day,
              settings.hour,
              settings.minute,
            )
            case final at when at.isAfter(local))
          at,
  ];
}

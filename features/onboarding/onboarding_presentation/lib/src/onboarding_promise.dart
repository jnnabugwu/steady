import 'package:checkin_domain/checkin_domain.dart' show CheckInStatus;

/// A time of day for the evening reminder, 24-hour.
typedef ReminderTime = ({int hour, int minute});

/// Screens 9 and 10's promise and reminder (#403), wired by the app: this
/// package never sees the check-in's or the reminder's (CLAUDE.md §5).
class OnboardingPromise {
  /// Creates the wiring.
  const OnboardingPromise({
    required this.suggestions,
    required this.maxLength,
    required this.load,
    required this.save,
    this.reminder,
    this.checkIn,
  });

  /// A few promises to start from; a tap fills the field.
  final List<String> suggestions;

  /// The longest a promise can be, in characters.
  final int maxLength;

  /// This week's promise, or `null` for none (or one that can't be read).
  final Future<String?> Function() load;

  /// Saves the promise for this week; whether it was saved.
  final Future<bool> Function(String text) save;

  /// The evening reminder, or `null` where there isn't one.
  final OnboardingReminder? reminder;

  /// Today's check-in, or `null` for none on screen 10.
  final OnboardingCheckIn? checkIn;
}

/// Screen 10's check-in for today (#512): the real one, optional, saved the
/// moment it's tapped.
class OnboardingCheckIn {
  /// Creates the wiring.
  const OnboardingCheckIn({
    required this.load,
    required this.save,
    required this.label,
  });

  /// Today's answer so far, or `null` for none (or one that can't be read).
  final Future<CheckInStatus?> Function() load;

  /// Saves today's answer; whether it was saved.
  final Future<bool> Function(CheckInStatus status) save;

  /// The check-in's own words for an answer, in a week with a promise or
  /// without.
  final String Function(CheckInStatus status, {required bool promised}) label;
}

/// Screen 10's evening reminder: offered on, asked for only when the person
/// finishes with it on (#396).
class OnboardingReminder {
  /// Creates the wiring.
  const OnboardingReminder({
    required this.readTime,
    required this.turnOn,
    required this.turnOff,
  });

  /// The stored time, or the default.
  final Future<ReminderTime> Function() readTime;

  /// Turns it on at a time, asking iOS for notifications first; whether
  /// it's on.
  final Future<bool> Function(ReminderTime time) turnOn;

  /// Leaves it off, as a choice.
  final Future<void> Function() turnOff;
}

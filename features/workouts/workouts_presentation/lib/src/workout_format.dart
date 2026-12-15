import 'package:health_sync_domain/health_sync_domain.dart';

/// A name for a Health workout type code: `traditionalStrengthTraining` is
/// "Traditional strength training", [otherWorkoutType] is "Other workout".
String workoutTypeName(String activityType) {
  if (activityType == otherWorkoutType) return 'Other workout';
  final words = activityType
      .replaceAllMapped(RegExp('[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}')
      .trim();
  if (words.isEmpty) return 'Workout';
  return words[0].toUpperCase() + words.substring(1);
}

/// "42 min", "1 h 5 min", "2 h". Under a minute is "1 min": a workout never
/// reads as nothing.
String formatWorkoutDuration(int seconds) {
  final minutes = (seconds / 60).round().clamp(1, 1 << 30);
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// "Dec 11".
String formatShortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// "Sat, Dec 12".
String formatWeekdayDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${formatShortDate(d)}';

/// One letter for the weekday, as the cairn labels its days.
String weekdayLetter(DateTime d) => _weekdays[d.weekday - 1][0];

/// "1,920" for [value].
String formatThousandsInt(int value) {
  final s = value.abs().toString();
  final out = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

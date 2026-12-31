/// The one line Charles says after a check-in (#517).
///
/// The date picks it, **never the answer**, so changing the answer keeps the
/// line, and Kept it, Partly and Not today all get the same one. Bundled and
/// never stored, like the quote of the day.
///
/// Adding one: at the end of its list, since the date picks by place. Glad
/// you showed up, nothing about how the day went.
library;

/// Whether [now] is late enough for the night lines, and for Charles to be
/// asleep: from 9 PM to 6 AM, by the clock.
bool isCharlesNight(DateTime now) =>
    now.hour >= charlesSleepsAt || now.hour < charlesWakesAt;

/// The hour the night lines start and Charles falls asleep: 9 PM.
const charlesSleepsAt = 21;

/// The hour he wakes up: 6 AM.
const charlesWakesAt = 6;

/// The line for a check-in on [day], read at [now]. [newWeek] is the week's
/// first day, when there's no pile yet.
String checkInLine(
  DateTime day, {
  required DateTime now,
  required bool newWeek,
}) {
  final lines = isCharlesNight(now)
      ? checkInNightLines
      : [
          for (final line in checkInDayLines)
            if (!newWeek || !checkInPileLines.contains(line)) line,
        ];
  // Whole calendar days in UTC, so a daylight saving change never skips or
  // repeats a line.
  final days = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(2026)).inDays;
  return lines[days % lines.length];
}

/// Until 9 PM.
const checkInDayLines = [
  'That’s today’s stone.',
  'Good to see you.',
  'One more for the pile.',
  'Thanks for stopping by.',
  'There it is.',
  'Another day, another rock.',
  'Right where it belongs.',
  'I’ll keep an eye on it.',
  'Slow and steady.',
  'Big or small, it counts.',
  'It’ll be here tomorrow.',
];

/// From 9 PM to 6 AM.
const checkInNightLines = [
  'That’s tonight. Sleep well.',
  'Day’s done. Rest easy.',
  'Let’s both get some sleep.',
];

/// The day lines that need a pile already there.
const checkInPileLines = {
  'One more for the pile.',
  'Another day, another rock.',
};

/// The stickers (#314): see-through pictures the person puts on top of their
/// own photo in Instagram Stories or any other app. Drawn on the phone like
/// the Story card (`story_share.dart`), copied or shared as a PNG, never
/// sent to Steady or anyone else (App Store 5.1.3: a share the person makes
/// themselves).
///
/// This file is the pure part: which stickers there are, the week's numbers
/// each reads ([StickerWeek]) and whether a sticker has anything to show.
/// A sticker with nothing to show is left out, never blank. **Left off on
/// purpose:** weight, cravings, anything the coach said, streaks and
/// "missed". The drawing is `sticker_art.dart`; the picker, copy and share
/// are `sticker_sheet.dart`.
library;

import 'dart:ui' show Color;

import 'package:ui_kit/ui_kit.dart';

/// The longest line a person can type for [StickerKind.heSays].
const stickerLineMaxChars = 28;

/// The nine stickers, in the order the picker shows them. [label] is the
/// fixed usage-event label (`stickerLabels`), [title] the picker's name.
enum StickerKind {
  /// The tortoise with his three stones.
  justHim('justHim', 'Just him'),

  /// The week's stones in a row, with "My week".
  weekStones('weekStones', 'Week stones'),

  /// A speech bubble with a short line the person types.
  heSays('heSays', 'He says it'),

  /// "4 workouts this week".
  bigAndLoud('bigAndLoud', 'Big and loud'),

  /// Workouts, steps and check-ins.
  threeInARow('threeInARow', 'Three in a row'),

  /// The plan's items by day.
  workoutGrid('workoutGrid', 'Workout grid'),

  /// One workout: its name and how long.
  oneWorkout('oneWorkout', 'One workout'),

  /// The week's dates with the three stones.
  dateStamp('dateStamp', 'Date stamp'),

  /// The tortoise in his shell, "Rest day".
  tuckedIn('tuckedIn', 'Tucked in');

  StickerKind(this.label, this.title);

  /// The fixed label usage events carry.
  final String label;

  /// The name in the picker.
  final String title;
}

/// The text colours the person picks from.
enum StickerInk {
  /// White, the default: it reads on most photos.
  white(Color(0xFFFFFFFF)),

  /// Steady's teal.
  teal(SteadyColors.accentTeal),

  /// The tan stone's colour.
  tan(SteadyColors.caloriesEaten),

  /// The mauve stone's colour.
  mauve(SteadyColors.caloriesBurned);

  StickerInk(this.color);

  /// The colour.
  final Color color;
}

/// One plan item's row in the workout grid.
class StickerPlanRow {
  /// Creates a row: the item's [name] and, for each of the week's 7 days,
  /// whether something was done.
  StickerPlanRow({required this.name, required List<bool> done})
    : assert(done.length == 7, 'A week has 7 days.'),
      done = List.unmodifiable(done);

  /// The item's name, as the person wrote it.
  final String name;

  /// Done on each day, Friday first.
  final List<bool> done;
}

/// The one workout [StickerKind.oneWorkout] shows.
class StickerWorkout {
  /// Creates the workout's [name] and [seconds].
  const StickerWorkout({required this.name, required this.seconds});

  /// The workout's name ("Tennis").
  final String name;

  /// How long it was, in seconds.
  final int seconds;
}

/// What the stickers read for one Friday–Thursday week. Plain numbers and
/// names, built by the app from the same sources the week cards read; held
/// only while the sheet is open.
class StickerWeek {
  /// Creates the week starting [start] (local midnight, a Friday).
  StickerWeek({
    required this.start,
    required List<LoggingStatus?> checkIns,
    this.workouts = 0,
    this.steps,
    this.plan = const [],
    this.latestWorkout,
  }) : assert(checkIns.length == 7, 'A week has 7 days.'),
       checkIns = List.unmodifiable(checkIns);

  /// The week's first day.
  final DateTime start;

  /// Each day's check-in, Friday first. `null`: no check-in that day.
  final List<LoggingStatus?> checkIns;

  /// Workouts this week: Health's and the person's own "yes" answers.
  final int workouts;

  /// Steps this week, or `null` when Health gave none.
  final int? steps;

  /// The plan's items by day. Empty with no plan.
  final List<StickerPlanRow> plan;

  /// The week's most recent recorded workout, if any.
  final StickerWorkout? latestWorkout;

  /// The week's last day.
  DateTime get end => DateTime(start.year, start.month, start.day + 6);

  /// How many days have a check-in (logged or partial; a skipped day isn't
  /// a stone, and is never shown as "missed").
  int get checkInCount =>
      checkIns.where((s) => s != null && s != LoggingStatus.skipped).length;
}

/// Whether [kind] has anything to show for [week]. [line] is what the person
/// typed for [StickerKind.heSays]. An empty sticker is left out of the
/// picker, never drawn blank.
bool stickerHasContent(
  StickerKind kind,
  StickerWeek week, {
  String line = '',
}) => switch (kind) {
  StickerKind.justHim || StickerKind.dateStamp || StickerKind.tuckedIn => true,
  StickerKind.heSays => line.trim().isNotEmpty,
  StickerKind.weekStones => week.checkInCount > 0,
  StickerKind.bigAndLoud => week.workouts > 0,
  StickerKind.threeInARow =>
    week.workouts > 0 || (week.steps ?? 0) > 0 || week.checkInCount > 0,
  StickerKind.workoutGrid => week.plan.isNotEmpty,
  StickerKind.oneWorkout => week.latestWorkout != null,
};

/// The stickers with something to show, in picker order.
List<StickerKind> availableStickers(StickerWeek week, {String line = ''}) => [
  for (final kind in StickerKind.values)
    if (stickerHasContent(kind, week, line: line)) kind,
];

/// [line] trimmed to [stickerLineMaxChars] characters (code points).
String stickerLine(String line) {
  final trimmed = line.trim();
  final runes = trimmed.runes.toList();
  return runes.length <= stickerLineMaxChars
      ? trimmed
      : String.fromCharCodes(runes.take(stickerLineMaxChars)).trimRight();
}

/// "1h 7m", "45m", "2h": a workout's length for a sticker. Under a minute
/// reads "1m": never nothing.
String stickerDuration(int seconds) {
  final minutes = (seconds / 60).round().clamp(1, 1 << 30);
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '${m}m';
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// "4 workouts this week", "1 workout this week".
String stickerWorkoutsLine(int count) =>
    '$count ${count == 1 ? 'workout' : 'workouts'} this week';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "Dec 11–17", or "Nov 27–Dec 3" across a month.
String stickerDateRange(DateTime start, DateTime end) {
  final first = '${_months[start.month - 1]} ${start.day}';
  return start.month == end.month
      ? '$first–${end.day}'
      : '$first–${_months[end.month - 1]} ${end.day}';
}

/// "12,480" for [value] (non-negative).
String stickerThousands(int value) {
  final s = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

/// Builds [StickerWeek] from what the week cards already read: the check-in
/// week (`days`, seven, Friday first), live Health steps by day (a day
/// without Health's falls back to the stored one on `days`), the workout
/// week's plan rows, its count and the most recent recorded workout.
/// Nothing here is stored or sent.
StickerWeek buildStickerWeek({
  required DateTime start,
  required List<({DateTime date, LoggingStatus? status, int? steps})> days,
  Map<DateTime, int> liveSteps = const {},
  int workouts = 0,
  List<StickerPlanRow> plan = const [],
  StickerWorkout? latestWorkout,
}) {
  var steps = 0;
  var anySteps = false;
  for (final day in days) {
    final value = liveSteps[day.date] ?? day.steps;
    if (value != null && value > 0) {
      steps += value;
      anySteps = true;
    }
  }
  return StickerWeek(
    start: start,
    checkIns: [for (final day in days) day.status],
    workouts: workouts,
    steps: anySteps ? steps : null,
    plan: plan,
    latestWorkout: latestWorkout,
  );
}

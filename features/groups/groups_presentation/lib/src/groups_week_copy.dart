import 'package:groups_domain/groups_domain.dart';

/// The words of a group's week, waves and Today's wave line (#411). "Stones",
/// never what they're about, and a day without one is only "no stone":
/// nobody is told why, and nothing counts anyone's.
abstract final class GroupsWeekCopy {
  /// Read while the week loads.
  static const String loading = "Loading this week's stones";

  /// Under everyone's stones.
  static const String whatAStoneMeans =
      "A stone means they showed up for what they're working on. Gaps happen. "
      'The next stone matters most.';

  /// Waves at someone.
  static const String wave = 'Wave';

  /// In the button's place for the rest of the day.
  static const String waved = 'Waved';

  /// What they picked to send, or what a friend sent.
  static String quoted(WaveLine line) => '“${line.words}”';

  /// Under the sheet's title. Nothing has to be picked.
  static String addALine(String name) =>
      'Add a line if you like. Only $name sees it.';

  /// Sends the wave, with or without a line.
  static const String sendWave = 'Send wave';

  /// Read while it's sent.
  static const String sendingWave = 'Sending your wave';

  /// Under the button.
  static const String oneADay = 'One wave a day to each friend.';

  /// The button as screen readers say it, and the sheet's title.
  static String waveAt(String name) => 'Wave at $name';

  /// In its place once waved, as screen readers say it.
  static String wavedAt(String name, {WaveLine? line}) =>
      ['You waved at $name today', ?line?.words].join(': ');

  /// Under a friend who waved. Without "today" when it was already
  /// yesterday where they are.
  static String wavedAtYou(String name, {required bool today}) =>
      today ? '$name waved at you today' : '$name waved at you';

  /// Today's one line.
  static String waveLine(List<String> names) => switch (names) {
    [final one] => '$one waved at you',
    [final one, final two] => '$one and $two waved at you',
    [final one, ...final rest] => '$one and ${rest.length} others waved at you',
    [] => '',
  };

  /// Over a week that couldn't be read again.
  static String lastLoaded(DateTime at, {required bool use24Hour}) {
    final minute = '${at.minute}'.padLeft(2, '0');
    final time = use24Hour
        ? '${'${at.hour}'.padLeft(2, '0')}:$minute'
        : '${(at.hour + 11) % 12 + 1}:$minute ${at.hour < 12 ? 'AM' : 'PM'}';
    return 'This is from ${_weekdays[at.weekday - 1]} at $time.';
  }

  /// Someone's whole stack, in one sentence. [name] is `null` for the
  /// person's own.
  static String spokenStack({
    required String? name,
    required GroupWeek week,
    required PersonWeek person,
    required DateTime today,
  }) {
    final parts = <String>[];
    var toCome = false;
    for (final day in daysOf(week)) {
      final stone = person.stones[day];
      if (stone == null && day.isAfter(today)) {
        toCome = true;
        continue;
      }
      final which = day == today ? 'today' : weekday(day);
      parts.add('$which ${_spoken(stone)}');
    }
    if (toCome) parts.add('the rest of the week still to come');
    final whose = name == null ? 'Your stones' : "$name's stones";
    return '$whose this week: ${parts.join(', ')}.';
  }

  static String _spoken(GroupStone? stone) => switch (stone) {
    GroupStone.logged => 'full stone',
    GroupStone.partial => 'partial stone',
    null => 'no stone',
  };

  /// The seven days of [week], Friday first.
  static List<DateTime> daysOf(GroupWeek week) => [
    for (var i = 0; i < 7; i++)
      DateTime(week.start.year, week.start.month, week.start.day + i),
  ];

  /// "Friday".
  static String weekday(DateTime day) => _weekdays[day.weekday - 1];

  static const List<String> _weekdays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', //
    'Friday', 'Saturday', 'Sunday',
  ];
}

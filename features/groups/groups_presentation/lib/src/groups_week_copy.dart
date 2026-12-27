import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/wave_extra_view.dart';

/// The words of a group's week, and waves (#411). "Stones",
/// never what they're about, and a day without one is only "no stone":
/// nobody is told why, and nothing counts anyone's.
abstract final class GroupsWeekCopy {
  /// Read while the week loads.
  static const String loading = "Loading this week's stones";

  /// Under everyone's stones.
  static const String whatAStoneMeans =
      "A stone means they showed up for what they're working on. Gaps happen. "
      'The next stone matters most.';

  /// How to wave, while there's a friend left to wave at.
  static const String tapToWave = 'Tap a friend’s cairn to wave.';

  /// In the button's place for the rest of the day.
  static const String waved = 'Waved';

  /// The button beside a friend's wave in the notification center (#480).
  static const String waveBack = 'Wave back';

  /// What they picked to send, or what a friend sent.
  static String quoted(WaveLine line) => '“${line.words}”';

  /// What came with a friend's wave, in the notification center: a line's
  /// words, as in the notification. `null` for a plain wave.
  static String? sentYou(WaveExtra? extra) => switch (extra) {
    final WaveLine line => quoted(line),
    WaveSticker() => 'Sent you a sticker',
    null => null,
  };

  /// Under the sheet's title. Nothing has to be picked.
  static String addSomething(String name) =>
      'Add a line or a sticker if you like. Only $name sees it.';

  /// The sheet's two tabs.
  static const String lines = 'Lines';

  /// The other tab.
  static const String stickers = 'Stickers';

  /// The stickers they've unlocked, which is only there once there's one.
  static const String yours = 'Yours';

  /// The two-tortoise ones, which everyone in a group has.
  static const String betterTogether = 'Better together';

  /// The sheet a new sticker brings (#474).
  static String newStickers(int count) =>
      count == 1 ? 'You have a new sticker' : 'You have $count new stickers';

  /// Under it: what arrived, and what to do with it. Full cairn says why.
  /// [weekEndsToday]: a full week is "this week" only on its Thursday.
  static String yoursToKeep(
    List<WaveSticker> stickers, {
    required bool weekEndsToday,
    required bool canSend,
  }) {
    final cairn = stickers.contains(WaveSticker.fullCairn);
    final others = [
      for (final sticker in stickers)
        if (sticker != WaveSticker.fullCairn) sticker.art.label,
    ];
    final names = others.length < 2
        ? others.join()
        : '${others.take(others.length - 1).join(', ')} and ${others.last}';
    final verb = others.length == 1 ? 'is' : 'are';
    final too = others.isEmpty ? '' : ', and so $verb $names';
    return [
      if (cairn) ...[
        if (weekEndsToday)
          'A stone every day this week.'
        else
          'A stone every day, for a whole week.',
        'Full cairn is yours to keep$too.',
      ] else
        '$names $verb yours to keep.',
      if (canSend)
        'Send ${stickers.length == 1 ? 'it' : 'one'} to a friend with a wave.',
    ].join(' ');
  }

  /// Goes to a group, to wave with the new sticker.
  static const String chooseAFriend = 'Choose a friend';

  /// Closes it.
  static const String notNow = 'Not now';

  /// Closes it when everyone has been waved at today.
  static const String done = 'Done';

  /// The rule, while there are more.
  static const String everySevenStones =
      "There's a new one every seven stones, however long they take.";

  /// Sends the wave, with or without something.
  static const String sendWave = 'Send wave';

  /// Read while it's sent.
  static const String sendingWave = 'Sending your wave';

  /// Under the button.
  static const String oneADay = 'One wave a day to each friend.';

  /// The button as screen readers say it, and the sheet's title.
  static String waveAt(String name) => 'Wave at $name';

  /// In its place once waved, as screen readers say it.
  static String wavedAt(String name, {WaveExtra? extra}) => [
    'You waved at $name today',
    ?switch (extra) {
      final WaveLine line => line.words,
      final WaveSticker sticker => '${sticker.art.label} sticker',
      null => null,
    },
  ].join(': ');

  /// Under a friend who waved. Without "today" when it was already
  /// yesterday where they are.
  static String wavedAtYou(String name, {required bool today}) =>
      today ? '$name waved at you today' : '$name waved at you';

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

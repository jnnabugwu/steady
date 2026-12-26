/// What a wave can carry (#470): something picked from a fixed list, never
/// typed. The server keeps and passes on its [id] only.
sealed class WaveExtra {
  /// What the server and `groups_week.json` call it. Never renamed.
  String get id;

  /// The one called [id], or `null` when there's none or this version of
  /// Steady doesn't know it: the wave then shows as a plain one.
  static WaveExtra? fromId(Object? id) {
    for (final line in WaveLine.values) {
      if (line.id == id) return line;
    }
    return null;
  }
}

/// The lines, in the order they're offered. The server says the same words
/// in the notification (steady-backend's `src/groups/wave-extras.ts`):
/// change them together.
enum WaveLine implements WaveExtra {
  /// "Thinking of you".
  thinkingOfYou('line.thinking-of-you', 'Thinking of you'),

  /// "Rooting for you".
  rootingForYou('line.rooting-for-you', 'Rooting for you'),

  /// "Glad you’re here".
  gladYoureHere('line.glad-youre-here', 'Glad you’re here'),

  /// "We’ve got this".
  weveGotThis('line.weve-got-this', 'We’ve got this'),

  /// "One day at a time".
  oneDayAtATime('line.one-day-at-a-time', 'One day at a time'),

  /// "Take it gently".
  takeItGently('line.take-it-gently', 'Take it gently'),

  /// "Hope today’s a good one".
  hopeTodaysGood('line.hope-todays-good', 'Hope today’s a good one'),

  /// "Thank you".
  thankYou('line.thank-you', 'Thank you');

  WaveLine(this.id, this.words);

  @override
  final String id;

  /// What it says.
  final String words;
}

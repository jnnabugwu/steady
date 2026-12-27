/// What a wave can carry (#470): something picked from a fixed list, never
/// typed. The server keeps and passes on its [id] only.
sealed class WaveExtra {
  /// What the server and `groups_week.json` call it. Never renamed.
  String get id;

  /// The one called [id], or `null` when there's none or this version of
  /// Steady doesn't know it: the wave then shows as a plain one.
  static WaveExtra? fromId(Object? id) {
    for (final extra in const <WaveExtra>[
      ...WaveLine.values,
      ...WaveSticker.values,
    ]) {
      if (extra.id == id) return extra;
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

/// Charles's stickers a wave can carry (#472). `ui_kit`'s `CharlesSticker`
/// draws the one with the same name. The ids are steady-backend's
/// (`src/groups/wave-extras.ts`): a new one goes there first, and is never
/// changed or reused.
enum WaveSticker implements WaveExtra {
  // Better together: everyone in a group has these.

  /// "Stargazing".
  stargazing('sticker.stargazing'),

  /// "Room for two".
  roomForTwo('sticker.room-for-two'),

  /// "High five".
  highFive('sticker.high-five'),

  /// "Gym buddies".
  gymBuddies('sticker.gym-buddies'),

  /// "Run with me".
  runWithMe('sticker.run-with-me'),

  /// "Building together".
  buildingTogether('sticker.building-together'),

  /// "Hop on".
  hopOn('sticker.hop-on'),

  /// "The whole crew".
  wholeCrew('sticker.whole-crew'),

  /// "Cozy for two".
  cozyForTwo('sticker.cozy-for-two'),

  /// "Dance with me".
  danceWithMe('sticker.dance-with-me'),

  // Unlocked, one every seven stones, in this order (#474).

  /// "Hi there".
  hiThere('sticker.hi-there'),

  /// "Gym time".
  gymTime('sticker.gym-time'),

  /// "Cat nap".
  catNap('sticker.cat-nap'),

  /// "Thank you".
  thankYou('sticker.thank-you'),

  /// "Going for a run".
  goingForARun('sticker.going-for-a-run'),

  /// "Sending a hug".
  sendingAHug('sticker.sending-a-hug'),

  /// "Water break".
  waterBreak('sticker.water-break'),

  /// "Here for you".
  hereForYou('sticker.here-for-you'),

  /// "Stretch it out".
  stretchItOut('sticker.stretch-it-out'),

  /// "Swim day".
  swimDay('sticker.swim-day'),

  // Once, for the first week with a stone every day.

  /// "Full cairn".
  fullCairn('sticker.full-cairn'),

  // The cozy pack (#475): unlocked after the first ten, the same way.

  /// "Cozy".
  cozy('sticker.cozy'),

  /// "Snow day".
  snowDay('sticker.snow-day'),

  /// "Blanket day".
  blanketDay('sticker.blanket-day'),

  /// "Tea time".
  teaTime('sticker.tea-time'),

  /// "Campfire".
  campfire('sticker.campfire');

  WaveSticker(this.id);

  @override
  final String id;

  /// The ones everyone in a group has from the start.
  static const List<WaveSticker> betterTogether = [
    stargazing,
    roomForTwo,
    highFive,
    gymBuddies,
    runWithMe,
    buildingTogether,
    hopOn,
    wholeCrew,
    cozyForTwo,
    danceWithMe,
  ];

  /// The ones seven stones bring, in this order (#474). New packs go at the
  /// end. [fullCairn] isn't one: a full week brings it.
  static const List<WaveSticker> unlockOrder = [
    hiThere,
    gymTime,
    catNap,
    thankYou,
    goingForARun,
    sendingAHug,
    waterBreak,
    hereForYou,
    stretchItOut,
    swimDay,
    // The cozy pack.
    cozy,
    snowDay,
    blanketDay,
    teaTime,
    campfire,
  ];
}

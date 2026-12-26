// Each sticker's label says what it is.
// ignore_for_file: public_member_api_docs

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/stickers/sticker_art.dart';
import 'package:ui_kit/src/stickers/sticker_pen.dart';

/// Charles's stickers (#472): what a wave can carry, drawn from the mascot's
/// own shapes, with no image files.
///
/// Which of them someone has, and what the server calls each, is the Groups
/// feature's business. The mascot's rules hold for all of them: calm, never
/// sad, the stones never fall, and nothing about weight or streaks.
enum CharlesSticker {
  // Better together: Charles and his friends.
  stargazing('Stargazing'),
  roomForTwo('Room for two'),
  highFive('High five'),
  gymBuddies('Gym buddies'),
  runWithMe('Run with me'),
  buildingTogether('Building together'),
  hopOn('Hop on'),
  wholeCrew('The whole crew'),
  cozyForTwo('Cozy for two'),
  danceWithMe('Dance with me'),

  // The first ten to unlock, in order.
  hiThere('Hi there'),
  gymTime('Gym time'),
  catNap('Cat nap'),
  thankYou('Thank you'),
  goingForARun('Going for a run'),
  sendingAHug('Sending a hug'),
  waterBreak('Water break'),
  hereForYou('Here for you'),
  stretchItOut('Stretch it out'),
  swimDay('Swim day'),

  /// For the first week with a stone every day.
  fullCairn('Full cairn'),

  // The cozy pack (#475).
  cozy('Cozy'),
  snowDay('Snow day'),
  blanketDay('Blanket day'),
  teaTime('Tea time'),
  campfire('Campfire'),

  // Drawn, for packs to come.
  goodMorning('Good morning'),
  goodNight('Good night'),
  ok('OK!'),
  thinkingOfYou('Thinking of you'),
  takeItSlow('Take it slow'),
  breathe('Breathe'),
  resting('Resting'),
  bubbleBath('Bubble bath'),
  littleDance('Little dance'),
  yay('Yay!'),
  rootingForYou('Rooting for you'),
  betterTogether('Better together'),
  sunnyDay('Sunny day'),
  flowerCrown('Flower crown'),
  growing('Growing'),
  goodCompany('Good company'),
  brighterDays('Brighter days'),
  happyBirthday('Happy birthday'),
  goodLuck('Good luck'),
  bookTime('Book time'),
  onMyWay('On my way'),
  goodTunes('Good tunes'),
  aNoteForYou('A note for you'),
  sorry('Sorry'),
  haha('Haha'),
  hmm('Hmm…'),
  superYou('Super you'),
  taDa('Ta-da!'),
  floatingBy('Floating by'),
  rainyDay('Rainy day'),
  beachDay('Beach day'),
  movieNight('Movie night'),
  gameNight('Game night'),
  feelingCreative('Feeling creative');

  CharlesSticker(this.label);

  /// Its name, as people see it and as screen readers say it.
  final String label;
}

/// One of [CharlesSticker], [width] wide, with a white die-cut edge.
///
/// Screen readers say its name; leave it out with [ExcludeSemantics] where
/// something around it already does.
class CharlesStickerArt extends StatelessWidget {
  /// Draws [sticker].
  const CharlesStickerArt(this.sticker, {this.width = 120, super.key});

  /// Which one.
  final CharlesSticker sticker;

  /// How wide. The height follows ([heightFor]).
  final double width;

  /// The height of a sticker [width] wide.
  static double heightFor(double width) =>
      width * StickerPen.view.height / StickerPen.view.width;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    image: true,
    label: '${sticker.label} sticker',
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size(width, heightFor(width)),
        painter: _StickerPainter(sticker),
      ),
    ),
  );
}

class _StickerPainter extends CustomPainter {
  const _StickerPainter(this.sticker);

  final CharlesSticker sticker;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / StickerPen.view.width)
      ..translate(-StickerPen.view.left, -StickerPen.view.top);
    // All of the edge first, so it never crosses the drawing.
    for (final edge in const [true, false]) {
      drawSticker(StickerPen(canvas, edge: edge), sticker);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StickerPainter oldDelegate) =>
      oldDelegate.sticker != sticker;
}

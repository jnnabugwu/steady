// Colours, shells, eyes and legs named for what they are.
// ignore_for_file: public_member_api_docs
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/stickers/sticker_pen.dart';

/// The colours the drawings use, by what they're called while drawing.
abstract final class Ink {
  static const Color white = SteadyColors.stickerWhite;
  static const Color black = SteadyColors.bgBase;
  static const Color tan = SteadyColors.caloriesEaten;
  static const Color purple = SteadyColors.caloriesBurned;
  static const Color blue = SteadyColors.steps;
  static const Color teal = SteadyColors.accentTeal;
  static const Color paleBlue = SteadyColors.mascotBlueLight;
  static const Color sage = SteadyColors.mascotSage;
  static const Color olive = SteadyColors.mascotOliveSage;
  static const Color grey = SteadyColors.textSecondary;
  static const Color pink = SteadyColors.stickerPink;
  static const Color coral = SteadyColors.stickerCoral;
  static const Color yellow = SteadyColors.stickerYellow;
  static const Color sand = SteadyColors.stickerSand;
}

/// A shell's colours. Charles's is teal; his friends' are the stones'.
enum Shell {
  teal(
    SteadyColors.mascotShellLight,
    SteadyColors.accentTeal,
    SteadyColors.mascotShellDeep,
    SteadyColors.mascotShellRim,
  ),
  blue(
    SteadyColors.stickerBlueShellLight,
    SteadyColors.steps,
    SteadyColors.stickerBlueShellDeep,
    SteadyColors.stickerBlueShellRim,
  ),
  purple(
    SteadyColors.stickerPurpleShellLight,
    SteadyColors.caloriesBurned,
    SteadyColors.stickerPurpleShellDeep,
    SteadyColors.stickerPurpleShellRim,
  ),
  tan(
    SteadyColors.stickerTanShellLight,
    SteadyColors.caloriesEaten,
    SteadyColors.stickerTanShellDeep,
    SteadyColors.stickerTanShellRim,
  );

  Shell(this.light, this.middle, this.deep, this.rim);

  final Color light;
  final Color middle;
  final Color deep;
  final Color rim;
}

/// His eyes. Never sad.
enum Eyes { open, closed, laughing, shades }

/// What his legs are doing.
enum Legs {
  standing,

  /// Shorter, under a trainer each.
  running,

  /// Tucked up: resting, or off the ground.
  tucked,

  /// Only the back one: the front one is drawn by the sticker.
  backOnly,

  /// Only the back one, longer, for a stretch.
  stretching,

  /// None: the sticker draws them.
  none,
}

const _flat = [0.0, 0.0, 0.0];

/// Charles, in the mascot's own shapes: facing right, his feet at about 83.
extension StickerParts on StickerPen {
  /// Him or a friend ([shell]). [onHead] is drawn with the head, so it nods
  /// with it; [onShell] goes over the shell and under the stones.
  void tortoise({
    int stones = 3,
    Shell shell = Shell.teal,
    Eyes eyes = Eyes.open,
    Legs legs = Legs.standing,
    double nod = 0,
    List<double> lean = _flat,
    VoidCallback? onHead,
    VoidCallback? onShell,
    VoidCallback? arm,
  }) {
    shape('M23 72.2Q16.5 71.6 11.5 76.4Q17.5 78.6 23 76.6z', Ink.sage);
    _legs(legs);
    head(eyes: eyes, nod: nod, onHead: onHead);
    arm?.call();
    dome(shell);
    onShell?.call();
    this.stones(stones, lean: lean);
  }

  void _legs(Legs legs) {
    switch (legs) {
      case Legs.standing:
        box(25.2, 72, 10.8, 11.2, 4.6, Ink.olive);
        box(56.2, 72, 10.8, 11.2, 4.6, Ink.olive);
      case Legs.running:
        box(25.2, 72, 10.8, 8, 3, Ink.olive);
        _trainer(23);
        box(56.2, 72, 10.8, 8, 3, Ink.olive);
        _trainer(55);
      case Legs.tucked:
        box(25.2, 72, 10.8, 9, 4, Ink.olive);
        box(56.2, 72, 10.8, 9, 4, Ink.olive);
      case Legs.backOnly:
        box(25.2, 72, 10.8, 11.2, 4.6, Ink.olive);
      case Legs.stretching:
        box(25.2, 72, 10.8, 13.5, 4.6, Ink.olive);
      case Legs.none:
        break;
    }
  }

  void _trainer(double x) {
    shape('M$x 78h9q1 3 5 3.6q2 .4 2 3.4h-16z', Ink.coral);
    box(x - .6, 84, 17.2, 2.6, 1.3, Ink.white);
  }

  /// His head, with [onHead] over his face.
  void head({Eyes eyes = Eyes.open, double nod = 0, VoidCallback? onHead}) =>
      turn(nod, 74, 66, () {
        dot(81, 64.8, 9, Ink.sage);
        oval(80.3, 66.2, 1.9, 1.2, Ink.pink.withValues(alpha: .6));
        switch (eyes) {
          case Eyes.open:
            dot(83.6, 62.6, 1.7, Ink.black);
            dot(84.15, 62.05, .6, Ink.white);
          case Eyes.closed:
            line('M81.6 62.6q2 1.8 4 0', Ink.black, 1.1);
          case Eyes.laughing:
            line('M81.2 63.4q2.3 -3 4.6 0', Ink.black, 1.3);
          case Eyes.shades:
            box(78.5, 60, 6.2, 4.4, 1.8, Ink.black);
            box(85.4, 60, 4.8, 4.4, 1.8, Ink.black);
            line('M73 61.2L79 61.2', Ink.black, 1.2);
        }
        line('M81.5 67.6q2.3 1.7 4.6 0', SteadyColors.mascotSageDeep, .9);
        onHead?.call();
      });

  /// The shell.
  void dome([Shell shell = Shell.teal]) {
    oval(47, 74, 31.5, 3.5, shell.rim);
    shape(
      'M17 74A30 26 0 0 1 77 74z',
      shell.middle,
      topToBottom: [shell.light, shell.middle, shell.deep],
    );
    oval(38.5, 55, 6.25, 2.8, SteadyColors.mascotShellHighlight, turn: -20);
  }

  /// The first [count] of the icon's stones, bottom first, each moved
  /// sideways by its [lean].
  void stones(int count, {List<double> lean = _flat}) {
    if (count > 0) oval(46.2 + lean[0], 44.2, 12.9, 4.9, Ink.tan);
    if (count > 1) oval(46.9 + lean[1], 36.2, 9.5, 4.2, Ink.purple);
    if (count > 2) oval(46.3 + lean[2], 28.6, 6.4, 3.5, Ink.blue);
  }

  /// One of two, on the left and smaller, so both fit.
  void onLeft(VoidCallback draw, {double x = -9}) => at(x, 36, draw, k: .6);

  /// The other of two, on the right, facing the first.
  void onRight(VoidCallback draw, {double x = -9}) =>
      at(108 - x, 36, draw, k: .6, flip: true);

  /// A small heart about ([x], [y]).
  void heart(double x, double y, double k, [Color color = Ink.pink]) => at(
    x,
    y,
    () => shape('M0 3C-6 -2 -4 -7 0 -4C4 -7 6 -2 0 3z', color),
    k: k,
  );

  /// A four-pointed star; white, it's a snowflake.
  void star(double x, double y, double k, [Color color = Ink.yellow]) => at(
    x,
    y,
    () =>
        shape('M0 -4L1.2 -1.2L4 0L1.2 1.2L0 4L-1.2 1.2L-4 0L-1.2 -1.2z', color),
    k: k,
  );

  /// A five-petalled flower.
  void flower(
    double x,
    double y, [
    double k = 1,
    Color petals = Ink.pink,
    Color middle = Ink.yellow,
  ]) => at(x, y, () {
    for (var i = 0; i < 5; i++) {
      final angle = i * 2 * math.pi / 5;
      dot(2.3 * math.cos(angle), 2.3 * math.sin(angle), 1.7, petals);
    }
    dot(0, 0, 1.4, middle);
  }, k: k);

  /// A drop of water.
  void drop(double x, double y, double k, [Color color = Ink.blue]) => at(
    x,
    y,
    () => shape('M0 -5Q4 0 4 2.5A4 4 0 0 1 -4 2.5Q-4 0 0 -5z', color),
    k: k,
  );

  /// A dash of rain.
  void rain(double x, double y) => line('M$x ${y}l-1.5 4', Ink.blue, 1.6);

  /// A sleepy Z.
  void z(double x, double y, double k) =>
      at(x, y, () => line('M0 0h5l-5 6h5', Ink.blue, 1.7), k: k);

  /// A music note.
  void note(double x, double y, Color color) {
    oval(x, y, 2.6, 2, color, turn: -15);
    line('M${x + 2.2} ${y - .5}v-9l5 -1.5v3', color, 1.5);
  }

  /// Three dashes behind him: he's on the move.
  void motion(String d, [double width = 1.8]) => line(d, Ink.grey, width);

  /// A small cloud.
  void cloud(double x, double y, double k) => at(x, y, () {
    oval(-7, 1, 6, 4.6, Ink.white);
    oval(0, -1.5, 7.5, 6.5, Ink.white);
    oval(8, 1, 6, 4.6, Ink.white);
  }, k: k);

  /// A speech bubble with its tail at the lower left.
  void bubble(double x, double y, double w, double h) {
    box(x, y, w, h, 9, Ink.white);
    shape('M${x + 16} ${y + h - 2}l-2 9l10 -8z', Ink.white);
  }

  /// A crescent moon.
  void moon() =>
      shape('M74 9A10 10 0 1 0 83 23A8.5 8.5 0 0 1 74 9z', Ink.yellow);

  /// The sun, [r] across the middle, with its rays.
  void sun(double x, double y, double r) {
    dot(x, y, r, Ink.yellow);
    for (var i = 0; i < 8; i++) {
      at(
        x,
        y,
        () => turn(
          i * 45,
          0,
          0,
          () => box(-1.1, -r - 7, 2.2, 4.4, 1.1, Ink.yellow),
        ),
      );
    }
  }

  // What he wears. Each sits on the head as [head] draws it.

  /// A headband, for anything active.
  void headband() =>
      shape('M72.6 61.5Q80 55.5 89.3 60.8L89.9 64Q80 59 72 64.5z', Ink.coral);

  /// A nightcap.
  void nightcap() {
    shape(
      'M72.5 60Q75 49 86 50Q96 52 97 63Q90 55.5 89.5 59.5Q80 55 72.5 60z',
      Ink.blue,
    );
    dot(97, 64.5, 2.4, Ink.white);
  }

  /// A woolly hat.
  void beanie() {
    shape('M72.3 60Q73 51 82 51.5Q90 52.5 89.7 60z', Ink.pink);
    box(71.5, 57.8, 19, 3.6, 1.8, Ink.white);
    dot(82, 50.5, 2.5, Ink.white);
  }

  /// A party hat.
  void partyHat() {
    shape('M75.5 57.5L84 41L88.5 58Q82 54.5 75.5 57.5z', Ink.purple);
    dot(84, 41, 2.2, Ink.yellow);
    dot(82, 51, 1.1, Ink.white);
    dot(85.5, 54, 1.1, Ink.yellow);
  }

  /// A crown of flowers.
  void flowerCrown() {
    flower(74.5, 58, 1, Ink.white);
    flower(79, 55.4, 1.1);
    flower(84.3, 55.4, 1, Ink.blue);
    flower(88.5, 58.5, .9, Ink.white);
  }

  /// Swimming goggles.
  void goggles() {
    line('M73 61.5L79 61.5', Ink.black, 1.6);
    box(77.8, 58.8, 7.4, 6.6, 3, Ink.yellow);
    box(85.6, 58.8, 5.2, 6.6, 2.4, Ink.yellow);
    box(79.3, 60.2, 4.4, 3.8, 1.8, SteadyColors.statusPartial);
    box(86.6, 60.2, 3, 3.8, 1.4, SteadyColors.statusPartial);
  }

  /// Reading glasses.
  void readingGlasses() {
    const rims = SteadyColors.stickerWood;
    line('M78.7 62.6a3.9 3.9 0 1 0 7.8 0a3.9 3.9 0 1 0 -7.8 0', rims, 1.2);
    line('M86.7 62.6a2.5 2.5 0 1 0 5 0a2.5 2.5 0 1 0 -5 0', rims, 1.2);
    line('M73.5 61.5L78.7 62', rims, 1.2);
  }

  /// Headphones.
  void headphones() {
    line('M77 66Q71.5 51 83 53Q87 54 88.5 57.5', Ink.purple, 2.8);
    oval(77.2, 66, 3.4, 4.6, Ink.purple);
    oval(77.2, 66, 1.6, 2.6, Ink.white);
  }

  /// A rain hat.
  void rainHat() {
    shape('M73.5 58Q74 48.5 82 48.5Q90 48.5 90 58z', Ink.yellow);
    shape(
      'M69 60.5Q80 54 94 60L93 62.5Q80 57.5 70 63z',
      SteadyColors.stickerYellowDeep,
    );
  }

  /// A superhero's mask, his eye showing through.
  void mask() {
    shape(
      'M73 60Q80 57 90 60.5Q91.5 64 88 65.5Q84 66 82.5 64.5Q78 66.5 73 64z',
      Ink.purple,
    );
    oval(84, 62.4, 1.9, 1.7, Ink.white);
    dot(84.3, 62.5, 1, Ink.black);
  }

  /// A magician's hat, with a grey line so it shows on a dark card.
  void topHat() {
    const crown = 'M75 57L76.5 41Q83 39 90 42.5L88.5 58z';
    shape(crown, Ink.black);
    line(crown, Ink.grey, .8);
    line('M75.5 53.5Q82 52 88.8 55', Ink.coral, 3);
    line('M70 58.5Q80 53.5 93 60', Ink.black, 2.8);
  }

  /// Red and blue cinema glasses.
  void cinemaGlasses() {
    line('M73 61L79 61', Ink.white, 1.5);
    box(77.8, 58.6, 14, 7.4, 1.8, Ink.white);
    box(79, 60, 5, 4.6, 1, Ink.coral);
    box(85.6, 60, 5, 4.6, 1, Ink.blue);
  }

  /// A painter's beret.
  void beret() {
    shape(
      'M71 59.5Q69 52 79 50.5Q92 49 92 56Q92 59.5 86 58.5'
      'Q78 57.5 71 59.5z',
      Ink.coral,
    );
    line('M81 50.5l1 -3.2', Ink.coral, 2);
  }
}

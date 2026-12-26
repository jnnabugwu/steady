// Path data runs on across lines.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'package:ui_kit/src/design_tokens.dart';
import 'package:ui_kit/src/stickers/charles_sticker.dart';
import 'package:ui_kit/src/stickers/sticker_parts.dart';
import 'package:ui_kit/src/stickers/sticker_pen.dart';

/// Draws [sticker] with [pen]: one function each, from [StickerParts].
void drawSticker(StickerPen pen, CharlesSticker sticker) => (switch (sticker) {
  CharlesSticker.stargazing => _stargazing,
  CharlesSticker.roomForTwo => _roomForTwo,
  CharlesSticker.highFive => _highFive,
  CharlesSticker.gymBuddies => _gymBuddies,
  CharlesSticker.runWithMe => _runWithMe,
  CharlesSticker.buildingTogether => _buildingTogether,
  CharlesSticker.hopOn => _hopOn,
  CharlesSticker.wholeCrew => _wholeCrew,
  CharlesSticker.cozyForTwo => _cozyForTwo,
  CharlesSticker.danceWithMe => _danceWithMe,
  CharlesSticker.hiThere => _hiThere,
  CharlesSticker.gymTime => _gymTime,
  CharlesSticker.catNap => _catNap,
  CharlesSticker.thankYou => _thankYou,
  CharlesSticker.goingForARun => _goingForARun,
  CharlesSticker.sendingAHug => _sendingAHug,
  CharlesSticker.waterBreak => _waterBreak,
  CharlesSticker.hereForYou => _hereForYou,
  CharlesSticker.stretchItOut => _stretchItOut,
  CharlesSticker.swimDay => _swimDay,
  CharlesSticker.fullCairn => _fullCairn,
  CharlesSticker.cozy => _cozy,
  CharlesSticker.snowDay => _snowDay,
  CharlesSticker.blanketDay => _blanketDay,
  CharlesSticker.teaTime => _teaTime,
  CharlesSticker.campfire => _campfire,
  CharlesSticker.goodMorning => _goodMorning,
  CharlesSticker.goodNight => _goodNight,
  CharlesSticker.ok => _ok,
  CharlesSticker.thinkingOfYou => _thinkingOfYou,
  CharlesSticker.takeItSlow => _takeItSlow,
  CharlesSticker.breathe => _breathe,
  CharlesSticker.resting => _resting,
  CharlesSticker.bubbleBath => _bubbleBath,
  CharlesSticker.littleDance => _littleDance,
  CharlesSticker.yay => _yay,
  CharlesSticker.rootingForYou => _rootingForYou,
  CharlesSticker.betterTogether => _betterTogether,
  CharlesSticker.sunnyDay => _sunnyDay,
  CharlesSticker.flowerCrown => _flowerCrown,
  CharlesSticker.growing => _growing,
  CharlesSticker.goodCompany => _goodCompany,
  CharlesSticker.brighterDays => _brighterDays,
  CharlesSticker.happyBirthday => _happyBirthday,
  CharlesSticker.goodLuck => _goodLuck,
  CharlesSticker.bookTime => _bookTime,
  CharlesSticker.onMyWay => _onMyWay,
  CharlesSticker.goodTunes => _goodTunes,
  CharlesSticker.aNoteForYou => _aNoteForYou,
  CharlesSticker.sorry => _sorry,
  CharlesSticker.haha => _haha,
  CharlesSticker.hmm => _hmm,
  CharlesSticker.superYou => _superYou,
  CharlesSticker.taDa => _taDa,
  CharlesSticker.floatingBy => _floatingBy,
  CharlesSticker.rainyDay => _rainyDay,
  CharlesSticker.beachDay => _beachDay,
  CharlesSticker.movieNight => _movieNight,
  CharlesSticker.gameNight => _gameNight,
  CharlesSticker.feelingCreative => _feelingCreative,
})(pen);

// Better together

void _stargazing(StickerPen pen) {
  pen
    ..onLeft(() => pen.tortoise(stones: 1))
    ..onLeft(() => pen.tortoise(stones: 1, shell: Shell.purple), x: 49)
    ..at(8, 0, pen.moon)
    ..star(18, 20, 1.6)
    ..star(40, 34, 1.1)
    ..star(52, 10, 1.3)
    ..star(70, 36, 1.5)
    ..star(4, 42, 1)
    ..star(102, 34, 1.1)
    ..star(34, 6, .9);
}

void _roomForTwo(StickerPen pen) {
  pen
    ..shape(
      'M6 38A48 34 0 0 1 102 38Q94 32 86 38Q78 32 70 38Q62 32 54 38'
      'Q46 32 38 38Q30 32 22 38Q14 32 6 38z',
      Ink.pink,
    )
    ..line('M54 6V2', Ink.pink, 2.4)
    ..line('M54 34V84', SteadyColors.stickerPole, 2.2)
    ..onLeft(() => pen.tortoise(stones: 1))
    ..onRight(() => pen.tortoise(stones: 1, shell: Shell.blue))
    ..rain(-1, 46)
    ..rain(0, 20)
    ..rain(108, 20)
    ..rain(109, 46);
}

void _highFive(StickerPen pen) {
  void paw() => pen.box(0, 0, 5.6, 26, 2.8, Ink.olive);
  pen
    ..at(39, 86, () => pen.turn(-148, 0, 0, paw))
    ..at(73.7, 83, () => pen.turn(148, 0, 0, paw))
    ..onLeft(() => pen.tortoise(stones: 1, legs: Legs.backOnly), x: -9.8)
    ..onRight(
      () => pen.tortoise(stones: 1, shell: Shell.purple, legs: Legs.backOnly),
      x: -9.8,
    )
    ..star(54, 48, 1.9)
    ..line('M44 52l-4 -3M64 52l4 -3M54 38v-5', Ink.yellow, 1.9);
}

void _gymBuddies(StickerPen pen) {
  pen
    ..onLeft(() => pen.tortoise(stones: 0, onHead: pen.headband))
    ..onLeft(
      () => pen.tortoise(stones: 0, shell: Shell.blue, onHead: pen.headband),
      x: 49,
    )
    ..box(-2, 56.6, 112, 3, 1.5, SteadyColors.stickerMetal)
    ..box(5, 47, 5, 22, 2.2, Ink.coral)
    ..box(0, 50, 4, 16, 2.2, Ink.yellow)
    ..box(98, 47, 5, 22, 2.2, Ink.coral)
    ..box(104, 50, 4, 16, 2.2, Ink.yellow);
}

void _runWithMe(StickerPen pen) {
  void runner(Shell shell) => pen.tortoise(
    stones: 1,
    shell: shell,
    legs: Legs.running,
    onHead: pen.headband,
  );
  pen
    ..onLeft(() => runner(Shell.teal), x: 0)
    ..onLeft(() => runner(Shell.purple), x: 52)
    ..motion('M-3 58h6M-4 66h5M-3 74h5', 1.7);
}

void _buildingTogether(StickerPen pen) {
  pen
    ..onLeft(() => pen.tortoise(stones: 0), x: -9.8)
    ..onRight(() => pen.tortoise(stones: 0, shell: Shell.tan), x: -9.8)
    ..at(26.3, 55.5, () => pen.stones(3), k: .6)
    ..heart(54, 58, 1.5);
}

void _hopOn(StickerPen pen) {
  pen
    ..tortoise(stones: 0)
    ..at(24, 6, () => pen.tortoise(stones: 1, shell: Shell.blue), k: .5)
    ..heart(84, 34, 1.3);
}

void _wholeCrew(StickerPen pen) {
  pen
    ..at(-9, 53, () => pen.tortoise(stones: 0, shell: Shell.purple), k: .4)
    ..at(20, 45, () => pen.tortoise(stones: 1, shell: Shell.blue), k: .5)
    ..at(55, 36, () => pen.tortoise(), k: .6)
    ..heart(14, 62, 1)
    ..heart(44, 54, 1.2, Ink.blue);
}

void _cozyForTwo(StickerPen pen) {
  void blanket(Color color) => pen
    ..shape(
      'M-4 80Q-3 63 19 62Q38 63 38.5 80L36 86Q30 83 24 86Q18 83 12 86'
      'Q6 83 0 86z',
      color,
    )
    ..line(
      'M8 65V84M20 62.5V84M31 65V83M-3 74H38',
      SteadyColors.stickerPinkLight,
      1.2,
    );
  pen
    ..at(6.5, 0, () {
      pen.onLeft(() => pen.tortoise(stones: 0, eyes: Eyes.closed));
      blanket(Ink.pink);
    })
    ..at(-6.5, 0, () {
      pen
        ..onRight(
          () => pen.tortoise(stones: 0, shell: Shell.blue, eyes: Eyes.closed),
        )
        ..at(108, 0, () => blanket(Ink.purple), flip: true);
    })
    ..heart(54, 50, 2.2);
}

void _danceWithMe(StickerPen pen) {
  pen
    ..at(
      6,
      0,
      () => pen.turn(-8, 20, 86, () => pen.onLeft(() => pen.tortoise())),
    )
    ..at(
      -6,
      0,
      () => pen.turn(
        8,
        88,
        86,
        () => pen.onRight(() => pen.tortoise(shell: Shell.purple)),
      ),
    )
    ..note(52, 32, Ink.yellow)
    ..note(40, 20, Ink.blue)
    ..note(66, 20, Ink.pink);
}

// To unlock

void _hiThere(StickerPen pen) {
  pen
    // His front leg, up beside his face.
    ..at(
      80,
      85,
      () => pen.turn(-146, 0, 0, () => pen.box(0, 0, 8.4, 31, 4.2, Ink.olive)),
    )
    ..tortoise(legs: Legs.backOnly)
    ..line(
      'M102 56q3.4 1.6 4 5M104.500 50.500q5.500 2.500 6.500 8',
      Ink.yellow,
      1.6,
    )
    ..bubble(76, 14, 34, 24)
    ..line(
      'M85.5 20.5v11M92.5 20.5v11M85.5 26h7M98 25.5v6M98 21v.1'
      'M103 20.5v7M103 31.4v.1',
      Ink.teal,
      2.4,
    );
}

void _gymTime(StickerPen pen) {
  pen
    ..tortoise(stones: 0, onHead: pen.headband)
    ..box(1, 39.6, 92, 3, 1.5, SteadyColors.stickerMetal)
    ..box(10, 28, 6, 26, 2.5, Ink.coral)
    ..box(4, 32, 5, 18, 2.2, Ink.yellow)
    ..box(78, 28, 6, 26, 2.5, Ink.coral)
    ..box(85, 32, 5, 18, 2.2, Ink.yellow)
    ..shape('M36 43q11 -6 22 0l2 9q-13 -5 -26 0z', Ink.white);
}

void _catNap(StickerPen pen) {
  const cat = SteadyColors.stickerCat;
  pen
    ..tortoise(stones: 0, eyes: Eyes.closed)
    ..oval(45, 42.5, 15, 7.8, cat)
    ..line('M31 44Q25 40 29 35', cat, 4)
    ..shape('M53 35L53.5 28L58.5 32zM60 32L65.5 28.5L65.5 36z', cat)
    ..oval(59.5, 37.5, 7, 6, cat)
    ..line('M55.3 37.5q1.5 1.3 3 0M61 37.5q1.5 1.3 3 0', Ink.black, .9)
    ..oval(59.7, 39.7, .9, .6, Ink.pink)
    ..line(
      'M38 36l1.5 4M43 35l1 4M48 35l.5 3.5',
      SteadyColors.stickerCatStripe,
      1.7,
    )
    ..z(72, 22, .9)
    ..z(80, 11, 1.3);
}

void _thankYou(StickerPen pen) {
  pen
    ..tortoise()
    ..at(5.5, 3, () {
      pen
        ..line(
          'M90 84L95 66M93 84L100 69M88.5 84L88 72',
          SteadyColors.stickerStem,
          1.6,
        )
        ..flower(95, 63, 1.7)
        ..flower(101.5, 68, 1.4, Ink.white)
        ..flower(88.5, 72.5, 1.2, Ink.blue);
    });
}

void _goingForARun(StickerPen pen) {
  pen
    ..turn(
      -5,
      48,
      84,
      () => pen.at(
        6,
        0,
        () => pen.tortoise(
          legs: Legs.running,
          lean: const [-1, -1.5, -2],
          onHead: pen.headband,
        ),
      ),
    )
    ..motion('M-2 52h9M-4 62h8M0 72h6');
}

void _sendingAHug(StickerPen pen) {
  void half() => pen.at(-13.5, 20, () => pen.tortoise(stones: 1), k: .72);
  half();
  pen
    ..at(104, 0, half, flip: true)
    ..heart(52, 37, 2.6)
    ..heart(41, 25, 1.2, Ink.purple)
    ..heart(64, 23, 1.4, Ink.blue);
}

void _waterBreak(StickerPen pen) {
  pen
    ..tortoise(stones: 0, onHead: pen.headband)
    ..shape(
      'M30 50Q46 44 60 49L64 68Q58 66 53 69Q46 66 40 69Q34 67 27 69z',
      Ink.white,
    )
    ..line('M28.5 63Q46 58 62.8 62.5', Ink.pink, 2)
    ..box(94, 56, 13, 29, 4, Ink.blue)
    ..box(96, 50.5, 9, 6, 2, Ink.white)
    ..line('M101 50V45h5', Ink.white, 2)
    ..box(94, 66, 13, 9, 0, Ink.paleBlue)
    ..drop(100.5, 71, .7, Ink.white)
    ..drop(84, 40, .8)
    ..drop(76, 32, .6);
}

void _hereForYou(StickerPen pen) {
  pen
    ..shape(
      'M20 27A29 25 0 0 1 78 27Q71 22.5 63.5 27Q56 22.5 49 27'
      'Q42 22.5 34.5 27Q27 22.5 20 27z',
      Ink.pink,
    )
    ..line('M49 2V0', Ink.pink, 2)
    ..line('M49 25V47', SteadyColors.stickerPole, 2)
    ..tortoise(stones: 0)
    ..rain(12, 22)
    ..rain(8, 40)
    ..rain(88, 20)
    ..rain(94, 36)
    ..rain(14, 54)
    ..rain(84, 40);
}

void _stretchItOut(StickerPen pen) {
  pen
    ..box(2, 83.5, 92, 4.6, 2.3, Ink.purple)
    ..dot(95, 83.5, 4.6, Ink.purple)
    ..dot(95, 83.5, 1.9, SteadyColors.stickerPurpleShellRim)
    ..turn(-15, 30, 84, () {
      pen
        ..at(
          66,
          82,
          () => pen.turn(
            -100,
            0,
            0,
            () => pen.box(0, 0, 8.8, 32, 4.4, Ink.olive),
          ),
        )
        ..tortoise(
          stones: 1,
          eyes: Eyes.closed,
          legs: Legs.stretching,
          onHead: pen.headband,
        );
    })
    ..box(47, 70, 9.6, 14.5, 4.6, Ink.olive);
}

void _swimDay(StickerPen pen) {
  pen
    ..at(0, -3, () => pen.tortoise(onHead: pen.goggles))
    ..shape(
      'M-3 74q6.75 -7 13.5 0t13.5 0t13.5 0t13.5 0t13.5 0t13.5 0t13.5 0'
      't13.5 0V86q0 6 -6 6H3q-6 0 -6 -6z',
      Ink.blue,
    )
    ..line('M10 83q4 -3.5 8 0t8 0M56 84q4 -3.5 8 0t8 0', Ink.paleBlue, 1.7)
    ..drop(98, 40, .8)
    ..drop(105, 50, .6);
}

void _fullCairn(StickerPen pen) {
  pen
    ..at(2, 9, () {
      pen
        ..tortoise(stones: 0)
        ..oval(46.4, 44.2, 15, 4.9, Ink.tan)
        ..oval(47.3, 36.6, 13, 4.5, Ink.purple, turn: -2)
        ..oval(45.5, 29.4, 11.2, 4.2, Ink.blue, turn: 2)
        ..oval(47.2, 22.7, 9.5, 3.9, Ink.sage, turn: -1.5)
        ..oval(45.7, 16.5, 7.9, 3.5, Ink.sand, turn: 2)
        ..oval(46.9, 10.9, 6.3, 3.2, Ink.pink, turn: -2)
        ..oval(46.4, 5.9, 4.7, 2.8, Ink.yellow);
    })
    ..star(16, 34, 1.7)
    ..star(82, 28, 1.9)
    ..star(74, 50, 1.1)
    ..star(26, 14, 1.2)
    ..star(98, 46, 1.2);
}

// The cozy pack

void _cozy(StickerPen pen) {
  pen
    ..tortoise(stones: 2, onHead: pen.beanie)
    ..shape('M71.5 69.5Q78 77 88.5 72L89.5 76Q79 81.5 70.5 74z', Ink.blue)
    ..shape('M74 74l-2.5 12h6l1.5 -10z', Ink.blue)
    ..star(14, 28, 1.1, Ink.white)
    ..star(68, 20, 1.3, Ink.white)
    ..star(96, 38, 1, Ink.white)
    ..star(24, 46, .8, Ink.white);
}

void _snowDay(StickerPen pen) {
  pen
    ..tortoise(onHead: pen.beanie)
    ..oval(102, 77.5, 9, 8.6, Ink.white)
    ..oval(102, 64, 6.4, 6.2, Ink.white)
    ..dot(100, 63, .9, Ink.black)
    ..dot(104, 63, .9, Ink.black)
    ..shape('M101.5 65l-5 1.6l5 .6z', SteadyColors.stickerFlame)
    ..line('M96.5 69.5Q102 72.5 107.5 69.5', Ink.pink, 2.6)
    ..dot(102, 76, .9, Ink.black)
    ..dot(102, 80, .9, Ink.black)
    ..line('M97 59h10M99 59v-5h6v5z', Ink.black, 1.2)
    ..shape('M99 59v-5h6v5z', Ink.black)
    ..star(14, 30, .9, Ink.white)
    ..star(28, 14, .9, Ink.white)
    ..star(68, 16, .9, Ink.white)
    ..star(90, 34, .9, Ink.white)
    ..star(10, 54, .7, Ink.white);
}

void _blanketDay(StickerPen pen) {
  pen
    ..box(25.2, 74, 10.8, 11.2, 4.6, Ink.olive)
    ..box(56.2, 74, 10.8, 11.2, 4.6, Ink.olive)
    ..head(eyes: Eyes.closed)
    ..shape(
      'M14 75Q15 49 47 47Q79 49 80 75L80 82Q75 79 70 82Q65 79 60 82'
      'Q55 79 50 82Q45 79 40 82Q35 79 30 82Q25 79 20 82Q17 79 14 82z',
      Ink.pink,
    )
    ..line(
      'M30 50.5V80M47 47.5V80M64 50.5V80M16.5 62H77.5M14.5 73H79.5',
      SteadyColors.stickerPinkLight,
      1.4,
    )
    ..heart(47, 30, 1.6);
}

void _teaTime(StickerPen pen) {
  pen
    ..tortoise(stones: 1)
    ..line('M105 74q6 0 5 4.5t-6 3.5', Ink.tan, 2.2)
    ..shape('M92 71h14v9a4 4 0 0 1 -4 4h-6a4 4 0 0 1 -4 -4z', Ink.tan)
    ..heart(99, 77.5, .7, Ink.white)
    ..line(
      'M96 67q-2.5 -3 0 -6t0 -6M102 67q-2.5 -3 0 -6t0 -6',
      SteadyColors.stickerMetal,
      1.5,
    );
}

void _campfire(StickerPen pen) {
  pen
    ..tortoise(stones: 1)
    ..at(-4, 0, () {
      pen
        ..line('M92 83L111 87M111 83L92 87', SteadyColors.stickerWood, 3.6)
        ..shape(
          'M101.5 54Q113 66 109.5 76Q107 83 101.5 83Q95 83 93.5 76'
          'Q92 70 96.5 66Q98 69 99 69Q98 61 101.5 54z',
          SteadyColors.stickerFlame,
        )
        ..shape(
          'M102 67Q107.5 73 106 78Q105 82 101.5 82Q97.5 82 97 77.5'
          'Q97 74 99.5 72.5Q101 71 102 67z',
          Ink.yellow,
        );
    })
    ..moon()
    ..star(24, 26, 1.4)
    ..star(46, 14, 1)
    ..star(98, 26, 1.1);
}

// Packs to come

void _goodMorning(StickerPen pen) {
  pen
    ..sun(79, 36, 13)
    ..tortoise();
}

void _goodNight(StickerPen pen) {
  pen
    ..tortoise(stones: 1, eyes: Eyes.closed, onHead: pen.nightcap)
    ..shape('M74 13A12 12 0 1 0 85 30A10 10 0 0 1 74 13z', Ink.yellow)
    ..star(24, 24, 1.5)
    ..star(52, 14, 1)
    ..star(96, 36, 1);
}

void _ok(StickerPen pen) {
  pen
    ..tortoise()
    ..line('M96 84V46', SteadyColors.stickerPole, 2.4)
    ..box(77, 22, 35, 24, 6, Ink.white)
    ..line('M86 34l6 6l12 -12', Ink.teal, 3.6);
}

void _thinkingOfYou(StickerPen pen) {
  pen
    ..tortoise(stones: 0)
    ..dot(75, 46, 1.8, Ink.white)
    ..dot(69, 39, 2.7, Ink.white)
    ..oval(32, 20, 11, 9.35, Ink.white)
    ..oval(46, 13, 13, 11.05, Ink.white)
    ..oval(60, 20, 11, 9.35, Ink.white)
    ..oval(46, 24, 14, 11.9, Ink.white)
    ..heart(46.5, 20, 2.2);
}

void _takeItSlow(StickerPen pen) {
  pen
    ..tortoise(stones: 0)
    ..oval(34, 41.5, 9, 2.6, Ink.sand)
    ..line('M42 41Q45 38 43.5 33M42 41Q47 39 47.5 34', Ink.sand, 1.5)
    ..dot(33, 35, 6.8, Ink.pink)
    ..line(
      'M33 35q2 -2.5 3.5 0t-3 4t-6 -3.5t5.5 -6',
      SteadyColors.stickerPinkDeep,
      1.2,
    );
}

void _breathe(StickerPen pen) {
  pen
    ..tortoise(eyes: Eyes.closed)
    ..line(
      'M4 40h15q6 0 6 -5t-5 -5t-4 4M72 30h18q6 0 6 -5t-5 -5t-4 4M76 38h22',
      Ink.paleBlue,
      2,
    );
}

void _resting(StickerPen pen) {
  pen
    ..box(25.2, 72, 10.8, 9, 4, Ink.olive)
    ..box(56.2, 72, 10.8, 9, 4, Ink.olive)
    ..dome()
    // Head in: only the doorway shows.
    ..oval(74, 72.5, 5, 3.2, SteadyColors.statusPartial)
    ..z(62, 38, 1.2)
    ..z(72, 25, 1.6)
    ..z(84, 10, 2);
}

void _bubbleBath(StickerPen pen) {
  const ice = SteadyColors.stickerIce;
  pen
    ..at(0, -13, () => pen.tortoise(eyes: Eyes.closed))
    ..shape('M8 62H98L93 79Q91 86 84 86H22Q15 86 13 79z', Ink.white)
    ..box(5, 59, 96, 5.4, 2.7, SteadyColors.stickerMetal)
    ..box(22, 85, 8, 5, 2, Ink.tan)
    ..box(76, 85, 8, 5, 2, Ink.tan)
    ..dot(14, 57, 5, ice)
    ..dot(22, 55, 6.5, Ink.white)
    ..dot(33, 57, 5, ice)
    ..dot(61, 57, 5, Ink.white)
    ..dot(69, 56, 4, ice)
    ..dot(94, 56, 4.5, Ink.white)
    ..dot(20, 40, 2.6, ice)
    ..dot(70, 30, 3, ice)
    ..dot(12, 28, 1.9, Ink.white);
}

void _littleDance(StickerPen pen) {
  pen
    ..turn(-9, 48, 84, () => pen.tortoise(nod: -6, lean: const [1, 3, 1.5]))
    ..note(14, 38, Ink.purple)
    ..note(76, 34, Ink.yellow)
    ..note(90, 22, Ink.blue);
}

void _yay(StickerPen pen) {
  pen.tortoise(onHead: pen.partyHat);
  for (final (x, y, color, turn) in const [
    (16.0, 34.0, Ink.pink, 20.0),
    (26.0, 18.0, Ink.blue, -30.0),
    (64.0, 14.0, Ink.yellow, 40.0),
    (70.0, 32.0, Ink.teal, 10.0),
    (96.0, 34.0, Ink.pink, -20.0),
    (12.0, 54.0, Ink.yellow, 60.0),
    (34.0, 8.0, Ink.purple, 15.0),
    (94.0, 16.0, Ink.blue, 35.0),
  ]) {
    pen.turn(turn, x, y, () => pen.box(x, y, 2.8, 4.6, 1, color));
  }
}

void _rootingForYou(StickerPen pen) {
  pen
    ..line('M95 84V22', SteadyColors.stickerPole, 2.2)
    ..shape('M95 23L70 30L95 39z', Ink.tan)
    ..heart(87.5, 31.5, .8, Ink.white)
    ..tortoise();
}

void _betterTogether(StickerPen pen) {
  pen
    ..at(30, 6, () => pen.tortoise(), k: .9)
    ..at(-2, 47, () => pen.tortoise(stones: 0), k: .44)
    ..heart(27, 48, 1.3);
}

void _sunnyDay(StickerPen pen) {
  pen
    ..tortoise(eyes: Eyes.shades)
    ..sun(87, 28, 8);
}

void _flowerCrown(StickerPen pen) => pen.tortoise(
  stones: 0,
  onHead: pen.flowerCrown,
  onShell: () => pen
    ..flower(30, 60, 1.4, Ink.white)
    ..flower(48, 54, 1.7)
    ..flower(64, 63, 1.4, Ink.blue)
    ..flower(43, 67, 1.1, Ink.yellow, Ink.white),
);

void _growing(StickerPen pen) {
  pen
    ..tortoise()
    ..line('M46.5 25.5V14', SteadyColors.stickerStem, 1.9)
    ..oval(41.5, 13, 5.2, 2.8, SteadyColors.stickerLeaf, turn: 25)
    ..oval(51.7, 11, 5.4, 2.8, SteadyColors.stickerLeafLight, turn: -28);
}

void _goodCompany(StickerPen pen) {
  const wing = SteadyColors.stickerYellowDeep;
  pen
    ..tortoise()
    ..oval(46, 20, 5.6, 4.7, Ink.yellow)
    ..dot(50.4, 16.4, 3.6, Ink.yellow)
    ..dot(51.5, 15.8, .8, Ink.black)
    ..shape('M53.6 16.4l3.4 1.2l-3.4 1.2z', SteadyColors.stickerFlame)
    ..oval(43.5, 20, 3.2, 2.2, wing, turn: -20)
    ..shape('M41 20l-5 -2.5l1 4z', wing);
}

void _brighterDays(StickerPen pen) {
  for (final (radius, color) in const [
    (44, Ink.pink),
    (38, Ink.yellow),
    (32, SteadyColors.stickerLeaf),
    (26, Ink.blue),
  ]) {
    pen.line(
      'M${52 - radius} 84A$radius $radius 0 0 1 ${52 + radius} 84',
      color,
      6,
    );
  }
  for (final (x, y, r) in const [
    (8.0, 84.0, 8.0),
    (17.0, 82.0, 8.0),
    (24.0, 85.0, 6.0),
    (80.0, 85.0, 6.0),
    (87.0, 82.0, 8.0),
    (96.0, 84.0, 8.0),
  ]) {
    pen.oval(x, y, r, r * .8, Ink.white);
  }
  pen.at(5.5, 36, () => pen.stones(3));
}

void _happyBirthday(StickerPen pen) {
  pen
    ..tortoise(stones: 0, onHead: pen.partyHat)
    ..box(31, 35, 31, 14, 3, Ink.pink)
    ..shape(
      'M31 39v-2q0 -3 3 -3h25q3 0 3 3v2q-2.6 4 -5.2 0q-2.6 4 -5.2 0'
      'q-2.6 4 -5.2 0q-2.6 4 -5.2 0q-2.6 4 -5.2 0q-2.6 4 -5 0z',
      Ink.white,
    )
    ..box(45, 22, 3, 12, 1, Ink.blue)
    ..shape('M46.5 13Q50 18 46.5 21Q43 18 46.5 13z', Ink.yellow)
    ..star(16, 36, 1.3)
    ..star(70, 24, 1.4)
    ..star(24, 18, 1, Ink.pink)
    ..star(98, 40, 1.1, Ink.blue);
}

void _goodLuck(StickerPen pen) {
  pen
    ..tortoise()
    ..line('M95 47Q93 66 90 84', SteadyColors.stickerStem, 2.4);
  for (var i = 0; i < 4; i++) {
    pen.at(
      95,
      40,
      () => pen.turn(
        45 + i * 90,
        0,
        0,
        () => pen.shape(
          'M0 0C-9 -4 -8 -13 -2.5 -12Q-.5 -11.5 0 -9.5Q.5 -11.5 2.5 -12'
          'C8 -13 9 -4 0 0z',
          i.isEven ? SteadyColors.stickerLeaf : SteadyColors.stickerStem,
        ),
      ),
      k: 1.15,
    );
  }
}

void _bookTime(StickerPen pen) {
  pen
    ..tortoise(stones: 2, onHead: pen.readingGlasses)
    ..at(11, 12, () {
      pen
        ..shape(
          'M88 74Q95 70 101 75Q107 70 114 74V87Q107 83 101 88Q95 83 88 87z',
          Ink.white,
        )
        ..line('M101 75V88', Ink.grey, 1.3)
        ..line(
          'M91 77.5q4 -1.5 7 .5M91 81.5q4 -1.5 7 .5M104 78q4 -2 7 -.5'
          'M104 82q4 -2 7 -.5',
          Ink.grey,
          1,
        )
        ..line('M87 87.5Q95 84.5 101 89.5Q107 84.5 115 87.5', Ink.purple, 2.4);
    }, k: .84);
}

void _onMyWay(StickerPen pen) {
  pen.line('M4 80Q9 86 17 86H79Q88 86 93 80', Ink.coral, 4.4);
  for (final x in const [24.0, 73.0]) {
    pen
      ..dot(x, 91, 4, Ink.white)
      ..dot(x, 91, 1.5, Ink.black);
  }
  pen
    ..at(2, 0, () => pen.tortoise(lean: const [-.8, -1.6, -2.2]))
    ..motion('M1 46h9M-1 56h8M1 66h6');
}

void _goodTunes(StickerPen pen) {
  pen
    ..tortoise(eyes: Eyes.closed, onHead: pen.headphones)
    ..note(96, 40, Ink.yellow)
    ..note(70, 32, Ink.pink)
    ..note(104, 56, Ink.blue);
}

void _aNoteForYou(StickerPen pen) {
  pen
    ..tortoise(stones: 0)
    ..box(28, 24, 37, 25, 3, Ink.white)
    ..line('M29.5 26L46.5 38.5L63.5 26', Ink.grey, 1.7)
    ..heart(46.5, 38.5, 1.7)
    ..heart(76, 24, 1.2)
    ..heart(16, 34, 1);
}

// The words are drawn, not typed, so no font or text size changes them.

void _sorry(StickerPen pen) {
  pen
    ..tortoise(stones: 1)
    ..bubble(60, 16, 50, 22)
    ..line(
      'M75 24q-.6 -1.6 -2.7 -1.6q-2.5 0 -2.5 2q0 1.6 2.6 2.1'
      'q2.9 .5 2.9 2.4q0 2.1 -2.8 2.1q-2.5 0 -3 -1.8'
      'M78.3 28a2.4 2.9 0 1 0 4.8 0a2.4 2.9 0 1 0 -4.8 0'
      'M86.4 31v-5.8M86.4 27.6q.4 -2.3 2.4 -2.3'
      'M91.7 31v-5.8M91.7 27.6q.4 -2.3 2.4 -2.3'
      'M96.6 25.2l2.4 5.6M101.4 25.2l-3 7.3q-.6 1.4 -2 1.2',
      Ink.teal,
      1.8,
    )
    ..line('M93 85L96 72', SteadyColors.stickerStem, 1.7)
    ..flower(97, 70, 1.7);
}

void _haha(StickerPen pen) {
  pen
    ..turn(-4, 48, 84, () => pen.tortoise(eyes: Eyes.laughing))
    ..bubble(63, 14, 49, 22)
    ..line(
      'M74 20.4v8.4M79.6 20.4v8.4M74 24.6h5.6'
      'M87.4 23.2v5.6M87.4 26a2.3 2.7 0 1 0 -4.6 0a2.3 2.7 0 1 0 4.6 0'
      'M92.6 20v8.8M92.6 25.8q.3 -2.5 2.3 -2.5q2 0 2 2.5v3'
      'M104.6 23.2v5.6M104.6 26a2.3 2.7 0 1 0 -4.6 0'
      'a2.3 2.7 0 1 0 4.6 0',
      Ink.teal,
      1.8,
    );
}

void _hmm(StickerPen pen) {
  void question(Color color) => pen.line(
    'M-4.5 -11.4q.4 -4 4.7 -4q4.5 0 4.5 3.9q0 2.4 -2.6 3.9q-2 1.2 -2 3.2'
    'M.1 .2v.1',
    color,
    3.2,
  );
  pen
    ..tortoise(stones: 2)
    ..line('M96 74L103 85', SteadyColors.stickerWood, 3.6)
    ..dot(92, 66, 8.5, SteadyColors.stickerIce.withValues(alpha: .35))
    ..line('M83.5 66a8.5 8.5 0 1 0 17 0a8.5 8.5 0 1 0 -17 0', Ink.sand, 2.4)
    ..at(80, 39, () => question(Ink.yellow))
    ..at(97, 47.4, () => question(Ink.blue), k: .64);
}

void _superYou(StickerPen pen) {
  pen
    ..tortoise(stones: 0, onHead: pen.mask)
    ..shape(
      'M73 58Q50 47 24 52Q8 55 -2 47Q0 60 -3 70Q8 66 17 72Q42 60 73 66z',
      Ink.coral,
    )
    ..star(28, 60, 1.9)
    ..star(84, 34, 1.4)
    ..star(98, 46, 1);
}

void _taDa(StickerPen pen) {
  pen
    ..tortoise(stones: 2, onHead: pen.topHat)
    ..at(-3, 0, () {
      pen
        ..line('M92 84L103 62', Ink.black, 2.8)
        ..line('M101.7 64.6L103 62', Ink.white, 2.8)
        ..star(105, 55, 2.4);
    })
    ..star(20, 34, 1.3, Ink.pink)
    ..star(66, 26, 1.4)
    ..star(94, 36, 1.1, Ink.blue)
    ..star(30, 20, 1);
}

void _floatingBy(StickerPen pen) {
  for (final (x, y, color) in const [
    (32.0, 14.0, Ink.pink),
    (62.0, 14.0, Ink.blue),
    (47.0, 6.0, Ink.yellow),
  ]) {
    pen
      ..line(
        'M$x ${y + 9}Q${(x + 47) / 2 + 2} 32 47 48',
        SteadyColors.stickerMetal,
        1.1,
      )
      ..oval(x, y, 8.4, 9.6, color)
      ..oval(
        x - 3,
        y - 3.5,
        1.7,
        2.6,
        Ink.white.withValues(alpha: .45),
        turn: 20,
      );
  }
  pen
    ..tortoise(stones: 0, legs: Legs.tucked)
    ..cloud(12, 88, .8)
    ..cloud(94, 40, .8)
    ..cloud(86, 88, .7);
}

void _rainyDay(StickerPen pen) {
  pen
    ..oval(50, 85, 46, 4.8, Ink.paleBlue)
    ..tortoise(stones: 1, onHead: pen.rainHat);
  for (final (x, y) in const [
    (14.0, 30.0),
    (28.0, 16.0),
    (66.0, 22.0),
    (80.0, 10.0),
    (98.0, 28.0),
    (46.0, 20.0),
    (104.0, 50.0),
    (8.0, 52.0),
  ]) {
    pen.drop(x, y, .8);
  }
}

void _beachDay(StickerPen pen) {
  pen
    ..oval(52, 86, 54, 6, Ink.sand)
    ..tortoise(stones: 0, eyes: Eyes.shades)
    ..dot(46, 34.5, 14, Ink.white)
    ..shape('M46 20.5Q34 27 34.5 42.5Q30 36 33 28.5Q38 21 46 20.5z', Ink.coral)
    ..shape('M46 20.5Q46 34 42 48Q49 49 53 46.5Q53.5 32 46 20.5z', Ink.blue)
    ..shape('M46 20.5Q58 26 59 39Q61.5 32 57.5 26Q53 20.5 46 20.5z', Ink.yellow)
    ..at(
      99,
      81,
      () => pen.turn(12, 0, 0, () {
        const starfish =
            'M0 -7L2 -2.2L7 -2L3 1.4L4.4 6.4L0 3.6L-4.4 6.4L-3 1.4'
            'L-7 -2L-2 -2.2z';
        pen
          ..shape(starfish, Ink.coral)
          ..line(starfish, Ink.coral, 1.6);
      }),
    );
}

void _movieNight(StickerPen pen) {
  pen.tortoise(stones: 2, onHead: pen.cinemaGlasses);
  for (final (x, y, color) in const [
    (96.0, 64.0, Ink.white),
    (101.0, 61.5, Ink.sand),
    (106.0, 64.0, Ink.white),
    (99.0, 66.0, Ink.sand),
    (104.0, 66.5, Ink.white),
  ]) {
    pen.oval(x, y, 3.6, 3.3, color);
  }
  pen
    ..shape('M92.5 66H109.5L107 87H95z', Ink.coral)
    ..line('M97 67L98.5 86M101 67V86M105 67L103.5 86', Ink.white, 1.9)
    ..star(18, 34, 1)
    ..star(72, 22, 1.2);
}

void _gameNight(StickerPen pen) {
  pen
    ..tortoise(stones: 0)
    ..at(27, 26, () {
      pen
        ..shape(
          'M8 0H30Q37 0 38 10Q39.5 21 34 21Q30 21 26 15H12Q8 21 4 21'
          'Q-1.5 21 0 10Q1 0 8 0z',
          Ink.purple,
        )
        ..line('M9.5 4.5v7M6 8h7', Ink.white, 2.2)
        ..dot(27, 9.6, 1.8, Ink.yellow)
        ..dot(31, 6, 1.8, Ink.pink);
    })
    ..at(
      76,
      26,
      () =>
          pen.shape('M-6 -4h4v2h4v-2h4v5h-2v2h-2v2h-4v-2h-2v-2h-2z', Ink.pink),
    );
}

void _feelingCreative(StickerPen pen) {
  void splat(double x, double y, Color color) => pen
    ..oval(x, y, 3.6, 2.8, color)
    ..dot(x + 4.6, y + 2, 1.2, color)
    ..dot(x - 3.6, y - 2.4, 1, color);
  pen
    ..tortoise(
      stones: 0,
      onHead: pen.beret,
      onShell: () {
        splat(32, 63, Ink.coral);
        splat(48, 57, Ink.yellow);
        splat(60, 65, Ink.blue);
        splat(45, 68, Ink.purple);
      },
    )
    ..at(-3, 0, () {
      pen
        ..oval(101, 76, 11.5, 9.5, Ink.sand)
        ..oval(105.5, 80, 2.6, 2.1, Ink.black)
        ..dot(94.8, 74, 2.1, Ink.coral)
        ..dot(99, 70.3, 2.1, Ink.blue)
        ..dot(104.6, 71, 2.1, SteadyColors.stickerStem)
        ..line('M108 66L99 46', SteadyColors.stickerWood, 2)
        ..shape('M99.8 48L96 42L100.5 45.5z', Ink.purple)
        ..line('M99.8 48L96 42L100.5 45.5z', Ink.purple, 2);
    });
}

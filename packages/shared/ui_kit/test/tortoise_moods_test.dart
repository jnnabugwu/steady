import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  group('the check-in reaction', () {
    final seconds = tortoiseCheckInDuration.inMilliseconds / 1000;
    Iterable<TortoisePose> frames() => [
      for (var t = 0.0; t < seconds; t += 1 / 60) tortoiseCheckInAt(t),
    ];

    test('starts and ends at his usual pose', () {
      for (final t in [0.0, seconds]) {
        final pose = tortoiseCheckInAt(t);
        expect(pose.dy, closeTo(0, 1e-9));
        expect(pose.scaleX, 1);
        expect(pose.scaleY, 1);
        expect(pose.headNod, closeTo(0, 1e-9));
        expect(pose.dx, closeTo(0, 1e-9));
        expect(pose.happy, isFalse);
        expect(pose.cheeks, 0);
        expect(pose.tail, isTrue);
      }
    });

    test('looks up first, then crouches, hops once and lands', () {
      expect(tortoiseCheckInAt(.25).headNod, closeTo(-.157, .001));
      expect(tortoiseCheckInAt(.47).scaleY, closeTo(.91, 1e-9));
      final top = tortoiseCheckInAt(.665);
      expect(top.dy, -7);
      expect(top.shadowScale, closeTo(.7, 1e-9));
      expect(top.backLegLift, closeTo(2.6, 1e-9));
      expect(tortoiseCheckInAt(.93).scaleY, closeTo(.92, 1e-9));
      // One hop: off the ground only between 0.5 and 0.83 s.
      expect(tortoiseCheckInAt(.5).dy, 0);
      expect(tortoiseCheckInAt(.83).dy, 0);
      expect(tortoiseCheckInAt(2).dy, 0);
    });

    test('is happy from the hop until the shimmy ends', () {
      expect(tortoiseCheckInAt(.49).happy, isFalse);
      expect(tortoiseCheckInAt(.5).happy, isTrue);
      expect(tortoiseCheckInAt(2).cheeks, 1);
      expect(tortoiseCheckInAt(3.29).happy, isTrue);
      expect(tortoiseCheckInAt(3.3).happy, isFalse);
    });

    test('his stones never leave the stack', () {
      for (final pose in frames()) {
        for (var i = 0; i < 3; i++) {
          expect(pose.stoneDx[i].abs(), lessThan(3));
          expect(pose.stoneDy[i], 0);
          expect(pose.stoneAngle[i].abs(), lessThan(.2));
        }
      }
    });

    test('with Reduce Motion, only his face differs from standing still', () {
      const still = tortoiseHappyStill;
      expect(still.happy, isTrue);
      expect(still.cheeks, 1);
      expect(still, const TortoisePose(happy: true, cheeks: 1));
    });
  });

  group('through the day (#518)', () {
    test('calm: he breathes, and blinks once a breath', () {
      final seconds = tortoiseCalmCycle.inMilliseconds / 1000;
      final frames = [
        for (var t = 0.0; t < seconds; t += 0.02) tortoiseCalmAt(t),
      ];
      for (final pose in frames) {
        expect(pose.shell, inInclusiveRange(.989, 1.015));
        expect(pose.headDy, inInclusiveRange(-.5, 0));
        expect(pose.zs, isEmpty);
      }
      final shut = frames.where((p) => p.eyeOpen < 1).length * .02;
      expect(shut, closeTo(.25, .04));
      expect(frames.map((p) => p.eyeOpen).reduce(math.min), lessThan(.05));
      expect(
        tortoiseCalmAt(seconds).shell,
        closeTo(tortoiseCalmAt(0).shell, 1e-9),
      );
    });

    test("asleep: eyes shut, head low, two z's half a breath apart", () {
      final seconds = tortoiseAsleepCycle.inMilliseconds / 1000;
      for (var t = 0.0; t < seconds; t += 0.05) {
        final pose = tortoiseAsleepAt(t);
        expect(pose.eyeOpen, 0);
        expect(pose.headDy, greaterThan(0));
        expect(pose.headNod, greaterThan(0));
        expect(pose.zs, hasLength(2));
        expect((pose.zs[0].rise - pose.zs[1].rise).abs(), closeTo(.5, 1e-9));
      }
      expect(tortoiseAsleepAt(0).zs.first.opacity, 0);
      expect(tortoiseAsleepStill.zs, hasLength(1));
      expect(tortoiseAsleepStill.eyeOpen, 0);
    });

    test('tapped awake: up, wide-eyed, and two blinks', () {
      TortoisePose at(double t) => tortoiseTappedAwakeAt(TortoisePose.rest, t);
      expect(at(0), TortoisePose.rest);
      expect(at(.25).headDy, -1.2);
      expect(at(.25).eyeScale, 1.25);
      expect(at(.43).eyeOpen, closeTo(0, 1e-9));
      expect(at(.55).eyeOpen, 1);
      expect(at(.67).eyeOpen, closeTo(0, 1e-9));
      expect(at(1.2), TortoisePose.rest);
    });

    test('tapped asleep: his eye opens halfway, no further', () {
      final base = tortoiseAsleepAt(1);
      TortoisePose at(double t) => tortoiseTappedAsleepAt(base, t);
      expect(at(0), base);
      expect(at(.7).eyeOpen, .55);
      expect(at(.7).zs, base.zs);
      for (var t = 0.0; t < 1.6; t += .02) {
        expect(at(t).eyeOpen, lessThanOrEqualTo(.55));
      }
      expect(at(1.6), base);
    });

    test('the stretch: up on his legs, head back, one yawn, then calm', () {
      expect(tortoiseStretchAt(0), TortoisePose.rest);
      final yawning = tortoiseStretchAt(1.2);
      expect(yawning.scaleY, 1.06);
      expect(yawning.headNod, lessThan(-.25));
      expect(yawning.eyeOpen, 0);
      expect(yawning.yawn, 1);
      expect(tortoiseStretchAt(2.6), TortoisePose.rest);
    });

    test("between two poses, z's fade and nothing jumps", () {
      final half = TortoisePose.lerp(
        TortoisePose.rest,
        tortoiseAsleepStill,
        .5,
      );
      expect(half.eyeOpen, .5);
      expect(half.headDy, tortoiseAsleepStill.headDy / 2);
      expect(half.zs.single.opacity, tortoiseAsleepStill.zs.single.opacity / 2);
      expect(
        TortoisePose.lerp(TortoisePose.rest, tortoiseAsleepStill, 0),
        TortoisePose.rest,
      );
    });
  });

  group('curious (#520)', () {
    test('out for a look, a second one, back in, then a rest', () {
      for (final (at, reach) in [
        (0.0, 0.0),
        (.4, 0.0),
        (1.2, 1.0),
        (3.8, 1.0),
        (4.5, 0.0),
        (5.2, 0.0),
      ]) {
        expect(
          tortoiseCuriousAt(at).reach,
          closeTo(reach, 1e-9),
          reason: '$at',
        );
      }
      expect(tortoiseCuriousAt(1.5).headNod, greaterThan(0));
      expect(tortoiseCuriousAt(2.7).headNod, lessThan(0));
      expect(tortoiseCuriousAt(1.65).eyeOpen, closeTo(0, 1e-9));
      expect(tortoiseCuriousAt(1.3).eyeScale, 1.2);
    });

    test('always faces the empty place on his left', () {
      for (var t = 0.0; t < 5.2; t += .1) {
        expect(tortoiseCuriousAt(t).facing, -1);
      }
      expect(tortoiseCuriousStill.facing, -1);
      expect(tortoiseCuriousStill.reach, 1);
      expect(tortoiseCheckInAt(2, facing: -1).facing, -1);
    });

    testWidgets('facing left is his mirror image, neck and all', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: PosedTortoise(pose: tortoiseCuriousStill)),
        ),
      );
      expect(
        find.byType(CustomPaint),
        paints
          ..scale()
          ..scale(x: -1, y: 1)
          ..rrect(color: SteadyColors.mascotNeck),
      );
    });
  });

  test('the Story card and the film dance with his usual face', () {
    for (final dance in TortoiseDance.values) {
      for (var f = 0; f < 72; f++) {
        final pose = tortoiseDanceAt(dance, f / 72);
        expect(pose.happy, isFalse);
        expect(pose.cheeks, 0);
      }
    }
  });

  testWidgets('the happy face draws an arc for the eye, a wider smile and '
      'cheeks', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: PosedTortoise(pose: tortoiseHappyStill)),
      ),
    );
    expect(
      find.byType(CustomPaint),
      paints
        ..circle(color: SteadyColors.mascotSage)
        ..something(
          (method, arguments) =>
              method == #drawOval &&
              (arguments[1] as Paint).color.toARGB32() ==
                  SteadyColors.mascotCheek.toARGB32(),
        )
        ..path(color: SteadyColors.bgBase)
        ..path(color: SteadyColors.mascotSmile),
    );
  });
}

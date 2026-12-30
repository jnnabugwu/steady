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

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  group('the dances loop and stay calm', () {
    for (final dance in TortoiseDance.values) {
      test('${dance.name} ends where it starts', () {
        final a = tortoiseDanceAt(dance, 0);
        final b = tortoiseDanceAt(dance, 1);
        expect(a.dx, closeTo(b.dx, 1e-9));
        expect(a.dy, closeTo(b.dy, 1e-9));
        expect(a.rotation, closeTo(b.rotation, 1e-9));
        expect(a.scaleX, closeTo(b.scaleX, 1e-9));
        expect(a.scaleY, closeTo(b.scaleY, 1e-9));
        expect(a.headNod, closeTo(b.headNod, 1e-9));
        for (var i = 0; i < 3; i++) {
          expect(a.stoneDx[i], closeTo(b.stoneDx[i], 1e-9));
          expect(a.stoneDy[i], closeTo(b.stoneDy[i], 1e-9));
          expect(a.stoneAngle[i], closeTo(b.stoneAngle[i], 1e-9));
        }
      });

      test(
        '${dance.name} stays small: it never leaves the card or tips over',
        () {
          for (var f = 0; f <= 72; f++) {
            final p = tortoiseDanceAt(dance, f / 72);
            expect(p.dx.abs(), lessThan(3));
            expect(p.dy, inInclusiveRange(-10, 0.001));
            expect(p.rotation.abs(), lessThan(0.1));
            expect(p.scaleX, inInclusiveRange(0.9, 1.1));
            expect(p.scaleY, inInclusiveRange(0.9, 1.1));
            expect(p.shadowScale, inInclusiveRange(0.6, 1));
          }
        },
      );

      test('${dance.name} moves', () {
        final poses = {
          for (var f = 0; f < 72; f++) tortoiseDanceAt(dance, f / 72),
        };
        expect(poses.length, greaterThan(20));
      });
    }

    test('the hop lifts him and shrinks his shadow while he is up', () {
      // A quarter of the way into a hop (t = 1/8 of the clip) is the peak.
      final peak = tortoiseDanceAt(TortoiseDance.hop, 0.125);
      expect(peak.dy, lessThan(-8));
      expect(peak.shadowScale, lessThan(0.7));
      expect(peak.backLegLift, greaterThan(2));
    });

    test('the two-step steps with one leg at a time', () {
      for (var f = 0; f < 72; f++) {
        final p = tortoiseDanceAt(TortoiseDance.twoStep, f / 72);
        expect(p.backLegLift == 0 || p.frontLegLift == 0, isTrue);
      }
    });

    test('the stones lag: higher ones swing further', () {
      final p = tortoiseDanceAt(TortoiseDance.twoStep, 1 / 12);
      expect(p.stoneDx[2].abs(), greaterThan(p.stoneDx[0].abs()));
    });
  });

  testWidgets('a posed tortoise draws, with and without a tail', (
    tester,
  ) async {
    for (final tail in [false, true]) {
      await tester.pumpWidget(
        ShadcnApp(
          theme: steadyTheme,
          home: Center(
            child: PosedTortoise(
              pose: tortoiseDanceAt(TortoiseDance.hop, 0.125),
              tail: tail,
              size: 200,
            ),
          ),
        ),
      );
      expect(find.byType(PosedTortoise), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('at rest, with its tail, it is pixel for pixel the usual '
      'tortoise', (tester) async {
    final key = GlobalKey();
    Future<List<int>> pixels(Widget tortoise) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(key: key, child: tortoise),
          ),
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(key),
      );
      return (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data!.buffer.asUint8List().toList();
      }))!;
    }

    final usual = await pixels(const SteadyTortoise(size: 160));
    final posed = await pixels(
      const PosedTortoise(pose: TortoisePose.rest, size: 160, tail: true),
    );
    expect(posed, usual);
  });
}

import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

Future<List<int>> _pixels(WidgetTester tester, Widget boulder) async {
  const key = Key('boulder');
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(key: key, child: boulder),
      ),
    ),
  );
  final box = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final bytes = await tester.runAsync(() async {
    final image = await box.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return data!.buffer.asUint8List().toList();
  });
  return bytes!;
}

Boulder _boulder(int seed, {double width = 100, double height = 36}) => Boulder(
  seed: seed,
  width: width,
  height: height,
  color: SteadyColors.boulder,
);

/// [count] specks: the only ovals a boulder with nothing on it draws.
Matcher _marks(int count) => paintsExactlyCountTimes(#drawOval, count);

void main() {
  group('boulderSeed', () {
    test('is fixed for a day, whatever the time, and one more the next', () {
      // Written out: a change here changes the shape of everyone's past.
      expect(boulderSeed(DateTime(2026, 12, 25)), 20812);
      expect(boulderSeed(DateTime(2026, 12, 25, 23, 59)), 20812);
      expect(boulderSeed(DateTime(2026, 12, 26)), 20813);
      // Across a clock change.
      expect(
        boulderSeed(DateTime(2026, 3, 9)) - boulderSeed(DateTime(2026, 3, 8)),
        1,
      );
    });

    test('gives each person boulders of their own', () {
      final day = DateTime(2026, 12, 25);
      final seeds = {
        for (final who in ['', 'a', 'b', 'ab', 'ba'])
          boulderSeed(day, who: who),
      };
      expect(seeds, hasLength(5));
    });
  });

  group('Boulder', () {
    testWidgets('one seed is always one boulder, and neighbours differ', (
      tester,
    ) async {
      final first = await _pixels(tester, _boulder(20812));
      await tester.pumpWidget(const SizedBox());
      final again = await _pixels(tester, _boulder(20812));
      final next = await _pixels(tester, _boulder(20813));
      final weekLater = await _pixels(tester, _boulder(20819));
      expect(again, first);
      expect(next, isNot(first));
      expect(weekLater, isNot(first));
    });

    testWidgets('is lit from above', (tester) async {
      final pixels = await _pixels(tester, _boulder(3));
      int red(int x, int y) => pixels[(y * 100 + x) * 4];
      for (final x in [35, 45, 55]) {
        expect(red(x, 4), greaterThan(red(x, 32)), reason: 'at $x');
      }
    });

    testWidgets('a small one has no specks and no crack', (tester) async {
      for (var seed = 0; seed < 12; seed++) {
        await tester.pumpWidget(
          Center(child: _boulder(seed, width: 28, height: 19)),
        );
        expect(find.byType(Boulder), _marks(0));
        expect(
          find.byType(Boulder),
          isNot(paints..path(style: PaintingStyle.stroke)),
        );
      }
      await tester.pumpWidget(Center(child: _boulder(1)));
      expect(find.byType(Boulder), _marks(7));
    });
  });

  group('Boulder goldens', skip: goldenSkip, () {
    testWidgets('large and small, greys and tints, and the outline', (
      tester,
    ) async {
      final colors = goldenLooks.currentValue == Brightness.light
          ? SteadyPalette.light
          : SteadyPalette.dark;
      await tester.pumpWidget(
        goldenFrame(
          size: const Size(340, 250),
          child: Center(
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < 6; i++) _boulder(i),
                for (final tint in SteadyColors.boulderTints)
                  Boulder(seed: 9, width: 56, height: 24, color: tint),
                for (final grey in [
                  colors.boulder,
                  colors.boulderTonight,
                  colors.boulderQuiet,
                ])
                  Boulder(seed: 5, width: 28, height: 19, color: grey),
                Boulder.outline(
                  seed: 2,
                  width: 100,
                  height: 36,
                  color: colors.accentTeal,
                ),
              ],
            ),
          ),
        ),
      );
      await expectLater(
        find.byKey(const ValueKey('golden')),
        matchesGoldenFile(goldenPath('boulders')),
      );
    }, variant: goldenLooks);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

void main() {
  // Sending, estimating, ready.
  const stages = SteadyStagedProgress([0.15, 0.9, 1]);

  group('SteadyStagedProgress', () {
    test('each stage starts at the previous stage mark', () {
      expect(stages.valueAt(0, Duration.zero), 0);
      expect(stages.valueAt(1, Duration.zero), 0.15);
      expect(stages.valueAt(2, Duration.zero), 0.9);
    });

    test('eases toward the next mark, quickly first, then slowly', () {
      final atOne = stages.valueAt(1, const Duration(seconds: 1));
      final atTwo = stages.valueAt(1, const Duration(seconds: 2));
      final atFour = stages.valueAt(1, const Duration(seconds: 4));
      expect(atOne, greaterThan(0.15));
      expect(atTwo, greaterThan(atOne));
      expect(atFour, greaterThan(atTwo));
      // Slower each second: the second second adds less than the first.
      expect(atTwo - atOne, lessThan(atOne - 0.15));
      // One half-life in, half of the stage's share is covered.
      expect(
        atTwo,
        closeTo(0.15 + (0.9 - 0.15) * SteadyStagedProgress.maxShare / 2, 1e-9),
      );
    });

    test('never reaches the next mark, however long the stage runs', () {
      for (final seconds in [10, 60, 600, 36000]) {
        final value = stages.valueAt(1, Duration(seconds: seconds));
        expect(value, lessThan(0.9), reason: 'after $seconds s');
        expect(
          value,
          lessThanOrEqualTo(
            0.15 + (0.9 - 0.15) * SteadyStagedProgress.maxShare,
          ),
        );
      }
      // The last stage never shows a full bar before it ends either.
      expect(stages.valueAt(2, const Duration(hours: 1)), lessThan(1));
    });

    test('is full once every stage has ended', () {
      expect(stages.valueAt(3, Duration.zero), 1);
      expect(stages.valueAt(7, Duration.zero), 1);
    });

    test('rejects marks that do not end at 1 or do not increase', () {
      expect(
        () => const SteadyStagedProgress([0.5, 0.8]).valueAt(0, Duration.zero),
        throwsAssertionError,
      );
      expect(
        () =>
            const SteadyStagedProgress([0.5, 0.4, 1]).valueAt(0, Duration.zero),
        throwsAssertionError,
      );
    });
  });

  group('SteadyStagedProgressBar', () {
    double barValue(WidgetTester tester) =>
        tester.widget<SteadyProgressBar>(find.byType(SteadyProgressBar)).value!;

    Widget bar(int stage) => harness(
      SizedBox(
        width: 200,
        child: SteadyStagedProgressBar(
          stages: stages,
          stage: stage,
          label: 'Estimating your meal',
        ),
      ),
    );

    testWidgets('eases within a stage and jumps to the mark when it ends', (
      tester,
    ) async {
      await tester.pumpWidget(bar(0));
      expect(barValue(tester), 0);

      await tester.pump(const Duration(seconds: 1));
      final easing = barValue(tester);
      expect(easing, greaterThan(0));
      expect(easing, lessThan(0.15));

      // A long wait in stage 0 still stops short of its mark.
      await tester.pump(const Duration(seconds: 30));
      expect(barValue(tester), lessThan(0.15));

      // Stage 0 ends: the bar is at its mark and eases on from there.
      await tester.pumpWidget(bar(1));
      expect(barValue(tester), 0.15);
      await tester.pump(const Duration(seconds: 2));
      expect(barValue(tester), greaterThan(0.15));
      expect(barValue(tester), lessThan(0.9));

      // Every stage ended: full, and the ticker stops.
      await tester.pumpWidget(bar(3));
      expect(barValue(tester), 1);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('a stage that changes while the bar is muted starts at its '
        'mark when the bar ticks again', (tester) async {
      Widget muted(int stage, {required bool enabled}) =>
          TickerMode(enabled: enabled, child: bar(stage));

      await tester.pumpWidget(muted(0, enabled: true));
      await tester.pump(const Duration(seconds: 1));

      // Covered (a route over it, say) for a long time, and stage 0 ends
      // while it's covered.
      await tester.pumpWidget(muted(0, enabled: false));
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpWidget(muted(1, enabled: false));
      await tester.pump(const Duration(seconds: 1));

      // Uncovered: the new stage's clock started at the change, not when
      // the bar was covered, so it's still close to stage 1's mark.
      await tester.pumpWidget(muted(1, enabled: true));
      await tester.pump(const Duration(milliseconds: 16));
      expect(barValue(tester), greaterThanOrEqualTo(0.15));
      expect(barValue(tester), lessThan(0.4));
    });
  });
}

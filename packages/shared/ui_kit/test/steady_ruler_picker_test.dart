import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/harness.dart';

void main() {
  const spacing = SteadyRulerPicker.tickSpacing;
  final valueText = find.byKey(const Key('rulerPickerValue'));
  final scroll = find.byKey(const Key('rulerPickerScroll'));

  String shown(WidgetTester tester) => tester
      .widget<RichText>(
        find.descendant(of: valueText, matching: find.byType(RichText)),
      )
      .text
      .toPlainText();

  double offset(WidgetTester tester) =>
      tester.widget<SingleChildScrollView>(scroll).controller!.offset;

  /// A picker at [value] (84 to 700 lbs) whose changes go to [changes];
  /// [rebuild] re-pumps it at a new value, as a parent would.
  Future<void> pumpPicker(
    WidgetTester tester, {
    double value = 284.4,
    List<double>? changes,
  }) => tester.pumpWidget(
    harness(
      SizedBox(
        width: 393,
        child: SteadyRulerPicker(
          value: value,
          min: 50,
          max: 700,
          unit: 'lbs',
          label: 'Current weight',
          onChanged: (v) => changes?.add(v),
        ),
      ),
    ),
  );

  /// Puts a finger on the ruler and moves it past the touch slop, so the
  /// drag has started and later moves scroll one for one.
  Future<TestGesture> startDrag(WidgetTester tester) async {
    final gesture = await tester.startGesture(tester.getCenter(scroll));
    await gesture.moveBy(const Offset(-kDragSlopDefault - 1, 0));
    await gesture.moveBy(const Offset(1, 0));
    await tester.pump(const Duration(milliseconds: 50));
    return gesture;
  }

  /// Moves the drag by [dx] slowly, then holds still long enough that
  /// letting go doesn't fling.
  Future<void> slowMove(WidgetTester tester, TestGesture g, double dx) async {
    await g.moveBy(Offset(dx, 0));
    await tester.pump(const Duration(milliseconds: 50));
  }

  group('SteadyRulerPicker', () {
    testWidgets('shows the value with its unit, one decimal', (tester) async {
      await pumpPicker(tester, value: 284.44);
      expect(shown(tester), '284.4 lbs');
      expect(offset(tester), closeTo((284.4 - 50) * 10 * spacing, 0.001));
    });

    testWidgets('dragging left raises the value a tick at a time, with a '
        'haptic each tick', (tester) async {
      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final changes = <double>[];
      await pumpPicker(tester, changes: changes);

      final gesture = await startDrag(tester);
      changes.clear();
      haptics.clear();
      final start = double.parse(shown(tester).split(' ').first);
      expect(start, 284.4);
      for (var i = 0; i < 5; i++) {
        await slowMove(tester, gesture, -spacing);
      }
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(changes, [284.5, 284.6, 284.7, 284.8, 284.9]);
      expect(haptics, List.filled(5, 'HapticFeedbackType.selectionClick'));
      expect(shown(tester), '284.9 lbs');
    });

    testWidgets('a flick coasts, then settles exactly on a tick', (
      tester,
    ) async {
      final changes = <double>[];
      await pumpPicker(tester, changes: changes);

      await tester.fling(scroll, const Offset(-120, 0), 1500);
      await tester.pumpAndSettle();

      final ticks = offset(tester) / spacing;
      expect(offset(tester), ticks.roundToDouble() * spacing);
      // It coasted past where the finger let go.
      expect(changes.last, greaterThan(284.4 + 120 / spacing / 10));
      expect(shown(tester), '${changes.last.toStringAsFixed(1)} lbs');
    });

    testWidgets('a slow drag that stops between ticks settles on the '
        'nearer one', (tester) async {
      await pumpPicker(tester);
      final gesture = await startDrag(tester);
      await slowMove(tester, gesture, -spacing * 2.3);
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(shown(tester), '284.6 lbs');
      expect(offset(tester), closeTo((284.6 - 50) * 10 * spacing, 0.001));
    });

    testWidgets('stops at the ends: never past max', (tester) async {
      final changes = <double>[];
      await pumpPicker(tester, value: 699.5, changes: changes);
      await tester.fling(scroll, const Offset(-400, 0), 3000);
      await tester.pumpAndSettle();
      expect(shown(tester), '700.0 lbs');
      expect(changes.last, 700);
    });

    testWidgets('a new value from the parent moves the ruler', (tester) async {
      final changes = <double>[];
      await pumpPicker(tester, changes: changes);
      await pumpPicker(tester, value: 180.2, changes: changes);
      await tester.pump();
      expect(shown(tester), '180.2 lbs');
      expect(offset(tester), closeTo((180.2 - 50) * 10 * spacing, 0.001));
      // The parent's own value isn't echoed back to it.
      expect(changes, isEmpty);
    });

    testWidgets('VoiceOver reads one adjustable slider and moves a tick per '
        'swipe', (tester) async {
      final handle = tester.ensureSemantics();
      final changes = <double>[];
      await pumpPicker(tester, changes: changes);

      final node = find.bySemanticsLabel('Current weight');
      expect(
        tester.getSemantics(node),
        isSemantics(
          label: 'Current weight',
          value: '284.4 lbs',
          increasedValue: '284.5 lbs',
          decreasedValue: '284.3 lbs',
          isSlider: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );

      tester.semantics.increase(find.semantics.byLabel('Current weight'));
      await tester.pump();
      expect(changes, [284.5]);
      tester.semantics.decrease(find.semantics.byLabel('Current weight'));
      tester.semantics.decrease(find.semantics.byLabel('Current weight'));
      await tester.pump();
      expect(changes, [284.5, 284.4, 284.3]);
      handle.dispose();
    });

    group('golden', skip: goldenSkip, () {
      testWidgets('the weight and the ruler', (tester) async {
        await loadGoldenFonts();
        await tester.pumpWidget(
          goldenFrame(
            size: const Size(393, 240),
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: SteadyRulerPicker(
              value: 284.4,
              min: 50,
              max: 700,
              unit: 'lbs',
              label: 'Current weight',
              onChanged: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        await expectLater(
          find.byKey(goldenKey),
          matchesGoldenFile(goldenPath('steady_ruler_picker')),
        );
      }, variant: goldenLooks);
    });
  });
}

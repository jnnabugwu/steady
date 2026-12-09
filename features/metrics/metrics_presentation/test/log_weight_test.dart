import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:metrics_presentation/src/today_weight.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';

void main() {
  final today = DateTime.now();
  final day = DateTime(today.year, today.month, today.day);
  final save = find.byKey(const Key('logWeightSave'));
  final error = find.byKey(const Key('logWeightError'));

  late int savedCalls;
  late int closedCalls;

  setUp(() {
    savedCalls = 0;
    closedCalls = 0;
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    FakeHealthKitRepository health,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metricsHealthKitRepositoryProvider.overrideWithValue(health),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: LogWeightModule(
            onSaved: () => savedCalls++,
            onClosed: () => closedCalls++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String shown(WidgetTester tester) => tester
      .widget<RichText>(
        find.descendant(
          of: find.byKey(const Key('rulerPickerValue')),
          matching: find.byType(RichText),
        ),
      )
      .text
      .toPlainText();

  group('LogWeightModule', () {
    testWidgets("starts at the latest Health reading, in Health's unit", (
      tester,
    ) async {
      final health = FakeHealthKitRepository(
        weightUnit: WeightUnit.pounds,
        days: [
          HealthDayTotals(
            date: day.subtract(const Duration(days: 3)),
            weightKg: 85,
          ),
          HealthDayTotals(
            date: day.subtract(const Duration(days: 1)),
            weightKg: 82.4,
          ),
        ],
      );
      await pumpScreen(tester, health);
      expect(shown(tester), '181.7 lb');
    });

    testWidgets('with no reading it starts at 70 kg', (tester) async {
      await pumpScreen(tester, FakeHealthKitRepository());
      expect(shown(tester), '70.0 kg');
    });

    testWidgets('stones show on the ruler in pounds', (tester) async {
      await pumpScreen(
        tester,
        FakeHealthKitRepository(weightUnit: WeightUnit.stones),
      );
      expect(shown(tester), '154.3 lb');
    });

    testWidgets('saving writes the picked weight to Health in kilograms, '
        'then calls onSaved', (tester) async {
      final health = FakeHealthKitRepository(
        weightUnit: WeightUnit.pounds,
        days: [HealthDayTotals(date: day, weightKg: 80)],
      );
      await pumpScreen(tester, health);
      expect(shown(tester), '176.4 lb');

      final ruler = find.byKey(const Key('rulerPickerScroll'));
      final gesture = await tester.startGesture(tester.getCenter(ruler));
      await gesture.moveBy(const Offset(-kDragSlopDefault - 1, 0));
      await gesture.moveBy(const Offset(1, 0));
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.moveBy(
        const Offset(-SteadyRulerPicker.tickSpacing * 10, 0),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(shown(tester), '177.4 lb');

      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(
        health.savedWeights.single.kilograms,
        closeTo(177.4 / 2.20462262185, 1e-9),
      );
      expect(savedCalls, 1);
      expect(error, findsNothing);
    });

    testWidgets("saving without moving the ruler keeps Health's reading", (
      tester,
    ) async {
      final health = FakeHealthKitRepository(
        days: [HealthDayTotals(date: day, weightKg: 82.4)],
      );
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(health.savedWeights.single.kilograms, 82.4);
    });

    testWidgets('the first save asks to write weight, then saves', (
      tester,
    ) async {
      final health = FakeHealthKitRepository(
        writeStatus: HealthWriteStatus.notDetermined,
      );
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(health.requestWeightWriteAccessCalls, 1);
      expect(health.savedWeights, hasLength(1));
      expect(savedCalls, 1);
    });

    testWidgets("a Don't Allow on the sheet saves nothing and says where "
        'to allow it', (tester) async {
      final health = FakeHealthKitRepository(
        writeStatus: HealthWriteStatus.notDetermined,
        allowWriteWhenAsked: false,
      );
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(health.savedWeights, isEmpty);
      expect(savedCalls, 0);
      expect(
        tester.widget<Text>(error).data,
        contains('Settings → Health → Data Access & Devices → Steady'),
      );
    });

    testWidgets("once denied, it doesn't ask again", (tester) async {
      final health = FakeHealthKitRepository(
        writeStatus: HealthWriteStatus.denied,
      );
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(health.requestWeightWriteAccessCalls, 0);
      expect(health.savedWeights, isEmpty);
      expect(error, findsOneWidget);
    });

    testWidgets('a failed save shows why and allows another try', (
      tester,
    ) async {
      final health = FakeHealthKitRepository()
        ..saveFailure = const PlatformChannelFailure('Disk full');
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(error).data,
        'Something went wrong: Disk full',
      );
      expect(savedCalls, 0);

      health.saveFailure = null;
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(health.savedWeights, hasLength(1));
      expect(savedCalls, 1);
    });

    testWidgets('Save is disabled while saving, so a double tap saves once', (
      tester,
    ) async {
      final gate = Completer<void>();
      final health = FakeHealthKitRepository()..saveGate = gate.future;
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pump();
      expect(tester.widget<PrimaryButton>(save).onPressed, isNull);
      await tester.tap(save, warnIfMissed: false);
      gate.complete();
      await tester.pumpAndSettle();
      expect(health.savedWeights, hasLength(1));
      expect(savedCalls, 1);
    });

    testWidgets('close calls onClosed and saves nothing', (tester) async {
      final health = FakeHealthKitRepository();
      await pumpScreen(tester, health);
      await tester.tap(find.byKey(const Key('logWeightClose')));
      expect(closedCalls, 1);
      expect(health.savedWeights, isEmpty);
    });
  });

  group('TodayWeightCard', () {
    testWidgets('"Log weight" shows only with a callback, and calls it', (
      tester,
    ) async {
      var taps = 0;
      Widget card(VoidCallback? onLogWeight) => ShadcnApp(
        theme: steadyTheme,
        home: Center(
          child: TodayWeightCard(
            trendKg: 80,
            todayKg: null,
            unit: WeightUnit.kilograms,
            onLogWeight: onLogWeight,
          ),
        ),
      );
      final button = find.byKey(const Key('todayLogWeight'));

      await tester.pumpWidget(card(null));
      expect(button, findsNothing);

      await tester.pumpWidget(card(() => taps++));
      await tester.tap(button);
      expect(taps, 1);
      // The card's summary is still one label, and the button reads on its
      // own.
      expect(
        find.bySemanticsLabel(RegExp('^Weight trend, 80.0 kg')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Log weight'), findsOneWidget);
    });
  });
}

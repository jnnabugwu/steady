import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:metrics_presentation/src/log_weight.dart'
    show weightUnitForRegion;
import 'package:metrics_presentation/src/today_weight.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';
import 'helpers/fake_metrics_repository.dart';

void main() {
  final today = DateTime.now();
  final day = DateTime(today.year, today.month, today.day);
  final save = find.byKey(const Key('logWeightSave'));
  final error = find.byKey(const Key('logWeightError'));

  /// A reading in Health to start the ruler from, so Save is on at once.
  final reading = [HealthDayTotals(date: day, weightKg: 80)];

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

  /// Drags the ruler left by [ticks] ticks, slowly, so it doesn't fling.
  Future<void> moveRuler(WidgetTester tester, {required int ticks}) async {
    final ruler = find.byKey(const Key('rulerPickerScroll'));
    final gesture = await tester.startGesture(tester.getCenter(ruler));
    await gesture.moveBy(const Offset(-kDragSlopDefault - 1, 0));
    await gesture.moveBy(const Offset(1, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(Offset(-SteadyRulerPicker.tickSpacing * ticks, 0));
    await tester.pump(const Duration(milliseconds: 300));
    await gesture.up();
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

    testWidgets(
      'with no reading it starts at 135 lb (61.2 kg), and Save waits until '
      'the ruler is moved',
      (tester) async {
        final health = FakeHealthKitRepository();
        await pumpScreen(tester, health);
        expect(shown(tester), '61.2 kg');
        expect(tester.widget<PrimaryButton>(save).onPressed, isNull);
        expect(
          tester.widget<Text>(find.byKey(const Key('logWeightHint'))).data,
          startsWith('Slide the ruler to your weight'),
        );

        await moveRuler(tester, ticks: 5);
        expect(shown(tester), '61.7 kg');
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(health.savedWeights.single.kilograms, closeTo(61.7, 1e-9));
      },
    );

    testWidgets('with no reading, a pounds user starts at 135.0 lb', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        FakeHealthKitRepository(weightUnit: WeightUnit.pounds),
      );
      expect(shown(tester), '135.0 lb');
    });

    testWidgets('before Health can say its unit, a US phone gets pounds and '
        'starts at 135.0 lb', (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await pumpScreen(
        tester,
        FakeHealthKitRepository()
          ..weightUnitFailure = const PlatformChannelFailure(
            'Weight access has not been requested yet',
            code: 'authorizationNotDetermined',
          ),
      );
      expect(shown(tester), '135.0 lb');
    });

    testWidgets('before Health can say its unit, a UK phone gets kilograms', (
      tester,
    ) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'GB');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await pumpScreen(
        tester,
        FakeHealthKitRepository()
          ..weightUnitFailure = const PlatformChannelFailure('Not yet'),
      );
      expect(shown(tester), '61.2 kg');
    });

    testWidgets("Health's own unit wins over the region", (tester) async {
      tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await pumpScreen(
        tester,
        FakeHealthKitRepository(
          days: [HealthDayTotals(date: day, weightKg: 80)],
        ),
      );
      expect(shown(tester), '80.0 kg');
    });

    test('weightUnitForRegion', () {
      expect(weightUnitForRegion('US'), WeightUnit.pounds);
      expect(weightUnitForRegion('us'), WeightUnit.pounds);
      expect(weightUnitForRegion('LR'), WeightUnit.pounds);
      expect(weightUnitForRegion('MM'), WeightUnit.pounds);
      expect(weightUnitForRegion('GB'), WeightUnit.kilograms);
      expect(weightUnitForRegion('DE'), WeightUnit.kilograms);
      expect(weightUnitForRegion(null), WeightUnit.kilograms);
    });

    testWidgets('stones show on the ruler in pounds', (tester) async {
      await pumpScreen(
        tester,
        FakeHealthKitRepository(weightUnit: WeightUnit.stones),
      );
      expect(shown(tester), '135.0 lb');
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
        days: reading,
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
        days: reading,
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

    testWidgets('asks even when Health says denied before the sheet was '
        'shown (iOS 27), then saves', (tester) async {
      final health = FakeHealthKitRepository(
        writeStatus: HealthWriteStatus.denied,
        writeSheetAnswered: false,
        days: reading,
      );
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(health.requestWeightWriteAccessCalls, 1);
      expect(health.savedWeights, hasLength(1));
      expect(savedCalls, 1);
    });

    testWidgets('once the sheet was answered with no, asking shows nothing '
        'and it says where to allow it', (tester) async {
      final health = FakeHealthKitRepository(
        writeStatus: HealthWriteStatus.denied,
        days: reading,
      );
      await pumpScreen(tester, health);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(health.requestWeightWriteAccessCalls, 1);
      expect(health.savedWeights, isEmpty);
      expect(savedCalls, 0);
      expect(error, findsOneWidget);
    });

    testWidgets('a failed save shows why and allows another try', (
      tester,
    ) async {
      final health = FakeHealthKitRepository(days: reading)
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
      final health = FakeHealthKitRepository(days: reading)
        ..saveGate = gate.future;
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

  group('LogWeightController', () {
    test('closing the screen mid-save still re-reads Health once the save '
        'lands, so Today shows the new weight', () async {
      final gate = Completer<void>();
      final health = FakeHealthKitRepository(days: reading)
        ..saveGate = gate.future;
      final container = ProviderContainer(
        overrides: [
          metricsHealthKitRepositoryProvider.overrideWithValue(health),
        ],
      );
      addTearDown(container.dispose);
      // Today, listening to Health.
      final window = healthHistoryWindow(today);
      container.listen(
        healthDayTotalsProvider(window.start, window.end),
        (_, _) {},
      );
      await container.read(
        healthDayTotalsProvider(window.start, window.end).future,
      );
      final readsBefore = health.dailyTotalsCalls.length;

      // The screen, which closes while the save is in flight.
      final screen = container.listen(logWeightControllerProvider, (_, _) {});
      final saving = container
          .read(logWeightControllerProvider.notifier)
          .logWeight(82);
      screen.close();
      await container.pump();
      gate.complete();

      expect(await saving, isTrue);
      expect(health.savedWeights.single.kilograms, 82);
      await container.read(
        healthDayTotalsProvider(window.start, window.end).future,
      );
      expect(health.dailyTotalsCalls.length, readsBefore + 1);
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

  group('TodayMetricTiles', () {
    Future<void> pumpTiles(
      WidgetTester tester, {
      required FakeHealthKitRepository health,
      VoidCallback? onLogWeight,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            metricsRepositoryProvider.overrideWithValue(
              FakeMetricsRepository(),
            ),
            metricsHealthKitRepositoryProvider.overrideWithValue(health),
          ],
          child: ShadcnApp(
            theme: steadyTheme,
            home: SingleChildScrollView(
              child: TodayMetricTiles(date: day, onLogWeight: onLogWeight),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final ownCard = find.byKey(const Key('todayLogWeightCard'));
    final weightCard = find.byKey(const Key('todayWeightCard'));
    final button = find.byKey(const Key('todayLogWeight'));

    testWidgets('with no weight reading, Log weight has a card of its own, '
        'under the empty-week card', (tester) async {
      var taps = 0;
      await pumpTiles(
        tester,
        health: FakeHealthKitRepository(),
        onLogWeight: () => taps++,
      );
      expect(weightCard, findsNothing);
      expect(ownCard, findsOneWidget);
      expect(find.byKey(const Key('todayMetricsEmpty')), findsOneWidget);
      await tester.tap(button);
      expect(taps, 1);
    });

    testWidgets('with a reading, the button is on the weight card only', (
      tester,
    ) async {
      await pumpTiles(
        tester,
        health: FakeHealthKitRepository(
          days: [HealthDayTotals(date: day, weightKg: 80)],
        ),
        onLogWeight: () {},
      );
      expect(weightCard, findsOneWidget);
      expect(ownCard, findsNothing);
      expect(button, findsOneWidget);
    });

    testWidgets('without the callback (the Mac), no Log weight at all', (
      tester,
    ) async {
      await pumpTiles(tester, health: FakeHealthKitRepository());
      expect(ownCard, findsNothing);
      expect(button, findsNothing);
    });
  });
}

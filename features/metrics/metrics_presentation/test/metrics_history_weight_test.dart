import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:metrics_presentation/src/metrics_history_module.dart'
    show formatShortDay;
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';
import 'helpers/fake_metrics_repository.dart';

/// The Week tab's weight row and the chips on its day cards (#351). The
/// history reads Health for the 30 days ending on the real today, so these
/// days are relative to it.
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final twoDaysAgo = DateTime(today.year, today.month, today.day - 2);
  // Always before the Friday–Thursday week that holds today.
  final twentyDaysAgo = DateTime(today.year, today.month, today.day - 20);

  late FakeMetricsRepository repository;
  late List<(MetricKind, DateTime?)> openedMetrics;
  late List<DateTime?> openedWeight;

  setUp(() {
    repository = FakeMetricsRepository(
      onGetRange: (_, _) => Ok([
        DailyMetric(date: today, caloriesEaten: 1500),
        DailyMetric(date: twoDaysAgo, caloriesEaten: 2000),
      ]),
    );
    openedMetrics = [];
    openedWeight = [];
  });

  FakeHealthKitRepository health({WeightUnit unit = WeightUnit.kilograms}) =>
      FakeHealthKitRepository(
        weightUnit: unit,
        days: [
          HealthDayTotals(date: today, weightKg: 82.5, steps: 4000),
          HealthDayTotals(date: twentyDaysAgo, weightKg: 84),
        ],
      );

  Future<void> pump(
    WidgetTester tester,
    FakeHealthKitRepository fake, {
    bool weight = true,
  }) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metricsRepositoryProvider.overrideWithValue(repository),
          metricsHealthKitRepositoryProvider.overrideWithValue(fake),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: MetricsHistoryModule(
            today: today,
            onOpenSettings: () {},
            onOpenMetric: (m, d) => openedMetrics.add((m, d)),
            onOpenWeight: weight ? openedWeight.add : null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the weight row shows the latest weigh-in and its change', (
    tester,
  ) async {
    await pump(tester, health());

    expect(find.byKey(const Key('historyWeightRow')), findsOneWidget);
    expect(find.text('Weight · today'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('historyWeightValue'))).data,
      '82.5',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('historyWeightChange'))).data,
      '−1.5 kg since ${formatShortDay(twentyDaysAgo)}',
    );
  });

  testWidgets('the weight row opens Weight on the current week', (
    tester,
  ) async {
    await pump(tester, health());

    await tester.tap(find.byKey(const Key('historyWeightRow')));
    expect(openedWeight, [null]);
  });

  testWidgets('a day with a weigh-in has a weight chip that opens Weight on '
      'that day', (tester) async {
    await pump(tester, health());

    // Today's card only: twoDaysAgo has no weigh-in, and twentyDaysAgo has
    // no card.
    final chip = find.widgetWithText(MetricAccentChip, '82.5 kg');
    expect(chip, findsOneWidget);
    await tester.tap(chip);
    expect(openedWeight, [today]);
  });

  testWidgets('each metric chip opens its metric on its own day', (
    tester,
  ) async {
    await pump(tester, health());

    await tester.tap(find.text('2,000 kcal eaten'));
    await tester.tap(find.text('4,000 steps'));
    expect(openedMetrics, [
      (MetricKind.eaten, twoDaysAgo),
      (MetricKind.steps, today),
    ]);
  });

  testWidgets('a chip says where it goes, and is a 44 px button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, health());

    final chip = find.widgetWithText(MetricAccentChip, '82.5 kg');
    expect(
      find.bySemanticsLabel(RegExp(r'^82\.5 kg on .*Opens Weight for that')),
      findsOneWidget,
    );
    final target = find.descendant(
      of: chip,
      matching: find.byWidgetPredicate(
        (w) => w is ConstrainedBox && w.constraints.minHeight == 44,
      ),
    );
    expect(target, findsOneWidget);
    expect(tester.getSize(target).height, greaterThanOrEqualTo(44));
    handle.dispose();
  });

  testWidgets('a day with no calories has a chip that is not a button', (
    tester,
  ) async {
    repository.onGetRange = (_, _) => Ok([DailyMetric(date: today)]);
    await pump(tester, health());

    await tester.tap(find.text('No calories logged'));
    expect(openedMetrics, isEmpty);
  });

  testWidgets('weight is shown in the unit Health uses', (tester) async {
    await pump(tester, health(unit: WeightUnit.pounds));

    expect(
      tester.widget<Text>(find.byKey(const Key('historyWeightValue'))).data,
      '181.9',
    );
    expect(find.widgetWithText(MetricAccentChip, '181.9 lb'), findsOneWidget);
  });

  testWidgets('without a Weight screen there is no row and no weight chip', (
    tester,
  ) async {
    await pump(tester, health(), weight: false);

    expect(find.byKey(const Key('historyWeightRow')), findsNothing);
    expect(find.widgetWithText(MetricAccentChip, '82.5 kg'), findsNothing);
    // The metric chips still open their metric.
    await tester.tap(find.text('4,000 steps'));
    expect(openedMetrics, [(MetricKind.steps, today)]);
  });

  testWidgets('with no weigh-in there is no row and no chip', (tester) async {
    await pump(tester, FakeHealthKitRepository());

    expect(find.byKey(const Key('historyWeightRow')), findsNothing);
    expect(find.byType(MetricAccentChip), findsWidgets);
    expect(find.widgetWithText(MetricAccentChip, '82.5 kg'), findsNothing);
  });

  testWidgets('no weight until the unit is known', (tester) async {
    final fake = health()..weightUnitFailure = const UnknownFailure('asked');
    await pump(tester, fake);

    expect(find.byKey(const Key('historyWeightRow')), findsNothing);
  });
}

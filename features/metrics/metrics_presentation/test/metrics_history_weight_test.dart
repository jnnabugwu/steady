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

/// The Week tab's weight row, and the chips in Every day (#351). The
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
    bool everyDay = false,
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
          home: everyDay
              ? EveryDayModule(
                  today: today,
                  onClosed: () {},
                  onOpenMetric: (m, d) => openedMetrics.add((m, d)),
                  onOpenWeight: weight ? openedWeight.add : null,
                )
              : MetricsHistoryModule(
                  today: today,
                  scene: const SizedBox.shrink(),
                  onOpenWeight: weight ? () => openedWeight.add(null) : null,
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
    expect(find.text('82.5 kg'), findsOneWidget);
    expect(
      find.text(
        'Weighed today · −1.5 kg since ${formatShortDay(twentyDaysAgo)}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a weigh-in from this week says its weekday, an older one its '
      'date', (tester) async {
    for (final (day, says) in [
      (twoDaysAgo, RegExp(r'^Weighed \w+day$')),
      (twentyDaysAgo, 'Weighed ${formatShortDay(twentyDaysAgo)}'),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pump(
        tester,
        FakeHealthKitRepository(
          weightUnit: WeightUnit.kilograms,
          days: [HealthDayTotals(date: day, weightKg: 82.5)],
        ),
      );
      expect(find.textContaining(says), findsOneWidget);
    }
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
    await pump(tester, health(), everyDay: true);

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
    await pump(tester, health(), everyDay: true);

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
    await pump(tester, health(), everyDay: true);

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
    await pump(tester, health(), everyDay: true);

    await tester.tap(find.text('No calories logged'));
    expect(openedMetrics, isEmpty);
  });

  testWidgets('weight is shown in the unit Health uses', (tester) async {
    await pump(tester, health(unit: WeightUnit.pounds));
    expect(find.text('181.9 lb'), findsOneWidget);

    await pump(tester, health(unit: WeightUnit.pounds), everyDay: true);
    expect(find.widgetWithText(MetricAccentChip, '181.9 lb'), findsOneWidget);
  });

  testWidgets('without a Weight screen there is no row and no weight chip', (
    tester,
  ) async {
    await pump(tester, health(), weight: false);

    expect(find.byKey(const Key('historyWeightRow')), findsNothing);

    await pump(tester, health(), weight: false, everyDay: true);
    expect(find.widgetWithText(MetricAccentChip, '82.5 kg'), findsNothing);
    // The metric chips still open their metric.
    await tester.tap(find.text('4,000 steps'));
    expect(openedMetrics, [(MetricKind.steps, today)]);
  });

  testWidgets('with no weigh-in there is no row and no chip', (tester) async {
    await pump(tester, FakeHealthKitRepository());

    expect(find.byKey(const Key('historyWeightRow')), findsNothing);

    await pump(tester, FakeHealthKitRepository(), everyDay: true);
    expect(find.byType(MetricAccentChip), findsWidgets);
    expect(find.widgetWithText(MetricAccentChip, '82.5 kg'), findsNothing);
  });

  testWidgets('no weight until the unit is known', (tester) async {
    final fake = health()..weightUnitFailure = const UnknownFailure('asked');
    await pump(tester, fake);

    expect(find.byKey(const Key('historyWeightRow')), findsNothing);
  });
}

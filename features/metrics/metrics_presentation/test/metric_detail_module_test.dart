import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';
import 'helpers/fake_metrics_repository.dart';

void main() {
  // A Monday: the week is Fri Dec 11 to Thu Dec 17.
  final today = DateTime(2026, 12, 14);
  late FakeMetricsRepository repository;
  late int closed;

  setUp(() {
    closed = 0;
    repository = FakeMetricsRepository(
      onGetRange: (start, end) => Ok([
        for (final (day, kcal) in [
          (DateTime(2026, 12, 11), 2010),
          (DateTime(2026, 12, 12), 2290),
          (today, 1520),
          (DateTime(2026, 12, 7), 1800),
        ])
          if (!day.isBefore(start) && !day.isAfter(end))
            DailyMetric(date: day, caloriesEaten: kcal),
      ]),
    );
  });

  Future<void> pump(
    WidgetTester tester,
    MetricKind metric, {
    HealthKitRepository? health,
  }) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metricsRepositoryProvider.overrideWithValue(repository),
          if (health != null)
            metricsHealthKitRepositoryProvider.overrideWithValue(health),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: MetricDetailModule(
            metric: metric,
            today: today,
            onClosed: () => closed++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(Key(key))).data!;

  testWidgets('the week is Friday to Thursday, averaged over days with a '
      'value', (tester) async {
    await pump(tester, MetricKind.eaten);

    expect(text(tester, 'metricPeriodLabel'), 'Dec 11 – 17');
    expect(text(tester, 'metricReadoutLabel'), 'Daily average');
    // Sun Dec 13 has nothing, and Tue–Thu haven't happened: (2010 + 2290 +
    // 1520) / 3.
    expect(text(tester, 'metricReadoutValue'), '1,940');
    expect(find.text('Highest'), findsOneWidget);
    expect(find.text('2,290'), findsOneWidget);
    // The week before (Dec 4–10) had one day, Dec 7.
    expect(text(tester, 'metricWeekBefore'), '1,800 a day');
    expect(repository.getRangeCalls.last, (
      DateTime(2026, 12, 4),
      DateTime(2026, 12, 17),
    ));
  });

  testWidgets('tapping a bar shows that day; tapping it again, the average', (
    tester,
  ) async {
    await pump(tester, MetricKind.eaten);

    await tester.tap(find.byKey(const Key('metricBar_1')));
    await tester.pump();
    expect(text(tester, 'metricReadoutLabel'), 'Sat, Dec 12');
    expect(text(tester, 'metricReadoutValue'), '2,290');

    await tester.tap(find.byKey(const Key('metricBar_2')));
    await tester.pump();
    expect(text(tester, 'metricReadoutValue'), '—');
    expect(text(tester, 'metricReadoutSub'), 'Nothing for this day');

    await tester.tap(find.byKey(const Key('metricBar_2')));
    await tester.pump();
    expect(text(tester, 'metricReadoutLabel'), 'Daily average');
  });

  testWidgets("days after today can't be tapped", (tester) async {
    await pump(tester, MetricKind.eaten);

    await tester.tap(find.byKey(const Key('metricBar_5')));
    await tester.pump();
    expect(text(tester, 'metricReadoutLabel'), 'Daily average');
  });

  testWidgets('Month shows the 30 days ending today, week by week', (
    tester,
  ) async {
    await pump(tester, MetricKind.eaten);

    await tester.tap(find.byKey(const Key('metricRange_month')));
    await tester.pumpAndSettle();

    expect(text(tester, 'metricPeriodLabel'), 'Nov 15 – Dec 14');
    expect(find.text('WEEK BY WEEK · DAILY AVERAGE'), findsOneWidget);
    expect(find.byKey(const Key('metricWeekBefore')), findsNothing);
    expect(repository.getRangeCalls.last, (DateTime(2026, 11, 15), today));
    // 1800, 2010, 2290 and 1520 over four days.
    expect(text(tester, 'metricReadoutValue'), '1,905');
  });

  testWidgets('Earlier pages back, Later comes back, never past today', (
    tester,
  ) async {
    await pump(tester, MetricKind.eaten);

    await tester.tap(find.byKey(const Key('metricLater')));
    await tester.pump();
    expect(text(tester, 'metricPeriodLabel'), 'Dec 11 – 17');

    await tester.tap(find.byKey(const Key('metricEarlier')));
    await tester.pumpAndSettle();
    expect(text(tester, 'metricPeriodLabel'), 'Dec 4 – 10');
    expect(text(tester, 'metricReadoutValue'), '1,800');

    await tester.tap(find.byKey(const Key('metricLater')));
    await tester.pumpAndSettle();
    expect(text(tester, 'metricPeriodLabel'), 'Dec 11 – 17');
  });

  testWidgets('Burned splits a day into active and resting', (tester) async {
    await pump(
      tester,
      MetricKind.burned,
      health: FakeHealthKitRepository(
        days: [
          HealthDayTotals(
            date: DateTime(2026, 12, 12),
            caloriesBurnedActive: 900,
            caloriesBurnedBasal: 1720,
          ),
        ],
      ),
    );

    expect(text(tester, 'metricReadoutValue'), '2,620');
    await tester.tap(find.byKey(const Key('metricBar_1')));
    await tester.pump();
    expect(text(tester, 'metricReadoutSub'), 'Active 900 · Resting 1,720');
  });

  testWidgets('a period with nothing says so, with no figures', (tester) async {
    await pump(tester, MetricKind.steps);

    expect(text(tester, 'metricReadoutValue'), '—');
    expect(text(tester, 'metricReadoutSub'), 'Nothing for these days yet');
    expect(find.text('Highest'), findsNothing);
  });

  testWidgets('a failed read shows the Failure, and Retry reads again', (
    tester,
  ) async {
    repository.onGetRange = (_, _) => const Err(UnknownFailure('disk is full'));
    await pump(tester, MetricKind.eaten);

    expect(find.textContaining('disk is full'), findsOneWidget);
    final calls = repository.getRangeCalls.length;
    await tester.tap(find.byKey(const Key('metricDetailRetry')));
    await tester.pumpAndSettle();
    expect(repository.getRangeCalls.length, calls + 1);
  });

  testWidgets('Back calls onClosed', (tester) async {
    await pump(tester, MetricKind.eaten);

    await tester.tap(find.byKey(const Key('metricDetailBack')));
    expect(closed, 1);
  });

  group('the tiles open it', () {
    testWidgets("Today's tiles are buttons with no bars", (tester) async {
      final opened = <MetricKind>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [metricsRepositoryProvider.overrideWithValue(repository)],
          child: ShadcnApp(
            theme: steadyTheme,
            home: TodayMetricTiles(date: today, onOpenMetric: opened.add),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('metric-bar-0')), findsNothing);
      await tester.tap(find.byKey(const Key('todayTile_eaten')));
      expect(opened, [MetricKind.eaten]);
    });

    testWidgets("the Week tab's tiles too, with no day", (tester) async {
      final opened = <(MetricKind, DateTime?)>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [metricsRepositoryProvider.overrideWithValue(repository)],
          child: ShadcnApp(
            theme: steadyTheme,
            home: MetricsHistoryModule(
              onImportRequested: () {},
              onOpenSettings: () {},
              onOpenMetric: (m, d) => opened.add((m, d)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('historyTile_eaten')));
      expect(opened, [(MetricKind.eaten, null)]);
    });
  });
}

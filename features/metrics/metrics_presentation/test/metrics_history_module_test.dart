import 'dart:async';

import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:metrics_presentation/src/metrics_history_module.dart'
    show
        averageCoverage,
        formatDay,
        formatShortDay,
        formatThousands,
        summaryLine;
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';
import 'helpers/fake_metrics_repository.dart';

/// Two days of its Friday–Thursday week have finished: Aug 14 and 15.
final _sunday = DateTime(2026, 8, 16);

void main() {
  late FakeMetricsRepository repository;
  late int settingsRequests;
  final emptyText = find.text('No days yet. Log a meal with + to get started.');

  setUp(() {
    repository = FakeMetricsRepository();
    settingsRequests = 0;
  });

  Future<void> pumpInScope(
    WidgetTester tester, {
    HealthKitRepository? health,
    Widget? banner,
    Widget? footer,
    Widget? workouts,
    DateTime? today,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        metricsRepositoryProvider.overrideWithValue(repository),
        if (health != null)
          metricsHealthKitRepositoryProvider.overrideWithValue(health),
      ],
      child: ShadcnApp(
        theme: steadyTheme,
        home: MetricsHistoryModule(
          today: today ?? _sunday,
          onOpenSettings: () => settingsRequests++,
          banner: banner,
          footer: footer,
          workouts: workouts,
        ),
      ),
    ),
  );

  group('MetricsHistoryModule', () {
    testWidgets('shows the banner slot above the history', (tester) async {
      await pumpInScope(
        tester,
        banner: const SizedBox(key: Key('testBanner'), height: 40),
      );
      await tester.pumpAndSettle();

      final banner = find.byKey(const Key('testBanner'));
      expect(banner, findsOneWidget);
      expect(
        tester.getTopLeft(banner).dy,
        lessThan(tester.getTopLeft(emptyText).dy),
      );
    });

    testWidgets('pins the footer slot below the history', (tester) async {
      await pumpInScope(
        tester,
        footer: const SizedBox(key: Key('testFooter'), height: 52),
      );
      await tester.pumpAndSettle();

      final footer = find.byKey(const Key('testFooter'));
      expect(footer, findsOneWidget);
      expect(
        tester.getTopLeft(footer).dy,
        greaterThan(tester.getBottomLeft(emptyText).dy),
      );
    });

    testWidgets('shows the workouts slot after the overview, before the days', (
      tester,
    ) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 2000)]);
      await pumpInScope(
        tester,
        workouts: const SizedBox(key: Key('testWorkouts'), height: 40),
      );
      await tester.pumpAndSettle();

      final slot = find.byKey(const Key('testWorkouts'));
      expect(slot, findsOneWidget);
      expect(
        tester.getTopLeft(slot).dy,
        greaterThanOrEqualTo(
          tester.getBottomLeft(find.byKey(const Key('historySummary'))).dy,
        ),
      );
      // Before the first day row.
      final firstDay = find.textContaining('Aug 15').last;
      expect(
        tester.getBottomLeft(slot).dy,
        lessThanOrEqualTo(tester.getTopLeft(firstDay).dy),
      );
    });

    testWidgets('shows the workouts slot with no days too', (tester) async {
      await pumpInScope(
        tester,
        workouts: const SizedBox(key: Key('testWorkouts'), height: 40),
      );
      await tester.pumpAndSettle();

      expect(emptyText, findsOneWidget);
      expect(find.byKey(const Key('testWorkouts')), findsOneWidget);
    });

    testWidgets('adds no gap around a slot that shows nothing', (tester) async {
      repository.onGetRange = (_, _) => Ok([
        DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 2000),
        DailyMetric(date: DateTime(2026, 8, 14), caloriesEaten: 1900),
      ]);
      await pumpInScope(tester);
      await tester.pumpAndSettle();
      final without = tester.getTopLeft(find.textContaining('Aug 14').last).dy;

      await pumpInScope(tester, workouts: const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.textContaining('Aug 14').last).dy, without);
    });

    testWidgets('shows the skeleton and the bar while loading', (tester) async {
      final completer = Completer<Result<List<DailyMetric>>>();
      repository.onGetRange = (_, _) => completer.future;

      await pumpInScope(tester);
      expect(find.text('Steady'), findsOneWidget);
      // Nothing for the first 300 ms.
      expect(find.byType(SteadyProgressBar), findsNothing);
      await tester.pump(SteadyLoading.delay);
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsWidgets);
      expect(find.bySemanticsLabel('Loading your history'), findsOneWidget);

      completer.complete(const Ok([]));
      await tester.pumpAndSettle();
      expect(find.byType(SteadyProgressBar), findsNothing);
      expect(find.byType(SteadySkeleton), findsNothing);
      expect(emptyText, findsOneWidget);
    });

    testWidgets('the gear button calls onOpenSettings', (tester) async {
      await pumpInScope(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('openSettingsButton')));
      await tester.pump();

      expect(settingsRequests, 1);
      expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    });

    testWidgets('empty state points at the + and has no import button', (
      tester,
    ) async {
      await pumpInScope(tester);
      await tester.pumpAndSettle();

      expect(emptyText, findsOneWidget);
      expect(find.byKey(const Key('importButton_empty')), findsNothing);
      expect(find.text('Import Cal AI PDF'), findsNothing);
    });

    testWidgets('renders one row per day, newest first, with a summary', (
      tester,
    ) async {
      repository.onGetRange = (_, _) => Ok([
        DailyMetric(date: DateTime(2026, 8, 14), caloriesEaten: 2000),
        DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 1330),
        DailyMetric(date: DateTime(2026, 8, 13)),
      ]);

      await pumpInScope(tester);
      await tester.pumpAndSettle();

      expect(find.text('3 days · avg 1,665 kcal eaten'), findsOneWidget);
      expect(find.text('Sat, Aug 15 2026'), findsOneWidget);
      expect(find.text('1,330 kcal eaten'), findsOneWidget);
      expect(find.text('Fri, Aug 14 2026'), findsOneWidget);
      expect(find.text('2,000 kcal eaten'), findsOneWidget);
      expect(find.text('Thu, Aug 13 2026'), findsOneWidget);
      expect(find.text('No calories logged'), findsOneWidget);

      // One week tile, for the only metric there is (no Health here).
      expect(
        find.text('THIS WEEK · FRI, AUG 14 – THU, AUG 20'),
        findsOneWidget,
      );
      // Both finished days have calories: the tile says so.
      expect(
        find.bySemanticsLabel('Avg eaten, 1,665 kcal, avg of 2 days'),
        findsOneWidget,
      );
      expect(find.text('avg of 2 days'), findsOneWidget);
      expect(find.byKey(const Key('historyTile_burned')), findsNothing);
      expect(find.byKey(const Key('historyTile_steps')), findsNothing);

      final sat = tester.getTopLeft(find.text('Sat, Aug 15 2026')).dy;
      final fri = tester.getTopLeft(find.text('Fri, Aug 14 2026')).dy;
      final thu = tester.getTopLeft(find.text('Thu, Aug 13 2026')).dy;
      expect(sat, lessThan(fri));
      expect(fri, lessThan(thu));
    });

    group("the tiles average this week's finished days (#457)", () {
      /// 2,000 on the Friday, 100 more each day after, and last week's 9,000.
      List<DailyMetric> daysTo(DateTime today, {Set<int> missing = const {}}) =>
          [
            for (
              var d = DateTime(2026, 8, 7);
              !d.isAfter(today);
              d = DateTime(d.year, d.month, d.day + 1)
            )
              if (!missing.contains(d.day))
                DailyMetric(
                  date: d,
                  caloriesEaten: d.day < 14 ? 9000 : 2000 + (d.day - 14) * 100,
                ),
          ];

      Future<void> pumpOn(
        WidgetTester tester,
        DateTime today, {
        Set<int> missing = const {},
      }) async {
        repository.onGetRange = (_, _) => Ok(daysTo(today, missing: missing));
        await pumpInScope(tester, today: today);
        await tester.pumpAndSettle();
      }

      testWidgets('Friday: none has finished, so no tiles and no label', (
        tester,
      ) async {
        await pumpOn(tester, DateTime(2026, 8, 14));
        expect(find.byType(MetricTile), findsNothing);
        expect(find.byKey(const Key('historyWeekLabel')), findsNothing);
        // The days are still there.
        expect(find.text('Fri, Aug 14 2026'), findsOneWidget);
      });

      for (final (name, today, missing, average, days) in [
        ('Saturday', DateTime(2026, 8, 15), <int>{}, '2,000', '1 day'),
        ('Sunday', DateTime(2026, 8, 16), <int>{}, '2,050', '2 days'),
        ('Thursday', DateTime(2026, 8, 20), <int>{}, '2,250', '6 days'),
        (
          'Thursday, two missing',
          DateTime(2026, 8, 20),
          {15, 19},
          '2,225',
          '4 days',
        ),
      ]) {
        testWidgets('$name: today is left out', (tester) async {
          await pumpOn(tester, today, missing: missing);
          final tile = tester.widget<MetricTile>(find.byType(MetricTile));
          expect(tile.value, average);
          expect(find.text('avg of $days'), findsOneWidget);
          expect(
            find.text('THIS WEEK · FRI, AUG 14 – THU, AUG 20'),
            findsOneWidget,
          );
        });
      }
    });

    test('averageCoverage counts the days averaged', () {
      expect(averageCoverage(1), 'avg of 1 day');
      expect(averageCoverage(6), 'avg of 6 days');
    });

    group('live Apple Health', () {
      final today = _sunday;
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final twoDaysAgo = DateTime(today.year, today.month, today.day - 2);

      testWidgets('merges live steps and burned into the stored days, and '
          'shows a Health-only day', (tester) async {
        repository.onGetRange = (_, _) => Ok([
          DailyMetric(date: yesterday, caloriesEaten: 1800),
          DailyMetric(date: twoDaysAgo, caloriesEaten: 2000),
        ]);
        final health = FakeHealthKitRepository(
          days: [
            HealthDayTotals(
              date: today,
              steps: 4000,
              caloriesBurnedBasal: 1600,
            ),
            HealthDayTotals(
              date: yesterday,
              steps: 9500,
              caloriesBurnedActive: 400,
              caloriesBurnedBasal: 1700,
            ),
          ],
        );

        await pumpInScope(tester, health: health);
        await tester.pumpAndSettle();

        // Today has Health data but no stored row, and still shows.
        expect(
          find.text(
            '3 days · avg 1,900 kcal eaten · '
            'last 30 days: avg 1,850 burned · 6,750 steps',
          ),
          findsOneWidget,
        );
        expect(find.text('2,100 kcal burned'), findsOneWidget);
        expect(find.text('9,500 steps'), findsOneWidget);
        expect(find.text('1,600 kcal burned'), findsOneWidget);
        expect(find.text('4,000 steps'), findsOneWidget);
        expect(find.text(formatDay(today)), findsOneWidget);
        // A week tile per metric, averaged over the finished days that have
        // it: today's 4,000 steps so far aren't in it.
        final tiles = tester.widgetList<MetricTile>(find.byType(MetricTile));
        expect(
          [for (final t in tiles) (t.label, t.value, t.accent)],
          [
            ('Avg eaten', '1,900', MetricAccent.caloriesEaten),
            ('Avg burned', '2,100', MetricAccent.caloriesBurned),
            ('Avg steps', '9,500', MetricAccent.steps),
          ],
        );
        for (final (metric, days) in [
          ('eaten', '2 days'),
          ('burned', '1 day'),
          ('steps', '1 day'),
        ]) {
          final caption = find.byKey(Key('historyTileCoverage_$metric'));
          expect(tester.widget<Text>(caption).data, 'avg of $days');
        }
        // The window is the last healthHistoryDays days, ending today.
        final window = healthHistoryWindow(today);
        expect(health.dailyTotalsCalls, [(window.start, window.end)]);
      });

      testWidgets('a Health-only history is not the empty state', (
        tester,
      ) async {
        await pumpInScope(
          tester,
          health: FakeHealthKitRepository(
            days: [HealthDayTotals(date: today, steps: 42)],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('No days yet'), findsNothing);
        expect(find.text('1 day · last 30 days: avg 42 steps'), findsOneWidget);
      });

      testWidgets('ignores Health fields an older build stored in the row', (
        tester,
      ) async {
        repository.onGetRange = (_, _) => Ok([
          DailyMetric(
            date: yesterday,
            caloriesEaten: 1800,
            steps: 1111,
            caloriesBurnedBasal: 2222,
          ),
        ]);

        await pumpInScope(tester);
        await tester.pumpAndSettle();

        expect(find.text('1 day · avg 1,800 kcal eaten'), findsOneWidget);
        expect(find.textContaining('steps'), findsNothing);
        expect(find.textContaining('burned'), findsNothing);
      });

      testWidgets('a Health failure leaves the stored days showing', (
        tester,
      ) async {
        repository.onGetRange = (_, _) =>
            Ok([DailyMetric(date: yesterday, caloriesEaten: 1800)]);
        final health = FakeHealthKitRepository()
          ..failure = const PlatformChannelFailure('locked');

        await pumpInScope(tester, health: health);
        await tester.pumpAndSettle();

        expect(find.text('1 day · avg 1,800 kcal eaten'), findsOneWidget);
        expect(find.textContaining('Something went wrong'), findsNothing);
      });
    });

    testWidgets('the header has the gear and no import button (#370)', (
      tester,
    ) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 1330)]);

      await pumpInScope(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('openSettingsButton')), findsOneWidget);
      expect(find.byKey(const Key('importButton_header')), findsNothing);
    });

    testWidgets('renders the Failure and retries on tap', (tester) async {
      repository.onGetRange = (_, _) =>
          const Err(PlatformChannelFailure('channel down'));

      await pumpInScope(tester);
      await tester.pumpAndSettle();
      expect(find.text('Something went wrong: channel down'), findsOneWidget);

      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 1330)]);
      await tester.tap(find.byKey(const Key('retryButton')));
      await tester.pumpAndSettle();

      expect(repository.getRangeCalls, hasLength(2));
      expect(find.text('Sat, Aug 15 2026'), findsOneWidget);
    });
  });

  group('formatting', () {
    test('formatDay', () {
      expect(formatDay(DateTime(2026, 8, 15)), 'Sat, Aug 15 2026');
      expect(formatDay(DateTime(2026, 1, 5)), 'Mon, Jan 5 2026');
    });

    test('formatShortDay', () {
      expect(formatShortDay(DateTime(2026, 8, 9)), 'Aug 9');
    });

    test('formatThousands', () {
      expect(formatThousands(0), '0');
      expect(formatThousands(999), '999');
      expect(formatThousands(1330), '1,330');
      expect(formatThousands(1234567), '1,234,567');
      expect(formatThousands(-4200), '-4,200');
    });

    test('summaryLine averages only days with caloriesEaten', () {
      expect(summaryLine([DailyMetric(date: DateTime(2026, 8, 15))]), '1 day');
      expect(
        summaryLine([
          DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 1000),
          DailyMetric(date: DateTime(2026, 8, 14)),
        ]),
        '2 days · avg 1,000 kcal eaten',
      );
    });

    test('summaryLine adds burned and steps when Health data is there', () {
      expect(
        summaryLine([
          DailyMetric(
            date: DateTime(2026, 8, 15),
            caloriesEaten: 2000,
            caloriesBurnedActive: 500,
            caloriesBurnedBasal: 1700,
            steps: 9000,
          ),
          DailyMetric(
            date: DateTime(2026, 8, 14),
            caloriesEaten: 1800,
            caloriesBurnedActive: 300,
            caloriesBurnedBasal: 1700,
            steps: 5000,
          ),
          // Eaten only: doesn't drag the burned or steps averages down.
          DailyMetric(date: DateTime(2026, 8, 13), caloriesEaten: 1900),
        ]),
        '3 days · avg 1,900 kcal eaten · '
        'last 30 days: avg 2,100 burned · 7,000 steps',
      );
      expect(
        summaryLine([
          DailyMetric(
            date: DateTime(2026, 8, 15),
            caloriesBurnedBasal: 1700,
            steps: 1234,
          ),
        ]),
        '1 day · last 30 days: avg 1,700 kcal burned · 1,234 steps',
      );
      expect(
        summaryLine([DailyMetric(date: DateTime(2026, 8, 15), steps: 42)]),
        '1 day · last 30 days: avg 42 steps',
      );
    });
  });
}

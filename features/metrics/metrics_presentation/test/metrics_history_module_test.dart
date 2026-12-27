import 'dart:async';

import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:metrics_presentation/src/metrics_history_module.dart'
    show averageCoverage, formatDay, formatShortDay, formatThousands;
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_health_kit_repository.dart';
import 'helpers/fake_metrics_repository.dart';

/// Two days of its Friday–Thursday week have finished: Aug 14 and 15.
final _sunday = DateTime(2026, 8, 16);

void main() {
  late FakeMetricsRepository repository;
  var closed = 0;
  final emptyText = find.text('No days yet. Log a meal with + to get started.');

  setUp(() {
    repository = FakeMetricsRepository();
  });

  Future<void> pumpInScope(
    WidgetTester tester, {
    HealthKitRepository? health,
    Widget? workouts,
    Widget? weeksBefore,
    VoidCallback? onOpenRecap,
    VoidCallback? onSeeEveryDay,
    DateTime? today,
    bool everyDay = false,
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        metricsRepositoryProvider.overrideWithValue(repository),
        if (health != null)
          metricsHealthKitRepositoryProvider.overrideWithValue(health),
      ],
      child: ShadcnApp(
        theme: steadyTheme,
        home: everyDay
            ? EveryDayModule(today: today ?? _sunday, onClosed: () => closed++)
            : MetricsHistoryModule(
                today: today ?? _sunday,
                scene: const SizedBox(key: Key('testScene'), height: 200),
                workouts: workouts,
                weeksBefore: weeksBefore,
                onOpenRecap: onOpenRecap,
                onSeeEveryDay: onSeeEveryDay,
              ),
      ),
    ),
  );

  group('MetricsHistoryModule', () {
    testWidgets('the scene, the recap, the numbers, the workouts, the weeks '
        'before, then every day', (tester) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 2000)]);
      final opened = <String>[];
      await pumpInScope(
        tester,
        workouts: const SizedBox(key: Key('testWorkouts'), height: 40),
        weeksBefore: const SizedBox(key: Key('testWeeksBefore'), height: 40),
        onOpenRecap: () => opened.add('recap'),
        onSeeEveryDay: () => opened.add('days'),
      );
      await tester.pumpAndSettle();

      const keys = [
        'testScene',
        'weekRecapRow',
        'historyTile_eaten',
        'testWorkouts',
        'testWeeksBefore',
        'weekEveryDay',
      ];
      final tops = [
        for (final key in keys) tester.getTopLeft(find.byKey(Key(key))).dy,
      ];
      expect(tops, [...tops]..sort());

      for (final key in ['weekRecapRow', 'weekEveryDay']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(key)));
      }
      expect(opened, ['recap', 'days']);
    });

    testWidgets('no recap to open, and nowhere to see every day: no rows', (
      tester,
    ) async {
      await pumpInScope(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weekRecapRow')), findsNothing);
      expect(find.byKey(const Key('weekEveryDay')), findsNothing);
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

    testWidgets('shows the skeleton and the bar while loading', (tester) async {
      final completer = Completer<Result<List<DailyMetric>>>();
      repository.onGetRange = (_, _) => completer.future;

      await pumpInScope(tester);
      expect(find.byKey(const Key('testScene')), findsOneWidget);
      // Nothing for the first 300 ms.
      expect(find.byType(SteadyProgressBar), findsNothing);
      await tester.pump(SteadyLoading.delay);
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsWidgets);
      expect(find.bySemanticsLabel('Loading your week'), findsOneWidget);

      completer.complete(const Ok([]));
      await tester.pumpAndSettle();
      expect(find.byType(SteadyProgressBar), findsNothing);
      expect(find.byType(SteadySkeleton), findsNothing);
      expect(emptyText, findsOneWidget);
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

    testWidgets('every day is a list of its own, newest first', (tester) async {
      repository.onGetRange = (_, _) => Ok([
        DailyMetric(date: DateTime(2026, 8, 14), caloriesEaten: 2000),
        DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 1330),
        DailyMetric(date: DateTime(2026, 8, 13)),
      ]);

      await pumpInScope(tester, everyDay: true);
      await tester.pumpAndSettle();

      expect(find.text('1,330 kcal eaten'), findsOneWidget);
      expect(find.text('2,000 kcal eaten'), findsOneWidget);
      expect(find.text('No calories logged'), findsOneWidget);
      final sat = tester.getTopLeft(find.text('Sat, Aug 15 2026')).dy;
      final fri = tester.getTopLeft(find.text('Fri, Aug 14 2026')).dy;
      final thu = tester.getTopLeft(find.text('Thu, Aug 13 2026')).dy;
      expect(sat, lessThan(fri));
      expect(fri, lessThan(thu));

      await tester.tap(find.byKey(const Key('everyDayBack')));
      expect(closed, 1);
    });

    testWidgets('every day with none says so', (tester) async {
      await pumpInScope(tester, everyDay: true);
      await tester.pumpAndSettle();
      expect(emptyText, findsOneWidget);
    });

    testWidgets('a row only for the metrics there are', (tester) async {
      repository.onGetRange = (_, _) => Ok([
        DailyMetric(date: DateTime(2026, 8, 14), caloriesEaten: 2000),
        DailyMetric(date: DateTime(2026, 8, 15), caloriesEaten: 1330),
      ]);
      await pumpInScope(tester);
      await tester.pumpAndSettle();

      expect(find.text('A usual day this week'), findsOneWidget);
      expect(find.text('Friday to Saturday, 2 days'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Average eaten, 1,665 cal, avg of 2 days'),
        findsOneWidget,
      );
      // Both days have calories, so the row itself doesn't say so.
      expect(find.text('avg of 2 days'), findsNothing);
      expect(find.byKey(const Key('historyTile_burned')), findsNothing);
      expect(find.byKey(const Key('historyTile_steps')), findsNothing);
    });

    group("the rows average this week's finished days (#457)", () {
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

      testWidgets('Friday: none has finished, so a line says when they start', (
        tester,
      ) async {
        await pumpOn(tester, DateTime(2026, 8, 14));
        expect(find.byKey(const Key('historyTile_eaten')), findsNothing);
        expect(find.byKey(const Key('weekAverageDays')), findsNothing);
        expect(
          find.text(
            'This week’s averages start tomorrow, once Friday is done.',
          ),
          findsOneWidget,
        );
      });

      for (final (name, today, missing, average, label, coverage) in [
        (
          'Saturday',
          DateTime(2026, 8, 15),
          <int>{},
          '2,000 cal',
          'Friday, 1 day',
          null,
        ),
        (
          'Sunday',
          DateTime(2026, 8, 16),
          <int>{},
          '2,050 cal',
          'Friday to Saturday, 2 days',
          null,
        ),
        (
          'Thursday',
          DateTime(2026, 8, 20),
          <int>{},
          '2,250 cal',
          'Friday to Wednesday, 6 days',
          null,
        ),
        (
          'Thursday, two missing',
          DateTime(2026, 8, 20),
          {15, 19},
          '2,225 cal',
          'Friday to Wednesday, 6 days',
          'avg of 4 days',
        ),
      ]) {
        testWidgets('$name: today is left out', (tester) async {
          await pumpOn(tester, today, missing: missing);
          final row = tester.widget<SteadyRow>(
            find.byKey(const Key('historyTile_eaten')),
          );
          expect(row.value, average);
          expect(row.detail, coverage);
          expect(find.text(label), findsOneWidget);
          expect(find.byKey(const Key('weekNote')), findsNothing);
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

        await pumpInScope(tester, health: health, everyDay: true);
        await tester.pumpAndSettle();

        // Today has Health data but no stored row, and still shows.
        expect(find.text('2,100 kcal burned'), findsOneWidget);
        expect(find.text('9,500 steps'), findsOneWidget);
        expect(find.text('1,600 kcal burned'), findsOneWidget);
        expect(find.text('4,000 steps'), findsOneWidget);
        expect(find.text(formatDay(today)), findsOneWidget);

        // On the Week tab, a row per metric, averaged over the finished days
        // that have it: today's 4,000 steps so far aren't in it.
        await pumpInScope(tester, health: health);
        await tester.pumpAndSettle();
        final rows = tester.widgetList<SteadyRow>(find.byType(SteadyRow));
        expect(
          [for (final r in rows) (r.label, r.value, r.detail)],
          [
            ('Eaten', '1,900 cal', null),
            ('Burned', '2,100 cal', 'avg of 1 day'),
            ('Steps', '9,500', 'avg of 1 day'),
          ],
        );
        // No average over all history, today included (#457).
        expect(find.textContaining('last 30 days'), findsNothing);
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
          everyDay: true,
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('No days yet'), findsNothing);
        expect(find.text('42 steps'), findsOneWidget);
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

        await pumpInScope(tester, everyDay: true);
        await tester.pumpAndSettle();

        expect(find.text('1,800 kcal eaten'), findsOneWidget);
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

        await pumpInScope(tester, health: health, everyDay: true);
        await tester.pumpAndSettle();

        expect(find.text('1,800 kcal eaten'), findsOneWidget);
        expect(find.textContaining('Something went wrong'), findsNothing);
      });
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
      expect(find.text('1,330 cal'), findsOneWidget);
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
  });
}

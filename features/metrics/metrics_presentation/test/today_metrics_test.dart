import 'dart:async';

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
import 'helpers/golden.dart';

void main() {
  // Thursday 2026-10-22; its seven days run Fri Oct 16 to Thu Oct 22.
  final today = DateTime(2026, 10, 22);
  late FakeMetricsRepository repository;

  setUp(() => repository = FakeMetricsRepository());

  Future<void> pump(
    WidgetTester tester, {
    HealthKitRepository? health,
    DateTime? date,
    VoidCallback? onConnectHealth,
    TodayMetricsEmptyHint emptyHint = TodayMetricsEmptyHint.calAiImport,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          metricsRepositoryProvider.overrideWithValue(repository),
          if (health != null)
            metricsHealthKitRepositoryProvider.overrideWithValue(health),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TodayMetricTiles(
                  date: date ?? today,
                  onConnectHealth: onConnectHealth,
                  emptyHint: emptyHint,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  MetricTile tile(WidgetTester tester, String name) =>
      tester.widget(find.byKey(Key('todayTile_$name')));

  test('todayMetricsDates: the seven days ending on the day', () {
    expect(todayMetricsDates(today), [
      for (var d = 16; d <= 22; d++) DateTime(2026, 10, d),
    ]);
  });

  group('TodayMetricTiles', () {
    testWidgets("reads the seven days ending today; today's value over the "
        "week's sparkline", (tester) async {
      repository.onGetRange = (_, _) => Ok([
        DailyMetric(date: DateTime(2026, 10, 16), caloriesEaten: 1700),
        DailyMetric(date: DateTime(2026, 10, 20), caloriesEaten: 2100),
        DailyMetric(date: today, caloriesEaten: 1840),
      ]);
      // A time of day is normalized away.
      await pump(tester, date: DateTime(2026, 10, 22, 21, 15));

      expect(repository.getRangeCalls, [(DateTime(2026, 10, 16), today)]);
      final eaten = tile(tester, 'eaten');
      expect(eaten.label, 'Eaten');
      expect(eaten.value, '1,840');
      expect(eaten.unit, 'kcal');
      expect(eaten.dailyValues, [1700, null, null, null, 2100, null, 1840]);
    });

    testWidgets('without Health (the Mac) only eaten shows', (tester) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: today, caloriesEaten: 1840)]);
      await pump(tester);

      expect(find.byKey(const Key('todayTile_eaten')), findsOneWidget);
      expect(find.byKey(const Key('todayTile_burned')), findsNothing);
      expect(find.byKey(const Key('todayTile_steps')), findsNothing);
    });

    testWidgets('on the iPhone, burned and steps come from live Health', (
      tester,
    ) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: today, caloriesEaten: 1840)]);
      final health = FakeHealthKitRepository(
        days: [
          HealthDayTotals(
            date: today,
            steps: 8412,
            caloriesBurnedActive: 610,
            caloriesBurnedBasal: 1700,
          ),
          HealthDayTotals(date: DateTime(2026, 10, 21), steps: 5000),
        ],
      );
      await pump(tester, health: health);

      expect(tile(tester, 'burned').value, '2,310');
      expect(tile(tester, 'steps').value, '8,412');
      expect(tile(tester, 'steps').unit, isNull);
      expect(tile(tester, 'steps').dailyValues, [
        null, null, null, null, null, 5000, 8412, //
      ]);
      // The history's 30-day Health window, so the two share a read.
      final window = healthHistoryWindow(today);
      expect(health.dailyTotalsCalls, [(window.start, window.end)]);
    });

    testWidgets("on the iPhone, Health's calories eaten win over an import", (
      tester,
    ) async {
      repository.onGetRange = (_, _) => Ok([
        DailyMetric(date: DateTime(2026, 10, 20), caloriesEaten: 2100),
        DailyMetric(date: today, caloriesEaten: 1840),
      ]);
      final health = FakeHealthKitRepository(
        days: [
          HealthDayTotals(
            date: DateTime(2026, 10, 19),
            caloriesEatenOther: 1500,
          ),
          HealthDayTotals(date: today, caloriesEatenOther: 1620),
        ],
      );
      await pump(tester, health: health);

      final eaten = tile(tester, 'eaten');
      expect(eaten.value, '1,620');
      // The 19th was never imported; the 20th has no Health total.
      expect(eaten.dailyValues, [null, null, null, 1500, 2100, null, 1620]);
    });

    testWidgets('a metric with values this week but none today shows "—"', (
      tester,
    ) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: DateTime(2026, 10, 21), caloriesEaten: 1900)]);
      await pump(tester);

      final eaten = tile(tester, 'eaten');
      expect(eaten.value, '—');
      expect(eaten.unit, isNull);
      expect(eaten.semanticLabel, 'Eaten, nothing today');
    });

    testWidgets('an empty week says so instead of showing tiles', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byType(MetricTile), findsNothing);
      expect(find.byKey(const Key('todayMetricsEmpty')), findsOneWidget);
    });

    testWidgets('a week with only a weight reading shows the weight card, '
        'not "No metrics"', (tester) async {
      await pump(
        tester,
        health: FakeHealthKitRepository(
          days: [HealthDayTotals(date: today, weightKg: 80)],
        ),
      );

      expect(find.byType(MetricTile), findsNothing);
      expect(find.byKey(const Key('todayMetricsEmpty')), findsNothing);
      expect(find.byKey(const Key('todayWeightCard')), findsOneWidget);
    });

    testWidgets('a slow first read shows three tile skeletons and the bar', (
      tester,
    ) async {
      // Real glyphs (the goldens' stand-in for SF), so the tiles measure
      // as they do on a phone, not at flutter_test's placeholder sizes.
      await loadGoldenFonts();
      final pending = Completer<Result<List<DailyMetric>>>();
      repository.onGetRange = (_, _) => pending.future;
      await pump(tester, settle: false);
      final skeleton = find.byKey(const Key('todayMetricsSkeleton'));

      expect(find.byType(SteadyProgressBar), findsNothing);
      await tester.pump(SteadyLoading.delay);
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(skeleton, findsOneWidget);
      expect(
        find.descendant(of: skeleton, matching: find.byType(SteadySkeleton)),
        findsNWidgets(3),
      );
      expect(find.bySemanticsLabel("Loading today's metrics"), findsOneWidget);
      final skeletonHeight = tester.getSize(skeleton).height;

      pending.complete(Ok([DailyMetric(date: today, caloriesEaten: 1840)]));
      await tester.pumpAndSettle();
      expect(tile(tester, 'eaten').value, '1,840');
      expect(skeleton, findsNothing);
      expect(find.byType(SteadyProgressBar), findsNothing);
      // The skeleton's tiles are as tall as the real ones: nothing jumps.
      expect(
        tester.getSize(find.byKey(const Key('todayTile_eaten'))).height,
        skeletonHeight,
      );
    });

    testWidgets('with "Connect Apple Health" to come, the skeleton holds '
        "the pill's place too", (tester) async {
      await loadGoldenFonts();
      final pending = Completer<Result<List<DailyMetric>>>();
      repository.onGetRange = (_, _) => pending.future;
      await pump(tester, settle: false, onConnectHealth: () {});
      final skeleton = find.byKey(const Key('todayMetricsSkeleton'));
      await tester.pump(SteadyLoading.delay);
      expect(
        find.descendant(of: skeleton, matching: find.byType(SteadySkeleton)),
        findsNWidgets(4),
      );
      final skeletonHeight = tester.getSize(skeleton).height;
      final loading = find.byType(SteadyLoading);

      pending.complete(Ok([DailyMetric(date: today, caloriesEaten: 1840)]));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('todayConnectHealth')), findsOneWidget);
      // The tiles and the pill take the skeleton's height: nothing below
      // them moves.
      expect(tester.getSize(loading).height, skeletonHeight);
    });

    testWidgets('a re-read keeps the tiles and shows only the bar', (
      tester,
    ) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: today, caloriesEaten: 1840)]);
      await pump(tester);
      final pending = Completer<Result<List<DailyMetric>>>();
      repository.onGetRange = (_, _) => pending.future;
      ProviderScope.containerOf(
        tester.element(find.byType(TodayMetricTiles)),
      ).invalidate(todayMetricsProvider(today));
      await tester.pump();
      await tester.pump(SteadyLoading.delay);

      expect(tile(tester, 'eaten').value, '1,840');
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsNothing);

      pending.complete(Ok([DailyMetric(date: today, caloriesEaten: 1900)]));
      await tester.pumpAndSettle();
      expect(tile(tester, 'eaten').value, '1,900');
      expect(find.byType(SteadyProgressBar), findsNothing);
    });

    testWidgets('a failed read shows the Failure', (tester) async {
      repository.onGetRange = (_, _) =>
          const Err(PlatformChannelFailure('store down'));
      await pump(tester);

      expect(find.byType(MetricTile), findsNothing);
      expect(
        find.text("Couldn't load today's metrics: store down"),
        findsOneWidget,
      );
    });

    testWidgets('Retry re-reads the week after a failure', (tester) async {
      repository.onGetRange = (_, _) =>
          const Err(PlatformChannelFailure('store down'));
      await pump(tester);
      expect(repository.getRangeCalls, hasLength(1));

      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: today, caloriesEaten: 1840)]);
      await tester.tap(find.byKey(const Key('todayMetricsRetry')));
      await tester.pumpAndSettle();

      expect(repository.getRangeCalls, hasLength(2));
      expect(find.byKey(const Key('todayMetricsError')), findsNothing);
      expect(tile(tester, 'eaten').value, '1,840');
    });

    String emptyText(WidgetTester tester) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(const Key('todayMetricsEmpty')),
            matching: find.byType(Text),
          ),
        )
        .data!;

    testWidgets('the empty card says what its hint says; the import only '
        'for Cal AI', (tester) async {
      await pump(tester);
      expect(
        emptyText(tester),
        'No metrics this week yet. Import a Cal AI PDF to see what you’ve '
        'eaten.',
      );

      for (final hint in TodayMetricsEmptyHint.values) {
        await pump(tester, date: today, emptyHint: hint);
        expect(emptyText(tester), hint.text);
        expect(
          hint.text.contains('PDF'),
          hint == TodayMetricsEmptyHint.calAiImport,
        );
      }
    });

    testWidgets('the empty state has no Retry', (tester) async {
      await pump(tester);

      expect(find.byKey(const Key('todayMetricsRetry')), findsNothing);
    });

    final connect = find.byKey(const Key('todayConnectHealth'));

    testWidgets('no "Connect Apple Health" without the callback', (
      tester,
    ) async {
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: today, caloriesEaten: 1840)]);
      await pump(tester);
      expect(connect, findsNothing);
    });

    testWidgets('with the callback, "Connect Apple Health" sits under the '
        'tiles, or under the empty card, and calls it', (tester) async {
      var taps = 0;
      repository.onGetRange = (_, _) =>
          Ok([DailyMetric(date: today, caloriesEaten: 1840)]);
      await pump(tester, onConnectHealth: () => taps++);
      expect(connect, findsOneWidget);
      expect(find.text('Connect Apple Health'), findsOneWidget);
      expect(
        tester.getTopLeft(connect).dy,
        greaterThan(tester.getBottomLeft(find.byType(MetricTile).first).dy),
      );
      await tester.tap(connect);
      expect(taps, 1);

      repository.onGetRange = (_, _) => const Ok([]);
      await pump(tester, date: DateTime(2026, 10, 21), onConnectHealth: () {});
      expect(find.byKey(const Key('todayMetricsEmpty')), findsOneWidget);
      expect(connect, findsOneWidget);
    });

    testWidgets('a failed read shows Retry, not "Connect Apple Health"', (
      tester,
    ) async {
      repository.onGetRange = (_, _) =>
          const Err(PlatformChannelFailure('store down'));
      await pump(tester, onConnectHealth: () {});
      expect(connect, findsNothing);
    });
  });
}

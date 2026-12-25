import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_domain/testing/in_memory_promise_repository.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';
import 'package:steady/weekly_recap_page.dart';

/// The weekly recap (`/recap`, #455): when it opens, what it shows and where
/// its buttons go, in the real app over made-up data.
void main() {
  final friday = DateTime(2026, 12, 25);
  final lastFriday = DateTime(2026, 12, 18);
  final page = find.byType(WeeklyRecapPage);

  HealthDayTotals day(int d, {int? steps, int? eaten, double? kg}) =>
      HealthDayTotals(
        date: DateTime(2026, 12, d),
        steps: steps,
        caloriesEatenOther: eaten,
        weightKg: kg,
      );

  InMemoryHealthKitRepository health([List<HealthDayTotals>? days]) =>
      InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
        clock: () => DateTime(2026, 12, 25, 10),
        days:
            days ??
            [
              // The week before, and today: in neither average.
              day(17, steps: 99999),
              day(18, steps: 6000, eaten: 2000, kg: 83.5),
              day(19, steps: 8000, eaten: 2200),
              day(25, steps: 100, eaten: 300, kg: 82.7),
            ],
      );

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    HealthKitRepository? healthKit,
    DateTime? now,
    String? promise,
    String location = '/recap',
    double textScale = 1,
    bool checkIns = true,
    DateTime Function()? clock,
    Analytics? analytics,
  }) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.defaultRouteNameTestValue = location;
    addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final container = ProviderContainer(
      overrides: [
        // An override can't be stacked on the list's own.
        for (final override in appProviderOverridesFor(isIOS: false))
          if (analytics == null ||
              !'$override'.startsWith('$analyticsProvider.'))
            override,
        checkInClockProvider.overrideWithValue(
          clock ?? () => now ?? friday.add(const Duration(hours: 10)),
        ),
        if (analytics != null) analyticsProvider.overrideWithValue(analytics),
        if (healthKit != null)
          healthKitRepositoryProvider.overrideWithValue(healthKit),
        if (promise != null) ...[
          promiseSupportAvailableProvider.overrideWithValue(true),
          promiseRepositoryProvider.overrideWithValue(
            InMemoryPromiseRepository([
              WeekPromise(weekStart: lastFriday, text: promise),
            ]),
          ),
        ],
      ],
    );
    addTearDown(container.dispose);
    final store = container.read(dailyMetricRepositoryProvider);
    for (final (d, status) in <(int, LoggingStatus)>[
      if (checkIns) ...[
        (18, LoggingStatus.logged),
        (19, LoggingStatus.partial),
        (20, LoggingStatus.skipped),
      ],
    ]) {
      await store.upsert(DateTime(2026, 12, d), loggingStatus: status);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  String path(ProviderContainer container) =>
      container.read(routerProvider).state.uri.toString();

  group('a cold start at /recap', () {
    for (final (name, now, opens) in [
      ('Thursday', DateTime(2026, 12, 24, 23, 59), false),
      ('Friday', DateTime(2026, 12, 25), true),
      ('Saturday', DateTime(2026, 12, 26, 23, 59), true),
      ('Sunday', DateTime(2026, 12, 27), false),
    ]) {
      testWidgets('on $name ${opens ? 'opens it' : 'goes home'}', (
        tester,
      ) async {
        await pumpApp(tester, healthKit: health(), now: now);
        expect(page, opens ? findsOneWidget : findsNothing);
        expect(find.byType(TodayScreen), opens ? findsNothing : findsOneWidget);
      });
    }

    testWidgets('goes home where there is no Health (the Mac)', (tester) async {
      await pumpApp(tester);
      expect(page, findsNothing);
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets('covers the tab bar, and Back goes to Today', (tester) async {
      final container = await pumpApp(tester, healthKit: health());
      expect(find.byKey(const Key('appTabBar')), findsNothing);

      await tester.tap(find.byKey(const Key('recapBack')));
      await tester.pumpAndSettle();
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(path(container), '/');
    });
  });

  testWidgets('Back returns to the tab it was opened from', (tester) async {
    final container = await pumpApp(
      tester,
      healthKit: health(),
      location: '/week',
    );
    container.read(routerProvider).push<void>('/recap').ignore();
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);

    await tester.tap(find.byKey(const Key('recapBack')));
    await tester.pumpAndSettle();
    expect(find.byType(MetricsHistoryModule), findsOneWidget);
  });

  testWidgets("shows last week's days, promise and averages, and nothing "
      'from this week', (tester) async {
    await pumpApp(tester, healthKit: health(), promise: 'Walk after dinner');

    expect(find.text('Fri, Dec 18 – Thu, Dec 24'), findsOneWidget);
    expect(find.text('LAST WEEK I PROMISED'), findsOneWidget);
    expect(find.text('Walk after dinner'), findsOneWidget);
    expect(find.text('Kept it'), findsOneWidget);
    expect(find.text('Went well'), findsNothing);
    // 6,000 and 8,000; 2,000 and 2,200. Not the 17th, not today.
    expect(find.text('7,000'), findsOneWidget);
    expect(find.text('2,100'), findsOneWidget);
    // No burned energy last week: no tile, never a zero.
    expect(find.text('Avg burned'), findsNothing);
    expect(
      find.text('That was last week. This one matters more.'),
      findsOneWidget,
    );
    expect(find.text('This recap is here through Saturday.'), findsOneWidget);
  });

  testWidgets('with no promise it leaves it out and says "Went well"', (
    tester,
  ) async {
    await pumpApp(tester, healthKit: health());
    expect(find.text('LAST WEEK I PROMISED'), findsNothing);
    expect(find.text('Went well'), findsOneWidget);
    expect(find.text('Kept it'), findsNothing);
  });

  testWidgets("a tile opens that metric on the recap's week, on its average", (
    tester,
  ) async {
    await pumpApp(tester, healthKit: health());
    await tester.tap(find.byKey(const Key('recapAverage_steps')));
    await tester.pumpAndSettle();

    final module = tester.widget<MetricDetailModule>(
      find.byType(MetricDetailModule),
    );
    expect(module.metric, MetricKind.steps);
    expect(module.initialDay, lastFriday);
    expect(module.pickInitialDay, isFalse);
    expect(find.text('Dec 18 – 24'), findsOneWidget);
    // The average, not Friday's 6,000.
    expect(find.text('7,000'), findsWidgets);

    await tester.tap(find.byKey(const Key('metricDetailBack')));
    await tester.pumpAndSettle();
    expect(page, findsOneWidget);
  });

  group('weight', () {
    testWidgets('Friday to Friday, with the change', (tester) async {
      await pumpApp(tester, healthKit: health());
      expect(find.text('Last Friday'), findsOneWidget);
      expect(find.text('Fri, Dec 18'), findsOneWidget);
      expect(find.text('This Friday'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('−0.8 kg'), findsOneWidget);
      expect(find.byKey(const Key('recapLogWeight')), findsNothing);
    });

    testWidgets('missed Fridays use the closest and the latest, and logging '
        "today's updates the page", (tester) async {
      final store = health([day(19, steps: 8000, kg: 83.4), day(23, kg: 82.9)]);
      await pumpApp(tester, healthKit: store);
      expect(find.text('Closest to last Friday'), findsOneWidget);
      expect(find.text('Sat, Dec 19'), findsOneWidget);
      expect(find.text('Last weigh-in'), findsOneWidget);
      expect(find.text('Wed, Dec 23'), findsOneWidget);
      expect(find.text('−0.5 kg'), findsOneWidget);

      await tester.tap(find.byKey(const Key('recapLogWeight')));
      await tester.pumpAndSettle();
      expect(find.byType(LogWeightModule), findsOneWidget);
      // As if it had been saved: the reading is in Health, and the screen's
      // own save re-reads it (log_weight_test.dart covers the save).
      store.days[friday] = day(25, kg: 82.5);
      ProviderScope.containerOf(tester.element(find.byType(LogWeightModule)))
          .invalidate(healthDayTotalsProvider);
      tester.widget<LogWeightModule>(find.byType(LogWeightModule)).onSaved();
      await tester.pumpAndSettle();

      expect(page, findsOneWidget);
      expect(find.text('This Friday'), findsOneWidget);
      expect(find.text('−0.9 kg'), findsOneWidget);
      expect(find.byKey(const Key('recapLogWeight')), findsNothing);
    });

    testWidgets('no weigh-ins, no card', (tester) async {
      await pumpApp(tester, healthKit: health([day(19, steps: 8000)]));
      expect(find.byKey(const Key('recapWeightCard')), findsNothing);
      expect(find.byKey(const Key('recapAverage_steps')), findsOneWidget);
    });
  });

  testWidgets('a failed Health read still shows the stack', (tester) async {
    // Before Health's sheet was shown every read fails.
    await pumpApp(tester, healthKit: InMemoryHealthKitRepository());
    expect(find.byKey(const Key('checkInCairn')), findsOneWidget);
    expect(find.byKey(const Key('recapWeightCard')), findsNothing);
    expect(find.byType(RecapAverageTiles), findsNothing);
  });

  testWidgets('fits at large text sizes, and is read out in full', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(
      tester,
      healthKit: health([day(19, steps: 8000, kg: 83.4), day(23, kg: 82.9)]),
      promise: 'Walk after dinner',
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(
      find.bySemanticsLabel(
        'Average steps, 8,000 steps a day over 1 day. Opens that week.',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('Last week I promised\nWalk after dinner')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  group('the pill', () {
    final pill = find.byKey(const Key('weeklyRecapPill'));

    for (final (tab, location) in [('Today', '/'), ('Week', '/week')]) {
      for (final (name, now, shows) in [
        ('Thursday', DateTime(2026, 12, 24, 23, 59), false),
        ('Friday', DateTime(2026, 12, 25), true),
        ('Saturday', DateTime(2026, 12, 26, 23, 59), true),
        ('Sunday', DateTime(2026, 12, 27), false),
      ]) {
        testWidgets('$tab on $name: ${shows ? 'shown' : 'not shown'}', (
          tester,
        ) async {
          await pumpApp(
            tester,
            healthKit: health(),
            now: now,
            location: location,
          );
          expect(pill, shows ? findsOneWidget : findsNothing);
        });
      }

      testWidgets('$tab: opens the recap, says which tab, and Back returns', (
        tester,
      ) async {
        final analytics = RecordingAnalytics();
        await pumpApp(
          tester,
          healthKit: health(),
          location: location,
          analytics: analytics,
        );
        expect(find.text('Dec 18 – 24'), findsOneWidget);
        expect(tester.getSize(pill).height, greaterThanOrEqualTo(44));

        await tester.tap(pill);
        await tester.pumpAndSettle();
        expect(page, findsOneWidget);
        expect(
          analytics.events,
          contains(
            AnalyticsEvent.buttonTapped(
              tab == 'Today'
                  ? AnalyticsButton.recapFromToday
                  : AnalyticsButton.recapFromWeek,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('recapBack')));
        await tester.pumpAndSettle();
        expect(pill, findsOneWidget);
      });
    }

    testWidgets('sits between the cairn and Share, which stay put', (
      tester,
    ) async {
      await pumpApp(tester, healthKit: health(), location: '/');
      final top = tester.getRect(pill).top;
      expect(
        top,
        greaterThan(
          tester.getRect(find.byKey(const Key('checkInCairn'))).bottom,
        ),
      );
      expect(
        tester.getRect(pill).bottom,
        lessThan(
          tester.getRect(find.byKey(const Key('cairnWeekShareButton'))).top,
        ),
      );
    });

    testWidgets('the dates sit at the right, and it fits at large text', (
      tester,
    ) async {
      // The test font's letters are an em wide: at 0.8 they fit in one line,
      // as the real font does at 1.
      await pumpApp(
        tester,
        healthKit: health(),
        location: '/week',
        textScale: 0.8,
      );
      final gap =
          tester.getRect(pill).right -
          tester.getRect(find.text('Dec 18 – 24')).right;
      expect(gap, lessThan(60));

      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(pill).height, greaterThan(52));
    });

    testWidgets('nothing last week, no pill', (tester) async {
      await pumpApp(
        tester,
        healthKit: health([day(25, steps: 100)]),
        location: '/',
        checkIns: false,
      );
      expect(pill, findsNothing);
    });

    testWidgets('goes at midnight on Saturday with the app open', (
      tester,
    ) async {
      var now = DateTime(2026, 12, 26, 23, 59);
      final container = await pumpApp(
        tester,
        healthKit: health(),
        location: '/',
        clock: () => now,
      );
      expect(pill, findsOneWidget);

      now = DateTime(2026, 12, 27);
      container.read(checkInTodayProvider.notifier).refreshToday();
      await tester.pumpAndSettle();
      expect(pill, findsNothing);
    });

    testWidgets('VoiceOver reads one button with the dates', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester, healthKit: health(), location: '/');
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Weekly recap, Fri, Dec 18 – Thu, Dec 24'),
        ),
        isSemantics(isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });
  });
}

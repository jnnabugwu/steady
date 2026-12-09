// The two cards the app's Today screen composes on their own, outside
// CheckInModule: CheckInCard and CairnWeekCard.
import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';

import 'helpers/fake_check_in_repository.dart';
import 'helpers/fake_metrics_repository.dart';

void main() {
  // Thursday 2026-10-22, the artboard's day; its week starts Fri Oct 16.
  final today = DateTime(2026, 10, 22);
  late FakeCheckInRepository repository;
  late FakeMetricsRepository metrics;

  setUp(() {
    repository = FakeCheckInRepository();
    metrics = FakeMetricsRepository(
      onGetRange: (_, _) => Ok([
        for (final (i, s) in [
          LoggingStatus.logged,
          LoggingStatus.partial,
          LoggingStatus.skipped,
          LoggingStatus.logged,
          LoggingStatus.partial,
          LoggingStatus.logged,
        ].indexed)
          DailyMetric(date: DateTime(2026, 10, 16 + i), loggingStatus: s),
      ]),
    );
  });

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget child, {
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(repository),
          weekMetricsRepositoryProvider.overrideWithValue(metrics),
          checkInClockProvider.overrideWithValue(
            () => DateTime(2026, 10, 22, 21),
          ),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [child],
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
    return ProviderScope.containerOf(tester.element(find.byWidget(child)));
  }

  String title(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('checkInTitle'))).data!;

  StatusOptionTile tile(WidgetTester tester, CheckInStatus status) =>
      tester.widget(find.byKey(Key('checkInButton_${status.name}')));

  CairnWeek cairn(WidgetTester tester) =>
      tester.widget(find.byKey(const Key('checkInCairn')));

  group('CheckInCard', () {
    testWidgets("today: Tonight's check-in, then Added to this week's stack", (
      tester,
    ) async {
      var completed = 0;
      await pump(
        tester,
        CheckInCard(
          // Any time of day: the card normalizes to midnight.
          date: DateTime(2026, 10, 22, 7, 30),
          onCheckInCompleted: () => completed++,
        ),
      );

      expect(find.text("TONIGHT'S CHECK-IN"), findsOneWidget);
      expect(title(tester), 'How did tracking go today?');
      expect(find.byType(StatusOptionTile), findsNWidgets(3));

      await tester.tap(find.byKey(const Key('checkInButton_logged')));
      await tester.pumpAndSettle();

      expect(repository.logCheckInCalls, [(today, CheckInStatus.logged)]);
      expect(tile(tester, CheckInStatus.logged).selected, isTrue);
      expect(title(tester), 'Added to this week’s stack');
      expect(completed, 1);
    });

    testWidgets('works without an onCheckInCompleted callback', (tester) async {
      await pump(tester, CheckInCard(date: today));

      await tester.tap(find.byKey(const Key('checkInButton_skipped')));
      await tester.pumpAndSettle();

      expect(repository.logCheckInCalls, [(today, CheckInStatus.skipped)]);
      expect(title(tester), 'Added to this week’s stack');
    });

    testWidgets('a failed log shows the Failure and does not complete', (
      tester,
    ) async {
      var completed = 0;
      repository.onLogCheckIn = (_, _) =>
          const Err(UnknownFailure('write failed'));
      await pump(
        tester,
        CheckInCard(date: today, onCheckInCompleted: () => completed++),
      );

      await tester.tap(find.byKey(const Key('checkInButton_partial')));
      await tester.pumpAndSettle();

      expect(find.text('Something went wrong: write failed'), findsOneWidget);
      expect(completed, 0);
    });

    testWidgets('a slow first read shows the card skeleton and the bar', (
      tester,
    ) async {
      final pending = Completer<Result<CheckInStatus?>>();
      repository.onGetStatus = (_) => pending.future;
      await pump(tester, CheckInCard(date: today), settle: false);
      final card = find.byType(CheckInCard);
      final height = tester.getSize(card).height;

      expect(find.byType(SteadyProgressBar), findsNothing);
      await tester.pump(SteadyLoading.delay);
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.bySemanticsLabel('Loading your check-in'), findsOneWidget);
      expect(find.byKey(const Key('checkInCardSkeleton')), findsOneWidget);
      expect(find.byKey(const Key('checkInButton_logged')), findsNothing);

      pending.complete(const Ok(CheckInStatus.partial));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('checkInCardSkeleton')), findsNothing);
      expect(tile(tester, CheckInStatus.partial).selected, isTrue);
      // The skeleton held the card's height: nothing jumped.
      expect(tester.getSize(card).height, height);
    });

    testWidgets('a save after a failed first read reads as saving', (
      tester,
    ) async {
      repository.onGetStatus = (_) => const Err(UnknownFailure('read failed'));
      final pending = Completer<Result<Unit>>();
      repository.onLogCheckIn = (_, _) => pending.future;
      await pump(tester, CheckInCard(date: today));
      expect(find.text('Something went wrong: read failed'), findsOneWidget);

      await tester.tap(find.byKey(const Key('checkInButton_logged')));
      await tester.pump();
      await tester.pump(SteadyLoading.delay);
      expect(find.bySemanticsLabel('Saving your check-in'), findsOneWidget);
      expect(find.byKey(const Key('checkInCardSkeleton')), findsNothing);

      pending.complete(const Ok(unit));
      await tester.pumpAndSettle();
    });

    testWidgets('another day names the day', (tester) async {
      await pump(tester, CheckInCard(date: DateTime(2026, 10, 20)));

      expect(find.text('CHECK-IN · TUE, OCT 20'), findsOneWidget);
      expect(title(tester), 'How did tracking go on Tuesday?');
    });
  });

  group('CairnWeekCard', () {
    testWidgets('stacks the week with its headline and legend', (tester) async {
      await pump(tester, CairnWeekCard(date: today));

      expect(metrics.getRangeCalls, [
        (DateTime(2026, 10, 16), DateTime(2026, 10, 22)),
      ]);
      expect(find.text('THIS WEEK · FRI–THU'), findsOneWidget);
      expect(find.text('5 of 6 days logged'), findsOneWidget);
      expect(find.byType(CairnLegend), findsOneWidget);
      final days = cairn(tester).days;
      expect(
        [for (final d in days) d.isToday],
        [
          false, false, false, false, false, false, true, //
        ],
      );
      expect(days.last.status, isNull);
    });

    testWidgets('calories eaten sit beside the stones; a live value wins', (
      tester,
    ) async {
      metrics.onGetRange = (_, _) => Ok([
        DailyMetric(
          date: DateTime(2026, 10, 16),
          loggingStatus: LoggingStatus.logged,
          caloriesEaten: 1840,
        ),
        DailyMetric(
          date: DateTime(2026, 10, 17),
          loggingStatus: LoggingStatus.partial,
          caloriesEaten: 2310,
        ),
      ]);
      await pump(
        tester,
        CairnWeekCard(
          date: today,
          liveCaloriesEaten: {
            // Wins over the import's 2,310.
            DateTime(2026, 10, 17): 2050,
            // A day logged in Cal AI, never imported.
            DateTime(2026, 10, 19): 1760,
          },
        ),
      );

      expect(cairn(tester).days.map((d) => d.caloriesEaten), [
        1840, 2050, null, 1760, null, null, null, //
      ]);
      expect(find.text('2,050'), findsOneWidget);
      expect(find.text('2,310'), findsNothing);
      expect(find.byKey(const Key('cairnLegend_eaten')), findsOneWidget);
    });

    testWidgets('food logged in Steady adds to the live or stored value '
        '(#199)', (tester) async {
      metrics.onGetRange = (_, _) => Ok([
        DailyMetric(
          date: DateTime(2026, 10, 16),
          loggingStatus: LoggingStatus.logged,
          caloriesEaten: 1800,
        ),
        DailyMetric(
          date: DateTime(2026, 10, 17),
          loggingStatus: LoggingStatus.partial,
          caloriesEaten: 2310,
        ),
      ]);
      await pump(
        tester,
        CairnWeekCard(
          date: today,
          liveCaloriesEaten: {DateTime(2026, 10, 17): 2050},
          addedCaloriesEaten: {
            // A PDF import (1,800) plus a snack in Steady: not just 200.
            DateTime(2026, 10, 16): 200,
            // Cal AI in Health (2,050, over the import) plus a snack.
            DateTime(2026, 10, 17): 150,
            // Only food logged in Steady.
            DateTime(2026, 10, 18): 1430,
          },
        ),
      );

      expect(cairn(tester).days.map((d) => d.caloriesEaten), [
        2000, 2200, 1430, null, null, null, null, //
      ]);
    });

    testWidgets('a slow first read shows the skeleton and the bar', (
      tester,
    ) async {
      final pending = Completer<Result<List<DailyMetric>>>();
      metrics.onGetRange = (_, _) => pending.future;
      await pump(tester, CairnWeekCard(date: today), settle: false);
      final card = find.byType(CairnWeekCard);
      final height = tester.getSize(card).height;

      // Nothing for the first 300 ms; then the skeleton and the bar.
      expect(find.byType(SteadyProgressBar), findsNothing);
      await tester.pump(SteadyLoading.delay);
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsWidgets);
      expect(find.bySemanticsLabel('Loading your week'), findsOneWidget);
      expect(find.byKey(const Key('checkInCairn')), findsNothing);

      pending.complete(
        Ok([DailyMetric(date: today, loggingStatus: LoggingStatus.logged)]),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('checkInCairn')), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsNothing);
      expect(find.byType(SteadyProgressBar), findsNothing);
      // The skeleton held the cairn's height: nothing jumped.
      expect(tester.getSize(card).height, height);
    });

    testWidgets('with live calories this week, the skeleton leaves room '
        "for the cairn's calories column", (tester) async {
      final pending = Completer<Result<List<DailyMetric>>>();
      metrics.onGetRange = (_, _) => pending.future;
      await pump(
        tester,
        CairnWeekCard(date: today, liveCaloriesEaten: {today: 1800}),
        settle: false,
      );
      await tester.pump(SteadyLoading.delay);
      final skeletonEdge = tester
          .getTopLeft(find.byType(SteadySkeleton).last)
          .dx;

      pending.complete(
        Ok([DailyMetric(date: today, loggingStatus: LoggingStatus.logged)]),
      );
      await tester.pumpAndSettle();
      // The headline starts where the skeleton's text lines did.
      expect(
        tester.getTopLeft(find.byKey(const Key('weekHeadline'))).dx,
        skeletonEdge,
      );
    });

    testWidgets('a re-read keeps the cairn and shows only the bar', (
      tester,
    ) async {
      final container = await pump(tester, CairnWeekCard(date: today));
      expect(find.byKey(const Key('checkInCairn')), findsOneWidget);

      final pending = Completer<Result<List<DailyMetric>>>();
      metrics.onGetRange = (_, _) => pending.future;
      container.invalidate(weekCardControllerProvider(weekCardStart(today)));
      await tester.pump();
      await tester.pump(SteadyLoading.delay);

      expect(find.byKey(const Key('checkInCairn')), findsOneWidget);
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsNothing);

      pending.complete(const Ok([]));
      await tester.pumpAndSettle();
      expect(find.byType(SteadyProgressBar), findsNothing);
    });

    testWidgets('a failed week read shows the Failure', (tester) async {
      metrics.onGetRange = (_, _) =>
          const Err(PlatformChannelFailure('store down'));
      await pump(tester, CairnWeekCard(date: today));

      expect(find.text("Couldn't load this week: store down"), findsOneWidget);
      expect(find.byKey(const Key('checkInCairn')), findsNothing);
    });

    testWidgets('no Share button without onShare', (tester) async {
      await pump(tester, CairnWeekCard(date: today));
      expect(find.byKey(const Key('cairnWeekShareButton')), findsNothing);
    });

    testWidgets('with onShare, Share shows once the week loads and reports '
        'the tap', (tester) async {
      var shares = 0;
      await pump(tester, CairnWeekCard(date: today, onShare: () => shares++));

      await tester.tap(find.byKey(const Key('cairnWeekShareButton')));
      expect(shares, 1);
    });

    testWidgets('a failed week read offers no Share', (tester) async {
      metrics.onGetRange = (_, _) =>
          const Err(PlatformChannelFailure('store down'));
      await pump(tester, CairnWeekCard(date: today, onShare: () {}));
      expect(find.byKey(const Key('cairnWeekShareButton')), findsNothing);
    });

    testWidgets('CairnWeekSummary leaves calories out when asked', (
      tester,
    ) async {
      final data = WeekCardData.fromMetrics(weekCardStart(today), [
        DailyMetric(
          date: DateTime(2026, 10, 16),
          loggingStatus: LoggingStatus.logged,
          caloriesEaten: 1888,
        ),
      ]);
      await pump(
        tester,
        CairnWeekSummary(data: data, today: today, showCalories: false),
      );
      expect(cairn(tester).days.every((d) => d.caloriesEaten == null), isTrue);

      await pump(tester, CairnWeekSummary(data: data, today: today));
      expect(cairn(tester).days.first.caloriesEaten, 1888);
    });

    testWidgets('a log on a CheckInCard lands on its stack, and the week '
        're-reads', (tester) async {
      await pump(
        tester,
        Column(
          children: [
            CheckInCard(date: today),
            CairnWeekCard(date: today),
          ],
        ),
      );
      expect(metrics.getRangeCalls, hasLength(1));

      await tester.tap(find.byKey(const Key('checkInButton_logged')));
      await tester.pumpAndSettle();

      expect(cairn(tester).days.last.status, LoggingStatus.logged);
      expect(find.text('6 of 7 days logged'), findsOneWidget);
      expect(metrics.getRangeCalls, hasLength(2));
    });
  });

  group('checkInTodayProvider', () {
    late DateTime now;
    late ProviderContainer container;

    setUp(() {
      now = DateTime(2026, 10, 22, 21);
      container = ProviderContainer.test(
        overrides: [checkInClockProvider.overrideWithValue(() => now)],
      );
    });

    test("is the clock's local midnight", () {
      expect(container.read(checkInTodayProvider), today);
    });

    test('reads a UTC clock as the local calendar date', () {
      final local = DateTime(2026, 10, 22, 23, 30);
      now = local.toUtc();
      final utcContainer = ProviderContainer.test(
        overrides: [checkInClockProvider.overrideWithValue(() => now)],
      );

      expect(utcContainer.read(checkInTodayProvider), today);
      expect(
        utcContainer.read(checkInTodayProvider.notifier).untilNextMidnight(),
        const Duration(minutes: 30),
      );
    });

    test('untilNextMidnight counts to the next local midnight', () {
      expect(
        container.read(checkInTodayProvider.notifier).untilNextMidnight(),
        const Duration(hours: 3),
      );
    });

    test('refreshToday moves to the new day only once the date changes', () {
      final changes = <DateTime>[];
      container.listen(checkInTodayProvider, (_, next) => changes.add(next));
      final notifier = container.read(checkInTodayProvider.notifier);

      now = DateTime(2026, 10, 22, 23, 59);
      notifier.refreshToday();
      expect(container.read(checkInTodayProvider), today);

      now = DateTime(2026, 10, 23, 0, 0, 1);
      notifier.refreshToday();
      expect(container.read(checkInTodayProvider), DateTime(2026, 10, 23));
      expect(changes, [DateTime(2026, 10, 23)]);
    });

    testWidgets('the cards follow the day across midnight', (tester) async {
      final container = ProviderContainer.test(
        overrides: [
          checkInClockProvider.overrideWithValue(() => now),
          checkInRepositoryProvider.overrideWithValue(repository),
          weekMetricsRepositoryProvider.overrideWithValue(metrics),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: ShadcnApp(
            theme: steadyTheme,
            home: Consumer(
              builder: (context, ref, _) {
                final day = ref.watch(checkInTodayProvider);
                return Column(
                  children: [
                    CheckInCard(date: day),
                    CairnWeekCard(date: day),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("TONIGHT'S CHECK-IN"), findsOneWidget);
      expect(cairn(tester).days.last.isToday, isTrue);

      // Past midnight into Friday: a new Friday-Thursday week starts.
      now = DateTime(2026, 10, 23, 0, 0, 1);
      container.read(checkInTodayProvider.notifier).refreshToday();
      await tester.pumpAndSettle();

      expect(find.text("TONIGHT'S CHECK-IN"), findsOneWidget);
      expect(repository.getStatusCalls.last, DateTime(2026, 10, 23));
      expect(metrics.getRangeCalls.last, (
        DateTime(2026, 10, 23),
        DateTime(2026, 10, 29),
      ));
      expect(cairn(tester).days.first.isToday, isTrue);
    });
  });
}

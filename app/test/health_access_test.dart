import 'dart:async';

import 'package:daily_metrics_data/daily_metrics_data.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/apple_health_card.dart';
import 'package:steady/cal_ai_health_card.dart';
import 'package:steady/health_access.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// The Apple Health wiring (#75): bound on iOS only, read live and **never
/// written** to the shared, iCloud-synced store (App Store 5.1.3(ii)), and
/// the Settings card on both platforms.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(today.year, today.month, today.day - 1);
  final window = healthHistoryWindow(now);

  group('binding', () {
    test('iOS binds the steady/healthkit channel', () {
      final container = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: true),
      );
      expect(
        container.read(healthKitRepositoryProvider),
        isA<MethodChannelHealthKitRepository>(),
      );
    });

    test('macOS leaves Health unbound', () {
      final container = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: false),
      );
      expect(container.read(healthKitRepositoryProvider), isNull);
    });

    test('appProviderOverrides follows the host platform (not iOS here)', () {
      final container = ProviderContainer.test(overrides: appProviderOverrides);
      expect(container.read(healthKitRepositoryProvider), isNull);
    });
  });

  group('HealthAccessController', () {
    late InMemoryHealthKitRepository health;
    late ProviderContainer container;

    setUp(() {
      health = InMemoryHealthKitRepository(
        days: [HealthDayTotals(date: yesterday, steps: 8123)],
      );
      container = ProviderContainer.test(
        overrides: [
          // The real wiring, with Health bound to a fake (the iOS binding
          // is the channel, tested above).
          ...appProviderOverridesFor(isIOS: false),
          healthKitRepositoryProvider.overrideWithValue(health),
        ],
      );
    });

    Future<void> refresh() => container
        .read(healthAccessControllerProvider.notifier)
        .refreshHealthData();

    Future<void> request() => container
        .read(healthAccessControllerProvider.notifier)
        .requestHealthAccess();

    // These rely on the fake's reading of HealthKit: `notDetermined` until
    // the sheet is shown, `requested` after, whatever was chosen. That's
    // what `getRequestStatusForAuthorization` documents (shouldRequest /
    // unnecessary), but it's our assumption here, not HealthKit itself.

    test('a refresh never asks, and reads nothing before the sheet', () async {
      final totals = healthDayTotalsProvider(window.start, window.end);
      container.listen(totals, (_, _) {});
      await container.read(totals.future);
      final before = health.dailyTotalsCalls;

      await refresh();
      await refresh();

      expect(health.requestAuthorizationCalls, 0);
      expect(health.dailyTotalsCalls, before);
      expect(
        container.read(healthAccessControllerProvider).value,
        HealthAuthorizationStatus.notDetermined,
      );
    });

    test('a request asks once, then refreshes', () async {
      await request();
      await request();

      expect(health.requestAuthorizationCalls, 1);
      expect(
        container.read(healthAccessControllerProvider).value,
        HealthAuthorizationStatus.requested,
      );
    });

    test('overlapping requests join the running one', () async {
      await Future.wait([request(), request()]);
      expect(health.requestAuthorizationCalls, 1);
    });

    test('a request during a refresh still asks; a refresh during a '
        'request joins it', () async {
      final refreshing = refresh();
      final requesting = request();
      final joined = refresh();
      await Future.wait([refreshing, requesting, joined]);

      expect(health.requestAuthorizationCalls, 1);
      expect(
        container.read(healthAccessControllerProvider).value,
        HealthAuthorizationStatus.requested,
      );
    });

    test('never asks again once the sheet was shown', () async {
      health.status = HealthAuthorizationStatus.requested;
      await request();
      await refresh();
      expect(health.requestAuthorizationCalls, 0);
    });

    test('a refresh makes the live Health read read Health again', () async {
      health.status = HealthAuthorizationStatus.requested;
      final totals = healthDayTotalsProvider(window.start, window.end);
      container.listen(totals, (_, _) {});
      expect((await container.read(totals.future))[yesterday]?.steps, 8123);
      final before = health.dailyTotalsCalls;

      health.days[yesterday] = HealthDayTotals(date: yesterday, steps: 9000);
      await refresh();

      expect((await container.read(totals.future))[yesterday]?.steps, 9000);
      expect(health.dailyTotalsCalls, before + 1);
    });

    test('granting access reads the workouts again (#294)', () async {
      final container = ProviderContainer.test(
        overrides: [
          ...appProviderOverridesFor(isIOS: false),
          healthKitRepositoryProvider.overrideWithValue(health),
          workoutsSupportAvailableProvider.overrideWithValue(true),
        ],
      );
      final read = recordedWorkoutsProvider(today, today);
      container.listen(read, (_, _) {});
      // Read before the sheet: nothing yet.
      expect((await container.read(read.future)).workouts, isEmpty);

      health.workouts.add(
        HealthWorkout(
          activityType: 'tennis',
          start: today.add(const Duration(hours: 8)),
          end: today.add(const Duration(hours: 9)),
          durationSeconds: 3600,
        ),
      );
      await container
          .read(healthAccessControllerProvider.notifier)
          .requestHealthAccess();

      expect((await container.read(read.future)).workouts, hasLength(1));
    });

    test('unavailable Health reads nothing', () async {
      health.status = HealthAuthorizationStatus.unavailable;
      // A screen showing Health is listening, so a read would happen if the
      // refresh invalidated it.
      final totals = healthDayTotalsProvider(window.start, window.end);
      container.listen(totals, (_, _) {});
      await container.read(totals.future);
      final before = health.dailyTotalsCalls;

      await refresh();
      await container.read(totals.future);

      expect(health.dailyTotalsCalls, before);
      expect(
        container.read(healthAccessControllerProvider).value,
        HealthAuthorizationStatus.unavailable,
      );
    });

    test(
      'a failure becomes AsyncError with the Failure, not a throw',
      () async {
        health.failure = const PlatformChannelFailure(
          'locked',
          code: 'queryFailed',
        );
        await refresh();
        expect(
          container.read(healthAccessControllerProvider).error,
          const PlatformChannelFailure('locked', code: 'queryFailed'),
        );
      },
    );
  });

  group('requestFoodWriteAccess (#199)', () {
    late InMemoryHealthKitRepository health;
    late ProviderContainer container;

    setUp(() {
      health = InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
      );
      container = ProviderContainer.test(
        overrides: [
          ...appProviderOverridesFor(isIOS: false),
          healthKitRepositoryProvider.overrideWithValue(health),
        ],
      );
    });

    Future<Result<HealthWriteStatus>> request() => container
        .read(healthAccessControllerProvider.notifier)
        .requestFoodWriteAccess();

    Future<HealthWriteStatus> ask() async => switch (await request()) {
      Ok(:final value) => value,
      Err(:final failure) => fail('Expected Ok, got $failure'),
    };

    // Relies on the fake's reading of HealthKit's write status: one answer
    // for all four food types. The real channel combines four
    // `authorizationStatus(for:)` answers (see HealthKitChannel.swift).

    test('asks once, on the first call, and returns the answer', () async {
      expect(await ask(), HealthWriteStatus.allowed);
      expect(await ask(), HealthWriteStatus.allowed);
      expect(health.requestFoodWriteAccessCalls, 1);
    });

    test('a "no" stays denied: asking again shows no sheet', () async {
      health.allowFoodWriteWhenAsked = false;
      expect(await ask(), HealthWriteStatus.denied);
      health.allowFoodWriteWhenAsked = true;
      expect(await ask(), HealthWriteStatus.denied);
      // Asked again, since `denied` may come before the sheet (iOS 27);
      // an answered sheet returns at once.
      expect(health.requestFoodWriteAccessCalls, 2);
    });

    test('iOS 27: denied before the sheet was ever shown still asks, and '
        'the answer counts', () async {
      health
        ..foodWritePermission = HealthWriteStatus.denied
        ..foodWriteSheetAnswered = false;
      expect(await ask(), HealthWriteStatus.allowed);
      expect(health.requestFoodWriteAccessCalls, 1);
    });

    test('once allowed it never asks', () async {
      health
        ..foodWritePermission = HealthWriteStatus.allowed
        ..foodWriteSheetAnswered = true;
      expect(await ask(), HealthWriteStatus.allowed);
      expect(health.requestFoodWriteAccessCalls, 0);
    });

    test('overlapping calls join the running one', () async {
      await Future.wait([ask(), ask()]);
      expect(health.requestFoodWriteAccessCalls, 1);
    });

    test('asking writes nothing, and never asks to read the rest', () async {
      await ask();
      expect(health.saveFoodEntriesCalls, isEmpty);
      expect(health.foodEntries, isEmpty);
      expect(health.savedWeights, isEmpty);
      expect(health.requestAuthorizationCalls, 0);
    });

    test('a failure comes back as an Err, not a throw', () async {
      health.failure = const PlatformChannelFailure('locked', code: 'x');
      expect(await request(), isA<Err<HealthWriteStatus>>());
    });

    test('without Health bound (macOS) it is unavailable', () async {
      final mac = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: false),
      );
      final result = await mac
          .read(healthAccessControllerProvider.notifier)
          .requestFoodWriteAccess();
      expect(
        (result as Ok<HealthWriteStatus>).value,
        HealthWriteStatus.unavailable,
      );
    });
  });

  test(
    'without Health bound (macOS), refreshHealthData does nothing',
    () async {
      final container = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: false),
      );
      await container
          .read(healthAccessControllerProvider.notifier)
          .refreshHealthData();
      expect(
        await container.read(healthAccessControllerProvider.future),
        HealthAuthorizationStatus.unavailable,
      );
      expect(
        await container.read(
          healthDayTotalsProvider(window.start, window.end).future,
        ),
        isEmpty,
      );
    },
  );

  group('requestWorkoutAccess (#290)', () {
    late InMemoryHealthKitRepository health;
    late ProviderContainer container;

    setUp(() {
      // Allowed the other types before workouts were read.
      health = InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
      );
      container = ProviderContainer.test(
        overrides: [
          ...appProviderOverridesFor(isIOS: false),
          healthKitRepositoryProvider.overrideWithValue(health),
        ],
      );
    });

    Future<Result<Unit>> ask() => container
        .read(healthAccessControllerProvider.notifier)
        .requestWorkoutAccess();

    test(
      'asks for workouts alone, without the read sheet or any write',
      () async {
        expect(await ask(), isA<Ok<Unit>>());
        expect(health.requestWorkoutAccessCalls, 1);
        expect(health.requestAuthorizationCalls, 0);
        expect(health.requestFoodWriteAccessCalls, 0);
        expect(health.requestWeightWriteAccessCalls, 0);
        expect(health.saveFoodEntriesCalls, isEmpty);
        expect(health.savedWeights, isEmpty);
      },
    );

    test('overlapping calls join the running one', () async {
      await Future.wait([ask(), ask()]);
      expect(health.requestWorkoutAccessCalls, 1);
    });

    test('a failure comes back as an Err', () async {
      health.failure = const UnknownFailure('boom');
      expect(await ask(), isA<Err<Unit>>());
    });

    test('where Health is not bound it is a no-op Ok', () async {
      final mac = ProviderContainer.test(
        overrides: appProviderOverridesFor(isIOS: false),
      );
      final result = await mac
          .read(healthAccessControllerProvider.notifier)
          .requestWorkoutAccess();
      expect(result, isA<Ok<Unit>>());
    });
  });

  group('no Health code path writes the shared store (5.1.3(ii))', () {
    late _WriteForbiddenDailyMetricRepository store;
    late InMemoryHealthKitRepository health;

    setUp(() async {
      // A PDF-imported day, written before the spy starts watching.
      final inner = InMemoryDailyMetricRepository();
      await inner.upsert(yesterday, caloriesEaten: 1850);
      store = _WriteForbiddenDailyMetricRepository(inner);
      health = InMemoryHealthKitRepository(
        days: [
          HealthDayTotals(
            date: yesterday,
            steps: 8123,
            caloriesBurnedActive: 412,
            caloriesBurnedBasal: 1650,
          ),
          // A day with steps but no PDF import.
          HealthDayTotals(date: today, steps: 4000),
        ],
      );
    });

    List<Override> overrides() => [
      ...appProviderOverridesFor(isIOS: false),
      healthKitRepositoryProvider.overrideWithValue(health),
      dailyMetricRepositoryProvider.overrideWithValue(store),
    ];

    testWidgets('launch and resume never ask before the sheet has been '
        'shown, and Settings "Connect Apple Health" does', (tester) async {
      tester.platformDispatcher.defaultRouteNameTestValue = '/week';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        ProviderScope(overrides: overrides(), child: const SteadyApp()),
      );
      await tester.pumpAndSettle();

      // Launch: not asked. (What HealthKit returns before its sheet isn't
      // modelled by the fake, so the history's values aren't checked here.)
      // Nor is writing food asked, or anything written (#199).
      expect(health.requestAuthorizationCalls, 0);
      expect(health.status, HealthAuthorizationStatus.notDetermined);
      expect(health.requestFoodWriteAccessCalls, 0);
      expect(health.requestWeightWriteAccessCalls, 0);

      // Resume, twice: still not asked.
      for (var i = 0; i < 2; i++) {
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
      }
      expect(health.requestAuthorizationCalls, 0);

      // Settings: "Connect Apple Health" asks, once.
      await tester.tap(find.byKey(const Key('openSettingsButton')));
      await tester.pumpAndSettle();
      expect(find.text('Connect Apple Health'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('connectAppleHealthButton')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('connectAppleHealthButton')));
      await tester.pumpAndSettle();
      expect(health.requestAuthorizationCalls, 1);
      expect(
        tester.widget<Text>(find.byKey(const Key('appleHealthStatus'))).data,
        'Connected',
      );
      expect(store.writes, isEmpty);
      // Connecting Health asks to read only: never to write food, and
      // nothing is written to Health.
      expect(health.requestFoodWriteAccessCalls, 0);
      expect(health.saveFoodEntriesCalls, isEmpty);
      expect(health.savedWeights, isEmpty);
    });

    testWidgets('launch, resume and Settings "Refresh" show live Health in '
        'the history and write nothing', (tester) async {
      // Asked before (every 1.0 user): launch reads Health, never asks.
      health.status = HealthAuthorizationStatus.requested;
      tester.platformDispatcher.defaultRouteNameTestValue = '/week';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        ProviderScope(overrides: overrides(), child: const SteadyApp()),
      );
      await tester.pumpAndSettle();

      // Launch: not asked again, and the history merges the live values in.
      expect(health.requestAuthorizationCalls, 0);
      expect(find.text('1,850 kcal eaten'), findsOneWidget);
      expect(find.text('2,062 kcal burned'), findsOneWidget);
      expect(find.text('8,123 steps'), findsOneWidget);
      expect(find.text('4,000 steps'), findsOneWidget);
      expect(
        find.text(
          '2 days · avg 1,850 kcal eaten · '
          'last 30 days: avg 2,062 burned · 6,062 steps',
        ),
        findsOneWidget,
      );

      // Resume: today's steps are read again.
      health.days[today] = HealthDayTotals(date: today, steps: 5000);
      final beforeResume = health.dailyTotalsCalls;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(health.dailyTotalsCalls, greaterThan(beforeResume));
      expect(find.text('5,000 steps'), findsOneWidget);

      // Settings: "Refresh" reads Health again.
      await tester.tap(find.byKey(const Key('openSettingsButton')));
      await tester.pumpAndSettle();
      expect(find.text('Refresh'), findsOneWidget);
      final beforeRefresh = health.dailyTotalsCalls;
      // The card's "Calories eaten" line pushes it below a test screen.
      await tester.ensureVisible(
        find.byKey(const Key('connectAppleHealthButton')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('connectAppleHealthButton')));
      await tester.pumpAndSettle();
      expect(health.dailyTotalsCalls, greaterThan(beforeRefresh));
      expect(
        tester.widget<Text>(find.byKey(const Key('appleHealthStatus'))).data,
        'Connected',
      );
      expect(health.requestAuthorizationCalls, 0);

      expect(store.writes, isEmpty);
      // The stored row is still only what the PDF import wrote.
      final row = await store.getByDate(yesterday);
      expect(
        (row as Ok<DailyMetric?>).value,
        DailyMetric(date: yesterday, caloriesEaten: 1850),
      );
    });

    testWidgets("Health's calories eaten show in place of the import's, "
        'and are never written', (tester) async {
      health.status = HealthAuthorizationStatus.requested;
      health.days[yesterday] = HealthDayTotals(
        date: yesterday,
        caloriesEatenOther: 1700,
      );
      tester.platformDispatcher.defaultRouteNameTestValue = '/week';
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(
        ProviderScope(overrides: overrides(), child: const SteadyApp()),
      );
      await tester.pumpAndSettle();

      expect(find.text('1,700 kcal eaten'), findsOneWidget);
      expect(find.text('1,850 kcal eaten'), findsNothing);
      expect(store.writes, isEmpty);
      // The stored row is still the PDF import's.
      expect(
        ((await store.getByDate(yesterday)) as Ok<DailyMetric?>).value,
        DailyMetric(date: yesterday, caloriesEaten: 1850),
      );
    });

    test('every Health provider and the controller write nothing', () async {
      final container = ProviderContainer.test(overrides: overrides());
      final notifier = container.read(healthAccessControllerProvider.notifier);
      final totals = healthDayTotalsProvider(window.start, window.end);
      container
        ..listen(totals, (_, _) {})
        ..listen(metricsHistoryControllerProvider, (_, _) {});

      await notifier.refreshHealthData(); // launch (never asks)
      await notifier.requestHealthAccess(); // onboarding, Settings or Today
      await container.read(totals.future);
      await container.read(metricsHistoryControllerProvider.future);
      await notifier.refreshHealthData(); // resume
      await notifier.refreshHealthData(); // "Refresh"
      await container.read(totals.future);
      expect(health.requestAuthorizationCalls, 1);

      expect(store.writes, isEmpty);
    });

    test('the launch cleanup only removes Health fields an older build '
        'stored; Health paths still write nothing', () async {
      // A row as an older build left it: Health values next to PDF data.
      await store._inner.upsert(
        yesterday,
        steps: 1111,
        caloriesBurnedBasal: 2222,
      );
      store.allowLegacyHealthClears = true;
      final cleared = await clearLegacyHealthFields(store);
      store.allowLegacyHealthClears = false;

      expect((cleared as Ok<int>).value, 1);
      expect(store.legacyHealthClears, {
        yesterday: {
          DailyMetricField.steps,
          DailyMetricField.caloriesBurnedBasal,
        },
      });
      expect(
        ((await store.getByDate(yesterday)) as Ok<DailyMetric?>).value,
        DailyMetric(date: yesterday, caloriesEaten: 1850),
      );

      final container = ProviderContainer.test(overrides: overrides());
      final notifier = container.read(healthAccessControllerProvider.notifier);
      final totals = healthDayTotalsProvider(window.start, window.end);
      container.listen(totals, (_, _) {});
      await notifier.requestHealthAccess();
      await container.read(totals.future);
      expect(store.writes, isEmpty);
    });
  });

  group('AppleHealthCard', () {
    Future<void> pump(WidgetTester tester, List<Override> overrides) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: const ShadcnApp(
              theme: steadyTheme,
              home: Scaffold(child: AppleHealthCard()),
            ),
          ),
        );

    String status(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const Key('appleHealthStatus'))).data!;

    testWidgets('macOS says the data comes from the iPhone', (tester) async {
      await pump(tester, appProviderOverridesFor(isIOS: false));
      await tester.pumpAndSettle();
      expect(
        status(tester),
        'Steps, burned calories, weight and calories eaten from Apple Health '
        "stay on your iPhone; they don't sync to this Mac. Here, calories "
        'eaten come from your Cal AI PDF imports.',
      );
      expect(find.byKey(const Key('connectAppleHealthButton')), findsNothing);
      expect(find.byKey(const Key('appleHealthCaloriesEaten')), findsNothing);
    });

    String caloriesEaten(WidgetTester tester) => tester
        .widget<Text>(find.byKey(const Key('appleHealthCaloriesEaten')))
        .data!;

    testWidgets('iOS: before connecting, calories eaten come from imports, '
        'with how to connect Cal AI', (tester) async {
      await pump(tester, [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(
          InMemoryHealthKitRepository(),
        ),
      ]);
      await tester.pumpAndSettle();
      expect(caloriesEaten(tester), startsWith('From your Cal AI PDF imports'));
      expect(caloriesEaten(tester), contains(calAiConnectStep));
      expect(caloriesEaten(tester), contains('Dietary Energy'));
    });

    testWidgets('iOS: connected without calories eaten repeats both steps', (
      tester,
    ) async {
      await pump(tester, [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(
          InMemoryHealthKitRepository(
            status: HealthAuthorizationStatus.requested,
            days: [HealthDayTotals(date: yesterday, steps: 10)],
          ),
        ),
      ]);
      await tester.pumpAndSettle();
      expect(caloriesEaten(tester), contains(calAiConnectStep));
      expect(caloriesEaten(tester), contains(calAiAllowStep));
    });

    testWidgets('iOS: with calories eaten in Health, says they come from it', (
      tester,
    ) async {
      await pump(tester, [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(
          InMemoryHealthKitRepository(
            status: HealthAuthorizationStatus.requested,
            days: [HealthDayTotals(date: yesterday, caloriesEatenOther: 1800)],
          ),
        ),
      ]);
      await tester.pumpAndSettle();
      expect(caloriesEaten(tester), startsWith('From Apple Health'));
    });

    testWidgets('iOS: Connect asks, reads and shows Connected', (tester) async {
      final health = InMemoryHealthKitRepository(
        days: [HealthDayTotals(date: yesterday, steps: 10)],
      );
      await pump(tester, [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(health),
      ]);
      await tester.pumpAndSettle();
      expect(status(tester), 'Not connected');
      expect(find.text('Connect Apple Health'), findsOneWidget);

      await tester.tap(find.byKey(const Key('connectAppleHealthButton')));
      await tester.pumpAndSettle();

      expect(health.requestAuthorizationCalls, 1);
      expect(status(tester), 'Connected');
      expect(find.text('Refresh'), findsOneWidget);
    });

    testWidgets('iOS: no data after asking reads as not allowed or empty', (
      tester,
    ) async {
      final health = InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
      );
      await pump(tester, [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(health),
      ]);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('connectAppleHealthButton')));
      await tester.pumpAndSettle();

      expect(status(tester), 'Not allowed, or no data yet');
    });

    testWidgets('iOS: still reading Health says checking, not Connected', (
      tester,
    ) async {
      final health = _HangingHealthKitRepository();
      await pump(tester, [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(health),
      ]);
      await tester.pump();
      await tester.pump();

      expect(health.dailyTotalsCalls, 1);
      expect(status(tester), 'Checking Apple Health…');
      // The status line stays; the bar runs on the card after 300 ms, and
      // Refresh waits, disabled, at its size.
      await tester.pump(SteadyLoading.delay);
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsNothing);
      expect(
        tester
            .widget<PrimaryButton>(
              find.byKey(const Key('connectAppleHealthButton')),
            )
            .onPressed,
        isNull,
      );

      health.reply.complete(const Ok([]));
      await tester.pumpAndSettle();
      expect(find.byType(SteadyProgressBar), findsNothing);
    });

    testWidgets('iOS: a failed read shows fixed copy, not the Failure', (
      tester,
    ) async {
      final health = InMemoryHealthKitRepository(
        status: HealthAuthorizationStatus.requested,
      )..failure = const PlatformChannelFailure('raw native detail');
      await pump(tester, [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(health),
      ]);
      await tester.pumpAndSettle();

      expect(
        status(tester),
        "Couldn't read Apple Health right now. Try Refresh.",
      );
      expect(find.textContaining('raw native detail'), findsNothing);
      expect(find.text('Connect Apple Health'), findsOneWidget);
    });
  });
}

/// Health that has been asked, whose `dailyTotals` waits on [reply].
class _HangingHealthKitRepository extends InMemoryHealthKitRepository {
  _HangingHealthKitRepository()
    : super(status: HealthAuthorizationStatus.requested);

  final Completer<Result<List<HealthDayTotals>>> reply = Completer();

  @override
  ResultFuture<List<HealthDayTotals>> dailyTotals(
    DateTime start,
    DateTime end,
  ) {
    dailyTotalsCalls++;
    return reply.future;
  }
}

/// The shared store, wrapped so every write is recorded and fails the test:
/// reads go to [_inner], and no Health path may call a write at all.
///
/// The one exception is the launch cleanup (`clearLegacyHealthFields`),
/// which removes Health values an older build stored: while
/// [allowLegacyHealthClears] is set, a `clearFields` of Health fields only
/// is recorded in [legacyHealthClears] and forwarded. Any other write still
/// fails, and the flag is off for every Health path under test.
class _WriteForbiddenDailyMetricRepository implements DailyMetricRepository {
  _WriteForbiddenDailyMetricRepository(this._inner);

  final DailyMetricRepository _inner;

  /// Every write attempted, by method name.
  final List<String> writes = [];

  /// Whether the launch cleanup's `clearFields` of Health fields may pass.
  bool allowLegacyHealthClears = false;

  /// The launch cleanup's clears, by day.
  final Map<DateTime, Set<DailyMetricField>> legacyHealthClears = {};

  Never _write(String method) {
    writes.add(method);
    fail('Health must never write the shared store, but called $method');
  }

  @override
  ResultFuture<DailyMetric?> getByDate(DateTime date) => _inner.getByDate(date);

  @override
  ResultFuture<List<DailyMetric>> getRange(DateTime start, DateTime end) =>
      _inner.getRange(start, end);

  @override
  ResultFuture<DailyMetric> upsert(
    DateTime date, {
    int? caloriesEaten,
    int? caloriesBurnedActive,
    int? caloriesBurnedBasal,
    int? steps,
    LoggingStatus? loggingStatus,
  }) => _write('upsert');

  @override
  ResultFuture<Unit> clearFields(DateTime date, Set<DailyMetricField> fields) {
    if (allowLegacyHealthClears && legacyHealthFields.containsAll(fields)) {
      legacyHealthClears[date] = fields;
      return _inner.clearFields(date, fields);
    }
    return _write('clearFields');
  }

  @override
  ResultFuture<Unit> delete(DateTime date) => _write('delete');
}

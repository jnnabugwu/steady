import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:coach_presentation/coach_presentation.dart';
import 'package:daily_metrics_domain/daily_metrics_domain.dart';
import 'package:data_export_presentation/data_export_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:steady/cal_ai_health_card.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

void main() {
  // Thursday 2026-10-22 at 21:00, the artboard's evening; its week starts
  // Friday Oct 16.
  final now = DateTime(2026, 10, 22, 21);
  final today = DateTime(2026, 10, 22);

  /// What the pinned clock says; a test moves it to cross midnight.
  late DateTime clock;
  setUp(() => clock = now);

  /// The real app at `/`, with the real override list and the clock pinned.
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    Future<void> Function(ProviderContainer)? seed,
  }) async {
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverrides,
        checkInClockProvider.overrideWithValue(() => clock),
      ],
    );
    addTearDown(container.dispose);
    await seed?.call(container);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  group('macrosEatenOn (#232)', () {
    final day = DateTime(2026, 12, 9, 14, 30);
    final midnight = DateTime(2026, 12, 9);

    test("sums Steady's and other apps' grams for the day", () {
      expect(
        macrosEatenOn(day, {
          midnight: HealthDayTotals(
            date: midnight,
            proteinGramsOther: 20,
            proteinGramsSteady: 15,
            fatGramsSteady: 9,
          ),
        }),
        (protein: 35.0, carbs: null, fat: 9.0),
      );
    });

    test('null while Health is unread, for another day, or with none', () {
      expect(macrosEatenOn(day, null), isNull);
      expect(macrosEatenOn(day, const {}), isNull);
      expect(
        macrosEatenOn(day, {
          midnight: HealthDayTotals(date: midnight, caloriesEatenOther: 500),
        }),
        isNull,
      );
      final yesterday = DateTime(2026, 12, 8);
      expect(
        macrosEatenOn(day, {
          yesterday: HealthDayTotals(date: yesterday, proteinGramsOther: 20),
        }),
        isNull,
      );
    });
  });

  test('todayDateLine names the weekday and date', () {
    expect(todayDateLine(now), 'Thursday, Oct 22');
  });

  group('TodayScreen in the app', () {
    testWidgets('renders every section with appProviderOverrides', (
      tester,
    ) async {
      await pumpApp(
        tester,
        seed: (c) async {
          final store = c.read(dailyMetricRepositoryProvider);
          await store.upsert(
            DateTime(2026, 10, 20),
            caloriesEaten: 2100,
            loggingStatus: LoggingStatus.logged,
          );
          await store.upsert(today, caloriesEaten: 1840);
        },
      );

      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.text('Thursday, Oct 22'), findsOneWidget);
      expect(find.byKey(const Key('settingsButton_header')), findsOneWidget);
      expect(find.byKey(const Key('importButton_header')), findsNothing);

      // One scene for the week and tonight's check-in, then the day's
      // numbers. No cards.
      expect(find.byType(CheckInCard), findsNothing);
      expect(find.byType(CairnWeekCard), findsNothing);
      expect(find.byType(Card), findsNothing);
      expect(find.byType(TodayCheckIn), findsOneWidget);
      expect(find.byKey(const Key('todayQuote')), findsOneWidget);
      expect(find.byKey(const Key('checkInButton_logged')), findsOneWidget);
      expect(find.byType(TodayMetricTiles), findsOneWidget);
      expect(
        tester
            .widget<SteadyRow>(find.byKey(const Key('todayTile_eaten')))
            .value,
        '1,840 cal',
      );
      // No Health in tests (the Mac's case): eaten only.
      expect(find.byKey(const Key('todayTile_steps')), findsNothing);

      // No coach nudge until the coach has something to say, and no
      // cravings entry off the iPhone.
      expect(find.text('Talk now'), findsNothing);
      expect(find.text('Continue on Mac'), findsNothing);
      expect(find.byKey(const Key('cravingEntryButton')), findsNothing);
    });

    testWidgets("logging tonight's check-in writes today and stacks it", (
      tester,
    ) async {
      final container = await pumpApp(tester);
      final partly = find.byKey(const Key('checkInButton_partial'));
      await tester.ensureVisible(partly);
      await tester.tap(partly);
      await tester.pumpAndSettle();
      expect(partly, findsNothing);

      final stored = await container
          .read(dailyMetricRepositoryProvider)
          .getByDate(today);
      expect(
        (stored as Ok<DailyMetric?>).value?.loggingStatus,
        LoggingStatus.partial,
      );
      expect(find.byKey(const Key('todayAnswered')), findsOneWidget);
    });

    testWidgets('left open across midnight, it moves to the new day', (
      tester,
    ) async {
      clock = DateTime(2026, 10, 22, 23, 30);
      await pumpApp(tester);
      expect(find.text('Thursday, Oct 22'), findsOneWidget);
      expect(
        tester.widget<TodayCheckIn>(find.byType(TodayCheckIn)).date,
        today,
      );

      // The root's midnight timer fires 30 minutes later.
      clock = DateTime(2026, 10, 23, 0, 0, 1);
      await tester.pump(const Duration(minutes: 30));
      await tester.pumpAndSettle();

      final friday = DateTime(2026, 10, 23);
      expect(find.text('Friday, Oct 23'), findsOneWidget);
      expect(
        tester.widget<TodayCheckIn>(find.byType(TodayCheckIn)).date,
        friday,
      );
      expect(
        tester.widget<TodayMetricTiles>(find.byType(TodayMetricTiles)).date,
        friday,
      );
      // Friday starts a new Friday-Thursday week.
      expect(find.byKey(const Key('todayNewWeek')), findsOneWidget);
    });

    testWidgets('returning to the foreground on a later day moves to it', (
      tester,
    ) async {
      await pumpApp(tester);

      clock = DateTime(2026, 10, 24, 8);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('Saturday, Oct 24'), findsOneWidget);
      expect(
        tester.widget<TodayCheckIn>(find.byType(TodayCheckIn)).date,
        DateTime(2026, 10, 24),
      );
    });

    testWidgets("the header's gear opens the Settings tab", (tester) async {
      await pumpApp(tester);

      await tester.tap(find.byKey(const Key('settingsButton_header')));
      await tester.pumpAndSettle();

      expect(find.byType(DataExportModule), findsOneWidget);
      expect(find.byType(TodayScreen), findsNothing);
    });
  });

  testWidgets('the gear calls onSettingsRequested', (tester) async {
    var settingsRequests = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appProviderOverrides,
          checkInClockProvider.overrideWithValue(() => now),
        ],
        child: ShadcnApp(
          theme: steadyTheme,
          home: TodayScreen(
            onSettingsRequested: () => settingsRequests++,
            onOpenAccountSettings: () {},
            onCravingRequested: () {},
            onConnectHealthRequested: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settingsButton_header')));
    expect(settingsRequests, 1);
  });

  group('the coach nudge slot', () {
    Future<void> pumpNudge(
      WidgetTester tester, {
      required WeeklyReadiness? nudge,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appProviderOverrides,
            checkInClockProvider.overrideWithValue(() => now),
            coachSupportAvailableProvider.overrideWithValue(true),
            coachNudgeProvider.overrideWith((ref) async => nudge),
            coachAvailabilityProvider.overrideWith((ref) async => unit),
          ],
          child: ShadcnApp(
            theme: steadyTheme,
            home: TodayScreen(
              onSettingsRequested: () {},
              onOpenAccountSettings: () {},
              onCravingRequested: () {},
              onConnectHealthRequested: () {},
              coachNudge: const Text('coach slot', key: Key('coachSlot')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows below the metrics when the check-in is ready', (
      tester,
    ) async {
      await pumpNudge(
        tester,
        nudge: WeeklyReadiness(
          first: DateTime(2026, 10, 16),
          last: DateTime(2026, 10, 22),
          daysWithCheckIn: 5,
        ),
      );

      expect(find.byKey(const Key('coachSlot')), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('coachSlot'))).dy,
        greaterThan(tester.getTopLeft(find.byType(TodayMetricTiles)).dy),
      );
    });

    // Left out of the column, so its spacing leaves no blank gap.
    testWidgets('is left out when there is no nudge', (tester) async {
      await pumpNudge(tester, nudge: null);
      expect(find.byKey(const Key('coachSlot')), findsNothing);
    });

    testWidgets('is left out where the coach is not bound', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appProviderOverrides,
            checkInClockProvider.overrideWithValue(() => now),
          ],
          child: ShadcnApp(
            theme: steadyTheme,
            home: TodayScreen(
              onSettingsRequested: () {},
              onOpenAccountSettings: () {},
              onCravingRequested: () {},
              onConnectHealthRequested: () {},
              coachNudge: const Text('coach slot', key: Key('coachSlot')),
              foodLog: (_) => const Text('food', key: Key('foodSlot')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('coachSlot')), findsNothing);
      // Food logging isn't bound either (the Mac): its slot goes too.
      expect(find.byKey(const Key('foodSlot')), findsNothing);
      // Nor is Health, so there's no Cal AI card and no gap for it.
      expect(find.byType(CalAiHealthCard), findsNothing);
    });
  });

  group('the workouts slot (#294)', () {
    Future<void> pumpSlot(
      WidgetTester tester, {
      required bool supported,
      required WorkoutsData data,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...appProviderOverrides,
            checkInClockProvider.overrideWithValue(() => now),
            workoutsSupportAvailableProvider.overrideWithValue(supported),
            workoutsRepositoryProvider.overrideWithValue(
              InMemoryWorkoutsRepository(data),
            ),
          ],
          child: ShadcnApp(
            theme: steadyTheme,
            home: TodayScreen(
              onSettingsRequested: () {},
              onOpenAccountSettings: () {},
              onCravingRequested: () {},
              onConnectHealthRequested: () {},
              workouts: (_) => const Text('workouts', key: Key('wSlot')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('is left out where the workout week is not bound', (
      tester,
    ) async {
      await pumpSlot(
        tester,
        supported: false,
        data: const WorkoutsData(
          plan: WorkoutPlan(
            items: [PlanItem(id: 'a', name: 'Tennis', timesPerWeek: 2)],
          ),
        ),
      );
      expect(find.byKey(const Key('wSlot')), findsNothing);
    });

    testWidgets('is left out with no plan and no workout', (tester) async {
      await pumpSlot(tester, supported: true, data: WorkoutsData.empty);
      expect(find.byKey(const Key('wSlot')), findsNothing);
    });

    testWidgets('shows with a plan', (tester) async {
      await pumpSlot(
        tester,
        supported: true,
        data: const WorkoutsData(
          plan: WorkoutPlan(
            items: [PlanItem(id: 'a', name: 'Tennis', timesPerWeek: 2)],
          ),
        ),
      );
      expect(find.byKey(const Key('wSlot')), findsOneWidget);
    });
  });
}

import 'package:analytics/analytics.dart' show AnalyticsScreen;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/screen_tracking.dart';
import 'package:steady/usage_sharing.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

import 'helpers/fake_post_hog.dart';

/// The workout week's screens in the real app (#292): Today's invite, the
/// setup, the plan and "What counts" from Settings, wired through
/// `app_router.dart`, with Health's workouts read through the app's one
/// `healthKitRepositoryProvider`.
void main() {
  final tabBar = find.byKey(const Key('appTabBar'));

  late InMemoryHealthKitRepository health;
  late InMemoryWorkoutsRepository store;
  late FakePostHogClient postHog;

  setUp(() {
    health = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
    );
    store = InMemoryWorkoutsRepository();
    postHog = FakePostHogClient();
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    bool workouts = true,
    bool food = false,
    String? coldStart,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (coldStart != null) {
      tester.platformDispatcher.defaultRouteNameTestValue = coldStart;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    final sink = sharingPostHog(postHog);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(health),
        postHogAnalyticsProvider.overrideWithValue(sink),
        if (workouts) ...[
          workoutsSupportAvailableProvider.overrideWithValue(true),
          workoutsRepositoryProvider.overrideWithValue(store),
          // The recorded types come through the workout week's one Health
          // source, which the shared list binds to `health` (as on iOS).
        ],
        // The + sheet, as on the iPhone (#229).
        if (food) ...[
          foodLogSupportAvailableProvider.overrideWithValue(true),
          foodLogRepositoryProvider.overrideWith(
            (ref) => HealthFoodLogRepository(health),
          ),
          pendingEstimateRepositoryProvider.overrideWithValue(
            InMemoryPendingEstimateRepository(),
          ),
          savedFoodRepositoryProvider.overrideWithValue(
            InMemorySavedFoodRepository(),
          ),
        ],
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.runAsync(() => sink.status);
    await tester.pumpAndSettle();
    return container;
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.matchedLocation;

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(Key(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  HealthWorkout workout(String type, int daysAgo) => HealthWorkout(
    activityType: type,
    start: DateTime.now().subtract(Duration(days: daysAgo)),
    end: DateTime.now().subtract(Duration(days: daysAgo, minutes: -45)),
    durationSeconds: 2700,
  );

  group('where the workout week is not bound (the Mac)', () {
    testWidgets('Today has no invite, and the routes go home', (tester) async {
      final container = await pumpApp(tester, workouts: false);
      expect(find.byKey(const Key('workoutSetupCard')), findsNothing);
      for (final path in [
        '/workouts/plan',
        '/workouts/links',
        '/workouts/setup',
        '/workouts/log',
      ]) {
        container.read(routerProvider).go(path);
        await tester.pumpAndSettle();
        expect(location(container), '/', reason: path);
      }
      expect(find.byType(WorkoutPlanModule), findsNothing);
    });
  });

  testWidgets('the + sheet logs a workout with no plan, then Undo takes it '
      'back (#341)', (tester) async {
    final container = await pumpApp(tester, food: true);
    await tapKey(tester, 'glassTabBarAdd');
    await tapKey(tester, 'addSheetWorkout');
    expect(location(container), '/workouts/log');
    expect(find.byType(LogWorkoutModule), findsOneWidget);

    await tapKey(tester, 'logWorkout-other');
    await tester.enterText(
      find.byKey(const Key('logWorkoutOtherName')),
      'Swim',
    );
    await tester.pumpAndSettle();
    await tapKey(tester, 'logWorkoutSave');

    expect(location(container), '/');
    expect(store.data.logged.single.name, 'Swim');
    // The usage event says what kind of choice it was, never the name.
    await tester.runAsync(() async {});
    expect(postHog.sent('workout_logged').single, {
      'choice': 'other',
      'minutes': false,
      'yesterday': false,
      'alreadyRecorded': false,
    });
    expect(find.text('Logged: Swim'), findsOneWidget);
    // Today's card shows it, with no plan.
    expect(find.text('1 workout this week, logged by you.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('workoutLoggedUndo')));
    await tester.pumpAndSettle();
    expect(store.data.logged, isEmpty);
    // The banner goes on its own.
    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(const Key('workoutLoggedBanner')), findsNothing);
  });

  testWidgets('Today invites, and the setup plans the week from Health', (
    tester,
  ) async {
    for (var i = 0; i < 39; i++) {
      health.workouts.add(workout('tennis', i + 1));
    }
    health.workouts.add(workout('walking', 3));
    final container = await pumpApp(tester);

    expect(find.text('Plan your workout week'), findsOneWidget);
    // With no plan, the invite stands in for the workouts card.
    expect(find.byKey(const Key('todayWorkoutsCard')), findsNothing);
    await tapKey(tester, 'workoutSetupPlan');
    expect(location(container), '/workouts/setup');
    expect(tabBar, findsNothing);
    // Health isn't asked before the line saying why.
    expect(health.requestWorkoutAccessCalls, 0);
    await tapKey(tester, 'workoutSetupContinue');
    expect(health.requestWorkoutAccessCalls, 1);
    expect(find.text(WorkoutCopy.setupFromHealth), findsOneWidget);
    expect(find.text('Tennis'), findsOneWidget);

    await tapKey(tester, 'workoutSetupSave');
    expect(location(container), '/');
    expect(store.data.plan.items.map((i) => i.name), ['Tennis', 'Walking']);
    expect(store.data.links.keys, containsAll(['tennis', 'walking']));
    expect(find.byKey(const Key('workoutSetupCard')), findsNothing);
    // Once there's a plan, the card takes its place.
    expect(find.byKey(const Key('todayWorkoutsCard')), findsOneWidget);
  });

  testWidgets('"Not now" with a workout this week shows the card instead', (
    tester,
  ) async {
    health.workouts.add(workout('tennis', 0));
    await pumpApp(tester);
    expect(find.byKey(const Key('workoutSetupCard')), findsOneWidget);
    expect(find.byKey(const Key('todayWorkoutsCard')), findsNothing);
    await tapKey(tester, 'workoutSetupNotNow');
    expect(find.byKey(const Key('workoutSetupCard')), findsNothing);
    expect(find.byKey(const Key('todayWorkoutsCard')), findsOneWidget);
  });

  testWidgets(
    "Today's \"Plan\" and the Week tab's \"Edit plan\" open the plan",
    (tester) async {
      store.data = const WorkoutsData(
        plan: WorkoutPlan(
          items: [PlanItem(id: 't', name: 'Tennis', timesPerWeek: 3)],
        ),
      );
      final container = await pumpApp(tester);
      await tapKey(tester, 'todayWorkoutsPlanLink');
      expect(location(container), '/workouts/plan');
      expect(find.byType(WorkoutPlanModule), findsOneWidget);

      container.read(routerProvider).go('/week');
      await tester.pumpAndSettle();
      await tapKey(tester, 'weekWorkoutsEditPlan');
      expect(location(container), '/workouts/plan');
      expect(find.byType(WorkoutPlanModule), findsOneWidget);
    },
  );

  testWidgets('"Not now" hides the invite, and the setup can be left', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    await tapKey(tester, 'workoutSetupPlan');
    await tapKey(tester, 'workoutSetupWhyNotNow');
    expect(location(container), '/');
    expect(health.requestWorkoutAccessCalls, 0);
    expect(store.data, WorkoutsData.empty);
    expect(find.byKey(const Key('workoutSetupCard')), findsOneWidget);
    await tapKey(tester, 'workoutSetupNotNow');
    expect(find.byKey(const Key('workoutSetupCard')), findsNothing);
  });

  testWidgets("Settings' card opens the plan, then What counts", (
    tester,
  ) async {
    store.data = const WorkoutsData(
      plan: WorkoutPlan(
        items: [PlanItem(id: 't', name: 'Tennis', timesPerWeek: 3)],
      ),
    );
    health.workouts.add(workout('tennis', 2));
    final container = await pumpApp(tester);
    // A plan exists, so Today has no invite.
    expect(find.byKey(const Key('workoutSetupCard')), findsNothing);

    container.read(routerProvider).go('/settings');
    await tester.pumpAndSettle();
    expect(find.textContaining('Tennis 3×.'), findsOneWidget);
    await tapKey(tester, 'workoutsSettingsEdit');
    expect(location(container), '/workouts/plan');
    expect(find.byType(WorkoutPlanModule), findsOneWidget);
    expect(tabBar, findsNothing);

    await tapKey(tester, 'workoutWhatCounts');
    expect(location(container), '/workouts/links');
    expect(find.byType(WorkoutLinksModule), findsOneWidget);
    expect(find.text('1 workout'), findsOneWidget);

    await tapKey(tester, 'workoutBack');
    expect(location(container), '/workouts/plan');
    await tapKey(tester, 'workoutBack');
    expect(find.byType(WorkoutPlanModule), findsNothing);
  });

  test('every workout route has a screen name for usage events', () {
    expect(analyticsScreenFor('/workouts/plan'), AnalyticsScreen.workoutPlan);
    expect(analyticsScreenFor('/workouts/links'), AnalyticsScreen.workoutLinks);
    expect(analyticsScreenFor('/workouts/setup'), AnalyticsScreen.workoutSetup);
  });
}

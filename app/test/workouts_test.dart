import 'package:analytics/analytics.dart'
    show AnalyticsScreen, analyticsProvider;
import 'package:analytics/testing.dart';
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
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// The workout week's screens in the real app (#292): Today's invite, the
/// setup, the plan and "What counts" from Settings, wired through
/// `app_router.dart`, with Health's workouts read through the app's one
/// `healthKitRepositoryProvider`.
void main() {
  final tabBar = find.byKey(const Key('appTabBar'));

  late InMemoryHealthKitRepository health;
  late InMemoryWorkoutsRepository store;
  late RecordingAnalytics analytics;

  setUp(() {
    health = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
    );
    store = InMemoryWorkoutsRepository();
    analytics = RecordingAnalytics();
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    bool workouts = true,
    bool addSheet = false,
    bool recording = false,
    String? coldStart,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (coldStart != null) {
      tester.platformDispatcher.defaultRouteNameTestValue = coldStart;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    final shared = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        healthKitRepositoryProvider.overrideWithValue(health),
        // The + beside the tab bar, which food logging brings (#229).
        if (addSheet) ...[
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
          mealRepositoryProvider.overrideWithValue(InMemoryMealRepository()),
        ],
        if (workouts) ...[
          workoutsSupportAvailableProvider.overrideWithValue(true),
          workoutsRepositoryProvider.overrideWithValue(store),
          // The recorded types come through the workout week's one Health
          // source, which the shared list binds to `health` (as on iOS).
        ],
      ],
    );
    // The app's list binds analyticsProvider itself, so a test that reads the
    // events puts its own in a child container.
    final container = recording
        ? ProviderContainer(
            parent: shared,
            overrides: [analyticsProvider.overrideWithValue(analytics)],
          )
        : shared;
    addTearDown(shared.dispose);
    if (recording) addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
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
        '/workouts/log',
        '/workouts/links',
        '/workouts/setup',
      ]) {
        container.read(routerProvider).go(path);
        await tester.pumpAndSettle();
        expect(location(container), '/', reason: path);
      }
      expect(find.byType(WorkoutPlanModule), findsNothing);
    });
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

  testWidgets('the + sheet logs a workout with no plan, and Undo takes it '
      'back', (tester) async {
    final container = await pumpApp(tester, addSheet: true, recording: true);
    await tester.tap(find.byKey(const Key('glassTabBarAdd')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'addSheetWorkout');
    expect(location(container), '/workouts/log');
    expect(find.byType(LogWorkoutModule), findsOneWidget);
    expect(tabBar, findsNothing);

    await tapKey(tester, 'logChoiceOther');
    await tester.enterText(find.byKey(const Key('logWorkoutName')), 'Swim');
    await tester.enterText(find.byKey(const Key('logWorkoutMinutes')), '30');
    await tester.pumpAndSettle();
    await tapKey(tester, 'logWorkoutButton');

    // Back on Today, with the banner and the card.
    expect(location(container), '/');
    expect(find.byType(LogWorkoutModule), findsNothing);
    expect(find.text('Logged Swim'), findsOneWidget);
    expect(store.data.logged.single.name, 'Swim');
    expect(store.data.logged.single.minutes, 30);
    // One event: where, what it was picked from and whether minutes were
    // given. Never the name or the number.
    final sent = analytics.events.where((e) => e.name == 'workout_logged');
    expect(sent, hasLength(1));
    expect(sent.single.properties, {
      'from': 'addSheet',
      'source': 'other',
      'minutes': true,
    });
    expect(find.byKey(const Key('todayWorkoutsCard')), findsOneWidget);
    expect(find.text('1 workout this week.'), findsOneWidget);

    await tapKey(tester, 'workoutLoggedUndo');
    expect(store.data.logged, isEmpty);
    expect(find.text('Removed'), findsOneWidget);
    // Let the banner's timer finish.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    // The child container holds the app's timers: close it with the tree.
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('"Log a workout" is not in the + sheet where the workout week '
      'is not bound', (tester) async {
    await pumpApp(tester, workouts: false, addSheet: true);
    await tester.tap(find.byKey(const Key('glassTabBarAdd')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('addSheet')), findsOneWidget);
    expect(find.byKey(const Key('addSheetWorkout')), findsNothing);
  });

  test('every workout route has a screen name for usage events', () {
    expect(analyticsScreenFor('/workouts/plan'), AnalyticsScreen.workoutPlan);
    expect(analyticsScreenFor('/workouts/log'), AnalyticsScreen.logWorkout);
    expect(analyticsScreenFor('/workouts/links'), AnalyticsScreen.workoutLinks);
    expect(analyticsScreenFor('/workouts/setup'), AnalyticsScreen.workoutSetup);
  });
}

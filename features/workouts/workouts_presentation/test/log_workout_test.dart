import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// A Health with only workouts and the types it recorded.
class _Health implements HealthKitRepository {
  List<HealthWorkout> workouts = [];
  List<RecordedWorkoutType> types = [];

  @override
  ResultFuture<List<HealthWorkout>> workoutsBetween(
    DateTime start,
    DateTime end,
  ) async => Ok([
    for (final w in workouts)
      if (!w.start.isBefore(start) && w.start.isBefore(end)) w,
  ]);

  @override
  ResultFuture<List<RecordedWorkoutType>> recordedWorkoutTypes({
    required DateTime since,
  }) async => Ok(types);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Monday 14 Dec 2026, 8 pm: the week is Fri 11 to Thu 17.
final now = DateTime(2026, 12, 14, 20);
final monday = DateTime(2026, 12, 14);

const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 3);

void main() {
  late InMemoryWorkoutsRepository repo;
  late _Health health;
  late List<LoggedWorkout> logged;
  late List<LogWorkoutSource> sources;

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget home, {
    WorkoutsData? data,
  }) async {
    // Tall enough for the whole screen, Apple's list included.
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(800, 2400);
    addTearDown(tester.view.reset);
    repo = InMemoryWorkoutsRepository(
      data ?? const WorkoutsData(plan: WorkoutPlan(items: [tennis])),
    );
    final container = ProviderContainer(
      overrides: [
        workoutsSupportAvailableProvider.overrideWithValue(true),
        workoutsRepositoryProvider.overrideWithValue(repo),
        workoutsHealthKitRepositoryProvider.overrideWithValue(health),
        workoutsClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(theme: steadyTheme, home: home),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return container;
  }

  Widget screen({List<String> activities = const []}) => LogWorkoutModule(
    onBack: () {},
    onLogged: (workout, source) {
      logged.add(workout);
      sources.add(source);
    },
    activities: activities,
  );

  setUp(() {
    health = _Health();
    logged = [];
    sources = [];
  });

  group('LogWorkoutModule', () {
    testWidgets('lists the plan, then "Something else"', (tester) async {
      await pump(tester, screen());
      expect(find.byKey(const Key('logChoice_Tennis')), findsOneWidget);
      expect(find.byKey(const Key('logChoiceOther')), findsOneWidget);
      expect(
        tester
            .widget<PrimaryButton>(find.byKey(const Key('logWorkoutButton')))
            .onPressed,
        isNull,
        reason: 'nothing picked yet',
      );
    });

    testWidgets('one tap on a plan item logs it for today, no minutes', (
      tester,
    ) async {
      await pump(tester, screen());
      await tester.tap(find.byKey(const Key('logChoice_Tennis')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('logWorkoutButton')));
      await tester.pump(const Duration(seconds: 1));
      expect(logged, hasLength(1));
      expect(logged.single.name, 'Tennis');
      expect(logged.single.planItemId, 'tennis');
      expect(logged.single.date, monday);
      expect(logged.single.minutes, isNull);
      expect(sources, [LogWorkoutSource.plan]);
      expect(repo.data.logged, hasLength(1));
    });

    testWidgets('yesterday and minutes are kept', (tester) async {
      await pump(tester, screen());
      await tester.tap(find.byKey(const Key('logChoice_Tennis')));
      await tester.tap(find.byKey(const Key('logDayYesterday')));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('logWorkoutMinutes')), '45');
      await tester.pump();
      await tester.tap(find.byKey(const Key('logWorkoutButton')));
      await tester.pump(const Duration(seconds: 1));
      expect(logged.single.date, DateTime(2026, 12, 13));
      expect(logged.single.minutes, 45);
    });

    testWidgets('minutes past a day block the button and say why', (
      tester,
    ) async {
      await pump(tester, screen());
      await tester.tap(find.byKey(const Key('logChoice_Tennis')));
      await tester.enterText(find.byKey(const Key('logWorkoutMinutes')), '0');
      await tester.pump();
      expect(find.byKey(const Key('logMinutesInvalid')), findsOneWidget);
      expect(
        tester
            .widget<PrimaryButton>(find.byKey(const Key('logWorkoutButton')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('with no plan it offers onboarding activities and what '
        'Health recorded', (tester) async {
      health.types = const [
        RecordedWorkoutType(activityType: 'swimming', count: 4),
      ];
      await pump(
        tester,
        screen(activities: ['Tennis', 'A run']),
        data: WorkoutsData.empty,
      );
      expect(find.byKey(const Key('logChoice_Tennis')), findsOneWidget);
      expect(find.byKey(const Key('logChoice_A run')), findsOneWidget);
      expect(find.byKey(const Key('logChoice_Swimming')), findsOneWidget);
    });

    testWidgets('a plan hides the onboarding activities', (tester) async {
      await pump(tester, screen(activities: ['Yoga']));
      expect(find.byKey(const Key('logChoice_Yoga')), findsNothing);
    });

    testWidgets("something else needs a name, and can take Apple's type", (
      tester,
    ) async {
      await pump(tester, screen());
      await tester.tap(find.byKey(const Key('logChoiceOther')));
      await tester.pump();
      expect(
        tester
            .widget<PrimaryButton>(find.byKey(const Key('logWorkoutButton')))
            .onPressed,
        isNull,
      );
      await tester.ensureVisible(find.byKey(const Key('logChooseFromList')));
      await tester.tap(find.byKey(const Key('logChooseFromList')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('logType_climbing')));
      await tester.tap(find.byKey(const Key('logType_climbing')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('logWorkoutButton')));
      await tester.tap(find.byKey(const Key('logWorkoutButton')));
      await tester.pump(const Duration(seconds: 1));
      expect(logged.single.name, 'Climbing');
      expect(logged.single.activityType, 'climbing');
      expect(logged.single.planItemId, isNull);
      expect(sources, [LogWorkoutSource.other]);
    });

    testWidgets('says so when Health already has one that day', (tester) async {
      health.workouts = [
        HealthWorkout(
          activityType: 'tennis',
          start: DateTime(2026, 12, 14, 9),
          end: DateTime(2026, 12, 14, 10),
          durationSeconds: 3600,
        ),
      ];
      await pump(
        tester,
        screen(),
        data: const WorkoutsData(
          plan: WorkoutPlan(items: [tennis]),
          links: {'tennis': 'tennis'},
        ),
      );
      await tester.tap(find.byKey(const Key('logChoice_Tennis')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('logAlreadyRecorded')), findsOneWidget);
      // It still saves: both count, and the person decides.
      expect(
        tester
            .widget<PrimaryButton>(find.byKey(const Key('logWorkoutButton')))
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('says nothing about calories or Health writes beyond the '
        'storage line', (tester) async {
      await pump(tester, screen());
      expect(find.textContaining('Kept on this iPhone only'), findsOneWidget);
      expect(find.textContaining('kcal'), findsNothing);
      expect(find.textContaining('calories burned'), findsNothing);
    });
  });

  group('the undo banner', () {
    testWidgets('Undo removes the workout', (tester) async {
      final workout = LoggedWorkout(
        id: 'l1',
        date: monday,
        name: 'Tennis',
        loggedAt: now,
        planItemId: 'tennis',
      );
      await pump(
        tester,
        Scaffold(
          child: WorkoutLoggedBanner(logged: workout, onDismissed: () {}),
        ),
        data: WorkoutsData.empty.withLoggedWorkout(workout),
      );
      expect(find.text('Logged Tennis'), findsOneWidget);
      await tester.tap(find.byKey(const Key('workoutLoggedUndo')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Removed'), findsOneWidget);
      expect(repo.data.logged.where((w) => w.id == 'l1'), isEmpty);
    });
  });

  group('Today and Week with a logged workout', () {
    final swim = LoggedWorkout(
      id: 'l1',
      date: monday,
      name: 'Swim',
      loggedAt: now,
      minutes: 30,
    );

    testWidgets('Today with no plan counts it and names it', (tester) async {
      await pump(
        tester,
        Scaffold(child: TodayWorkoutsCard(day: monday)),
        data: WorkoutsData.empty.withLoggedWorkout(swim),
      );
      expect(find.byKey(const Key('todayWorkoutsCard')), findsOneWidget);
      expect(find.text('1 workout this week.'), findsOneWidget);
      expect(
        find.textContaining('Logged today: Swim · 30 min'),
        findsOneWidget,
      );
    });

    testWidgets("Today fills a plan item's stone", (tester) async {
      await pump(
        tester,
        Scaffold(child: TodayWorkoutsCard(day: monday)),
        data: const WorkoutsData(plan: WorkoutPlan(items: [tennis]))
            .withLoggedWorkout(
              LoggedWorkout(
                id: 'l2',
                date: monday,
                name: 'Tennis',
                loggedAt: now,
                planItemId: 'tennis',
              ),
            ),
      );
      expect(find.textContaining('1 of 3'), findsOneWidget);
      expect(find.textContaining('1 you logged'), findsOneWidget);
    });

    testWidgets('Week lists it, and Delete asks once more', (tester) async {
      await pump(
        tester,
        Scaffold(
          child: SingleChildScrollView(child: WeekWorkoutsCard(day: monday)),
        ),
        data: WorkoutsData.empty.withLoggedWorkout(swim),
      );
      expect(find.byKey(const Key('weekLogged_l1')), findsOneWidget);
      expect(find.text('1 logged by you'), findsOneWidget);
      await tester.tap(find.byKey(const Key('weekLoggedDelete_l1')));
      await tester.pump();
      expect(find.text('Delete Swim?'), findsOneWidget);
      expect(repo.data.logged, hasLength(1), reason: 'not yet');
      await tester.tap(find.byKey(const Key('weekLoggedConfirm_l1')));
      await tester.pump(const Duration(seconds: 1));
      expect(repo.data.logged, isEmpty);
      expect(find.byKey(const Key('weekLogged_l1')), findsNothing);
    });
  });
}

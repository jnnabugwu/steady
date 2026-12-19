import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// A Health with only workouts.
class _Health implements HealthKitRepository {
  List<HealthWorkout> workouts = [];

  @override
  ResultFuture<List<HealthWorkout>> workoutsBetween(
    DateTime start,
    DateTime end,
  ) async => Ok([
    for (final w in workouts)
      if (!w.start.isBefore(start) && w.start.isBefore(end)) w,
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Monday 14 Dec 2026, 8 pm: the week is Fri 11 to Thu 17.
final now = DateTime(2026, 12, 14, 20);

/// "Log a workout" (#341): no calories, kept on the phone.
void main() {
  late InMemoryWorkoutsRepository repo;
  late _Health health;
  late List<LoggedWorkout> logged;
  late List<LogWorkoutDetails> details;
  late List<RecordedWorkoutType> types;

  setUp(() {
    repo = InMemoryWorkoutsRepository();
    health = _Health();
    logged = [];
    details = [];
    types = [];
  });

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    List<String> activities = const [],
  }) async {
    tester.view
      ..physicalSize = const Size(390, 1400) * 2
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        workoutsSupportAvailableProvider.overrideWithValue(true),
        workoutsRepositoryProvider.overrideWithValue(repo),
        workoutsHealthKitRepositoryProvider.overrideWithValue(health),
        workoutTypesReaderProvider.overrideWithValue(
          ({required since}) async => Ok(types),
        ),
        workoutsClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(
          theme: steadyTheme,
          home: LogWorkoutModule(
            activities: activities,
            onBack: () {},
            onLogged: (w, d) {
              logged.add(w);
              details.add(d);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Finder key(String k) => find.byKey(Key(k));
  final save = key('logWorkoutSave');

  bool enabled(WidgetTester tester) =>
      tester.widget<PrimaryButton>(save).onPressed != null;

  testWidgets('no plan: the activities from About me, then Health types, '
      'then Something else; no calorie field anywhere', (tester) async {
    types = [
      const RecordedWorkoutType(activityType: 'swimming', count: 4),
      // Already named by an activity: not shown twice.
      const RecordedWorkoutType(activityType: 'yoga', count: 2),
    ];
    await pump(tester, activities: ['Tennis', 'Yoga']);

    expect(key('logWorkout-activity:Tennis'), findsOneWidget);
    expect(key('logWorkout-activity:Yoga'), findsOneWidget);
    expect(key('logWorkout-type:swimming'), findsOneWidget);
    expect(key('logWorkout-type:yoga'), findsNothing);
    expect(key('logWorkout-other'), findsOneWidget);
    expect(
      find.textContaining(RegExp('calor|kcal', caseSensitive: false)),
      findsNothing,
    );
    expect(enabled(tester), isFalse);
  });

  testWidgets('with a plan, its items replace the activities', (tester) async {
    repo.data = const WorkoutsData(
      plan: WorkoutPlan(
        items: [PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 2)],
      ),
    );
    await pump(tester, activities: ['Tennis']);
    expect(key('logWorkout-plan:lift'), findsOneWidget);
    expect(key('logWorkout-activity:Tennis'), findsNothing);
  });

  testWidgets('logs a plan item with minutes, kept on the phone', (
    tester,
  ) async {
    repo.data = const WorkoutsData(
      plan: WorkoutPlan(
        items: [PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 2)],
      ),
    );
    await pump(tester);
    await tester.tap(key('logWorkout-plan:lift'));
    await tester.enterText(key('logWorkoutMinutes'), '45');
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final w = logged.single;
    expect(w.name, 'Lift');
    expect(w.planItemId, 'lift');
    expect(w.minutes, 45);
    expect(w.date, DateTime(2026, 12, 14));
    expect(repo.data.logged, [w]);
    expect(details.single.choice, LogWorkoutChoice.plan);
    expect(details.single.alreadyRecorded, isFalse);
  });

  testWidgets('Something else, yesterday, no minutes', (tester) async {
    await pump(tester);
    await tester.tap(key('logWorkout-other'));
    await tester.pumpAndSettle();
    await tester.enterText(key('logWorkoutOtherName'), 'Climbing gym');
    await tester.tap(key('logWorkoutYesterday'));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final w = logged.single;
    expect(w.name, 'Climbing gym');
    expect(w.planItemId, isNull);
    expect(w.minutes, isNull);
    expect(w.date, DateTime(2026, 12, 13));
    expect(details.single.choice, LogWorkoutChoice.other);
  });

  testWidgets('minutes out of range: says so and does not save', (
    tester,
  ) async {
    await pump(tester, activities: ['Tennis']);
    await tester.tap(key('logWorkout-activity:Tennis'));
    await tester.enterText(key('logWorkoutMinutes'), '2000');
    await tester.pumpAndSettle();
    expect(key('logWorkoutMinutesInvalid'), findsOneWidget);
    expect(enabled(tester), isFalse);
  });

  testWidgets('says the watch already recorded one like it today', (
    tester,
  ) async {
    types = [const RecordedWorkoutType(activityType: 'running', count: 3)];
    health.workouts = [
      HealthWorkout(
        activityType: 'running',
        start: DateTime(2026, 12, 14, 7),
        end: DateTime(2026, 12, 14, 7, 40),
        durationSeconds: 2400,
      ),
    ];
    await pump(tester);
    await tester.tap(key('logWorkout-type:running'));
    await tester.pumpAndSettle();
    expect(key('logWorkoutAlreadyRecorded'), findsOneWidget);
    expect(
      find.text(LogWorkoutCopy.alreadyRecorded('running', today: true)),
      findsOneWidget,
    );

    // Not yesterday: Health has none then.
    await tester.tap(key('logWorkoutYesterday'));
    await tester.pumpAndSettle();
    expect(key('logWorkoutAlreadyRecorded'), findsNothing);
    // Still allowed: it may be a second run.
    await tester.tap(key('logWorkoutToday'));
    await tester.pumpAndSettle();
    expect(enabled(tester), isTrue);

    // Saved anyway: the app hears it was a Health type, with the warning.
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(details.single.choice, LogWorkoutChoice.recorded);
    expect(details.single.alreadyRecorded, isTrue);
  });

  testWidgets('a failed save stays on screen and says so', (tester) async {
    await pump(tester, activities: ['Tennis']);
    repo.failWith = const WorkoutsStorageFailure('disk');
    await tester.tap(key('logWorkout-activity:Tennis'));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(logged, isEmpty);
    expect(key('logWorkoutSaveFailed'), findsOneWidget);
  });

  group('the cards', () {
    testWidgets('Today with no plan counts logged workouts', (tester) async {
      repo.data = WorkoutsData(
        logged: [
          LoggedWorkout(
            id: 'l1',
            date: DateTime(2026, 12, 12),
            name: 'Swim',
            loggedAt: now,
          ),
        ],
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
          child: ShadcnApp(
            theme: steadyTheme,
            home: Scaffold(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    TodayWorkoutsCard(day: DateTime(2026, 12, 14)),
                    WeekWorkoutsCard(day: DateTime(2026, 12, 14)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 workout this week, logged by you.'), findsOneWidget);
      expect(key('weekWorkoutsLogged_l1'), findsOneWidget);
      expect(find.byKey(const Key('weekWorkoutsHeadline')), findsOneWidget);
      expect(find.text('1 so far'), findsOneWidget);

      await tester.ensureVisible(key('weekWorkoutsDelete_l1'));
      await tester.tap(key('weekWorkoutsDelete_l1'));
      await tester.pumpAndSettle();
      expect(repo.data.logged, isEmpty);
    });
  });
}

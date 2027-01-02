import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/src/workout_count.dart';
import 'package:workouts_presentation/src/workout_format.dart';
import 'package:workouts_presentation/src/workout_marks.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

/// A Health with only workouts, as the cards read it.
class _Health implements HealthKitRepository {
  List<HealthWorkout> workouts = [];
  Completer<void>? gate;
  int reads = 0;
  bool fail = false;

  @override
  ResultFuture<List<HealthWorkout>> workoutsBetween(
    DateTime start,
    DateTime end,
  ) async {
    reads++;
    await gate?.future;
    if (fail) return const Err(UnknownFailure('no'));
    return Ok(workouts);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Monday 14 Dec 2026: the week is Fri 11 to Thu 17.
final monday = DateTime(2026, 12, 14);

const tennis = PlanItem(
  id: 'tennis',
  name: 'Tennis',
  timesPerWeek: 3,
  days: [DateTime.monday],
);
const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 2);

HealthWorkout workout(
  String type,
  DateTime start, {
  int minutes = 45,
  int? kcal,
}) => HealthWorkout(
  activityType: type,
  start: start,
  end: start.add(Duration(minutes: minutes)),
  durationSeconds: minutes * 60,
  activeKcal: kcal,
  sourceName: 'Apple Watch',
);

WorkoutSession session(String item, DateTime day, {String id = 's1'}) =>
    WorkoutSession(
      id: id,
      date: day,
      planItemId: item,
      workoutId: 'd1',
      name: 'Day 1',
      startedAt: day.add(const Duration(hours: 8)),
      finishedAt: day.add(const Duration(hours: 9)),
    );

void main() {
  late InMemoryWorkoutsRepository repo;
  late _Health health;

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget card, {
    bool supported = true,
  }) async {
    final container = ProviderContainer(
      overrides: [
        workoutsSupportAvailableProvider.overrideWithValue(supported),
        workoutsRepositoryProvider.overrideWithValue(repo),
        workoutsHealthKitRepositoryProvider.overrideWithValue(health),
        workoutsClockProvider.overrideWithValue(
          () => monday.add(const Duration(hours: 20)),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(
          theme: steadyTheme,
          home: Scaffold(child: SingleChildScrollView(child: card)),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return container;
  }

  setUp(() {
    repo = InMemoryWorkoutsRepository(
      const WorkoutsData(
        plan: WorkoutPlan(items: [tennis, lift]),
        links: {'tennis': 'tennis', 'traditionalStrengthTraining': 'lift'},
      ),
    );
    health = _Health();
  });

  group('TodayWorkoutsCard', () {
    testWidgets('shows nothing with no plan and no workout', (tester) async {
      repo.data = WorkoutsData.empty;
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.byKey(const Key('todayWorkoutsCard')), findsNothing);
    });

    testWidgets('shows nothing where the workout week is not bound', (
      tester,
    ) async {
      await pump(tester, TodayWorkoutsCard(day: monday), supported: false);
      expect(find.byKey(const Key('todayWorkoutsCard')), findsNothing);
    });

    testWidgets('a row per item with its count, stones and no scoring', (
      tester,
    ) async {
      health.workouts = [
        workout('tennis', DateTime(2026, 12, 12, 9)),
        workout('tennis', DateTime(2026, 12, 14, 8)),
      ];
      repo.data = repo.data.withAnswer(
        WorkoutAnswer(
          date: DateTime(2026, 12, 13),
          planItemId: 'lift',
          answeredAt: DateTime(2026, 12, 13, 21),
        ),
      );
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('Tennis'), findsOneWidget);
      expect(find.text('2 of 3'), findsOneWidget);
      expect(find.text('1 of 2, 1 you said yes to'), findsOneWidget);
      // Tennis: 3 stones, 2 solid; Lift: 2 stones, 1 dashed.
      expect(find.byType(WorkoutStone), findsNWidgets(5));
      expect(
        find.byWidgetPredicate(
          (w) => w is WorkoutStone && w.mark == WorkoutMark.recorded,
        ),
        findsNWidgets(2),
      );
      expect(
        find.byWidgetPredicate(
          (w) => w is WorkoutStone && w.mark == WorkoutMark.saidYes,
        ),
        findsOneWidget,
      );
      expect(find.textContaining('missed'), findsNothing);
      expect(find.textContaining('behind'), findsNothing);
    });

    testWidgets('asks about an item planned today with nothing recorded', (
      tester,
    ) async {
      final answers = <bool>[];
      final container = await pump(
        tester,
        TodayWorkoutsCard(
          day: monday,
          onAnswered: ({required yes}) => answers.add(yes),
        ),
      );
      expect(
        find.text("Did you get Tennis in today? Apple Health doesn't have it."),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('workoutQuestionYes')));
      await tester.pump(const Duration(seconds: 1));
      // One answer and it's gone; the answer is kept and shows as a dashed
      // stone, apart from a recorded one.
      expect(find.byKey(const Key('workoutQuestionYes')), findsNothing);
      expect(find.text('1 of 3, 1 you said yes to'), findsOneWidget);
      expect(repo.data.answers.single.planItemId, 'tennis');
      expect(
        find.byWidgetPredicate(
          (w) => w is WorkoutStone && w.mark == WorkoutMark.saidYes,
        ),
        findsOneWidget,
      );
      expect(container.read(workoutsControllerProvider).value, repo.data);
      expect(answers, [true]);
    });

    testWidgets('Not today drops the question and stores nothing', (
      tester,
    ) async {
      final answers = <bool>[];
      await pump(
        tester,
        TodayWorkoutsCard(
          day: monday,
          onAnswered: ({required yes}) => answers.add(yes),
        ),
      );
      await tester.tap(find.byKey(const Key('workoutQuestionNotToday')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('workoutQuestionYes')), findsNothing);
      expect(repo.data.answers, isEmpty);
      expect(answers, [false]);
      // The card itself stays, with no "missed" anywhere.
      expect(find.byKey(const Key('todayWorkoutsCard')), findsOneWidget);
    });

    testWidgets('no question when Health recorded it, or it is not planned '
        'today', (tester) async {
      health.workouts = [workout('tennis', DateTime(2026, 12, 14, 8))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.byKey(const Key('workoutQuestionYes')), findsNothing);
      // Lift has no days: never asked.
      expect(find.textContaining('Did you get Lift'), findsNothing);
    });

    testWidgets('a failed Health read never claims Health has no workout', (
      tester,
    ) async {
      health.fail = true;
      await pump(tester, TodayWorkoutsCard(day: monday));
      // The plan still shows; the question doesn't.
      expect(find.byKey(const Key('workoutRow_tennis')), findsOneWidget);
      expect(find.byKey(const Key('workoutQuestionYes')), findsNothing);
      expect(find.textContaining("doesn't have it"), findsNothing);
    });

    testWidgets('no question while a workout of an unchosen type is today', (
      tester,
    ) async {
      health.workouts = [workout('tableTennis', DateTime(2026, 12, 14, 8))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.byKey(const Key('workoutQuestionYes')), findsNothing);
      expect(find.textContaining('Also today'), findsOneWidget);
    });

    testWidgets('a type that counts toward nothing is asked about, and the '
        'answer counts its workouts', (tester) async {
      health.workouts = [workout('tableTennis', DateTime(2026, 12, 14, 8))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('0 of 3, planned for today'), findsOneWidget);
      expect(
        find.text(WorkoutCopy.newTypeQuestion('Table tennis')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('newWorkoutType-tennis')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1 of 3'), findsOneWidget);
      expect(find.textContaining('Also today'), findsNothing);
      expect(find.byKey(const Key('newWorkoutTypeQuestion')), findsNothing);
    });

    testWidgets('"Not in the plan" ends the question for good', (tester) async {
      health.workouts = [workout('tableTennis', DateTime(2026, 12, 14, 8))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      await tester.tap(find.byKey(const Key('newWorkoutTypeNone')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('newWorkoutTypeQuestion')), findsNothing);
      expect(find.textContaining('Also today'), findsOneWidget);
      expect(repo.data.isLinked('tableTennis'), isTrue);
    });

    testWidgets('only one question at a time', (tester) async {
      // Sunday's unchosen workout waits behind today's planned Tennis.
      health.workouts = [workout('tableTennis', DateTime(2026, 12, 13, 8))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.byKey(const Key('newWorkoutTypeQuestion')), findsNothing);
      await tester.tap(find.byKey(const Key('workoutQuestionNotToday')));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('newWorkoutTypeQuestion')), findsOneWidget);
    });

    testWidgets('Tennis added on the plan counts a recorded tennis workout', (
      tester,
    ) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [lift]));
      await repo.savePlan(
        WorkoutPlan(items: [lift, tennis.copyWith(timesPerWeek: 1)]),
      );
      health.workouts = [workout('tennis', DateTime(2026, 12, 14, 8))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('1 of 1'), findsOneWidget);
      expect(find.textContaining('Also today'), findsNothing);
    });

    testWidgets('a failed save keeps the question and says so', (tester) async {
      final answers = <bool>[];
      await pump(
        tester,
        TodayWorkoutsCard(
          day: monday,
          onAnswered: ({required yes}) => answers.add(yes),
        ),
      );
      repo.failWith = const WorkoutsStorageFailure('disk');
      await tester.tap(find.byKey(const Key('workoutQuestionYes')));
      await tester.pump(const Duration(seconds: 1));
      // Not saved, so not an answer.
      expect(answers, isEmpty);
      expect(find.byKey(const Key('workoutQuestionError')), findsOneWidget);
      expect(find.byKey(const Key('workoutQuestionYes')), findsOneWidget);
    });

    testWidgets('what else was recorded today shows as chips', (tester) async {
      health.workouts = [
        workout('walking', DateTime(2026, 12, 14, 12), minutes: 42),
      ];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('Also today: Walking, 42 min'), findsOneWidget);
    });

    testWidgets('workouts with no plan still show the card', (tester) async {
      repo.data = WorkoutsData.empty;
      health.workouts = [workout('running', DateTime(2026, 12, 12, 7))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.byKey(const Key('todayWorkoutsNoPlan')), findsOneWidget);
    });

    testWidgets('a finished workout from the plan counts as logged by you, '
        'and answers the question (#558)', (tester) async {
      repo.data = repo.data.withSession(session('tennis', monday));
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('1 of 3, 1 you logged'), findsOneWidget);
      expect(find.textContaining('Did you get'), findsNothing);
    });

    testWidgets('one Health recorded too is one workout', (tester) async {
      health.workouts = [workout('tennis', DateTime(2026, 12, 14, 8))];
      repo.data = repo.data.withSession(session('tennis', monday));
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('1 of 3'), findsOneWidget);
    });

    testWidgets('an unfinished one counts nothing yet', (tester) async {
      repo.data = repo.data.withSession(
        session('tennis', monday).copyWith(finishedAt: null),
      );
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.textContaining('0 of 3'), findsOneWidget);
    });

    testWidgets('one whose item left the plan still shows', (tester) async {
      repo.data = WorkoutsData.empty.withSession(session('gone', monday));
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('1 workout this week.'), findsOneWidget);
      expect(find.text('Logged today: Day 1'), findsOneWidget);
    });

    testWidgets('the plan link calls back', (tester) async {
      var opened = 0;
      await pump(
        tester,
        TodayWorkoutsCard(day: monday, onOpenPlan: () => opened++),
      );
      await tester.tap(find.byKey(const Key('todayWorkoutsPlanLink')));
      expect(opened, 1);
    });

    testWidgets('offers no "Dance with Charles", even with a workout: it is '
        'in Share your week only', (tester) async {
      health.workouts = [workout('tennis', DateTime(2026, 12, 14, 9))];
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.byKey(const Key('todayWorkoutsCard')), findsOneWidget);
      expect(find.text('Dance with Charles'), findsNothing);
    });

    testWidgets('shows the progress bar and a skeleton while it reads', (
      tester,
    ) async {
      health.gate = Completer<void>();
      final container = ProviderContainer(
        overrides: [
          workoutsSupportAvailableProvider.overrideWithValue(true),
          workoutsRepositoryProvider.overrideWithValue(repo),
          workoutsHealthKitRepositoryProvider.overrideWithValue(health),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: ShadcnApp(
            theme: steadyTheme,
            home: Scaffold(child: TodayWorkoutsCard(day: monday)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SteadyProgressBar), findsOneWidget);
      expect(find.byType(SteadySkeleton), findsWidgets);
      health.gate!.complete();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SteadyProgressBar), findsNothing);
      expect(find.byKey(const Key('todayWorkoutsCard')), findsOneWidget);
    });

    testWidgets('invalidating the Health read picks up a new workout', (
      tester,
    ) async {
      final container = await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('0 of 3, planned for today'), findsOneWidget);
      health.workouts = [workout('tennis', DateTime(2026, 12, 14, 8))];
      container.invalidate(recordedWorkoutsProvider);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('1 of 3'), findsOneWidget);
      expect(find.byKey(const Key('workoutQuestionYes')), findsNothing);
    });
  });

  group('WeekWorkoutsCard', () {
    testWidgets('rows by day, Other and a list', (tester) async {
      repo.data = repo.data
          .withLink('walking', null)
          .withAnswer(
            WorkoutAnswer(
              date: DateTime(2026, 12, 13),
              planItemId: 'lift',
              answeredAt: DateTime(2026, 12, 13, 21),
            ),
          );
      health.workouts = [
        workout('tennis', DateTime(2026, 12, 12, 9), kcal: 400),
        workout('tennis', DateTime(2026, 12, 14, 8), minutes: 75, kcal: 500),
        workout('walking', DateTime(2026, 12, 14, 12), minutes: 30),
      ];
      await pump(tester, WeekWorkoutsCard(day: monday, onEditPlan: () {}));
      expect(find.text('Workouts this week'), findsOneWidget);
      expect(find.byKey(const Key('weekWorkoutsRow_tennis')), findsOneWidget);
      expect(find.byKey(const Key('weekWorkoutsRow_lift')), findsOneWidget);
      expect(find.byKey(const Key('weekWorkoutsRow_other')), findsOneWidget);
      expect(find.text('Walking'), findsOneWidget);
      expect(
        find.textContaining('Sat, Dec 12, 45 min, 400 cal'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('weekWorkoutsEditPlan')), findsOneWidget);
      expect(find.textContaining('missed'), findsNothing);
    });

    testWidgets('finished workouts from the plan fill their days (#558)', (
      tester,
    ) async {
      repo.data = repo.data
          .withSession(session('tennis', monday))
          .withSession(session('gone', monday, id: 's2'));
      await pump(tester, WeekWorkoutsCard(day: monday));
      for (final row in ['tennis', 'other']) {
        final cells = tester
            .widgetList<WorkoutCell>(
              find.descendant(
                of: find.byKey(Key('weekWorkoutsRow_$row')),
                matching: find.byType(WorkoutCell),
              ),
            )
            .toList();
        // Friday first, so Monday is the fourth.
        expect(cells[3].mark, WorkoutMark.saidYes, reason: row);
        expect(cells[3].count, 1, reason: row);
      }
      expect(find.text('Logged by you'), findsOneWidget);
    });

    testWidgets('unlinked workouts are listed but not in the headline', (
      tester,
    ) async {
      health.workouts = [
        workout('tennis', DateTime(2026, 12, 12, 9)),
        workout('tableTennis', DateTime(2026, 12, 13, 9)),
      ];
      await pump(tester, WeekWorkoutsCard(day: monday));
      expect(find.byKey(const Key('weekWorkoutsRow_other')), findsOneWidget);
    });

    testWidgets('shows nothing with no plan and no workout', (tester) async {
      repo.data = WorkoutsData.empty;
      await pump(tester, WeekWorkoutsCard(day: monday));
      expect(find.byKey(const Key('weekWorkoutsCard')), findsNothing);
    });

    testWidgets('a plan with nothing recorded says so, calmly', (tester) async {
      await pump(tester, WeekWorkoutsCard(day: monday));
      expect(
        find.text('Nothing recorded in Apple Health yet this week.'),
        findsOneWidget,
      );
    });

    testWidgets('an unreadable plan says so', (tester) async {
      repo.failWith = const WorkoutsStorageFailure('disk');
      await pump(tester, WeekWorkoutsCard(day: monday));
      expect(find.byKey(const Key('weekWorkoutsError')), findsOneWidget);
    });
  });

  group('formats', () {
    test('type names and durations', () {
      expect(
        workoutTypeName('traditionalStrengthTraining'),
        'Traditional strength training',
      );
      expect(workoutTypeName('other'), 'Other workout');
      expect(formatWorkoutDuration(42 * 60), '42 min');
      expect(formatWorkoutDuration(65 * 60), '1 h 5 min');
      expect(formatWorkoutDuration(120 * 60), '2 h');
      expect(formatWorkoutDuration(10), '1 min');
      expect(formatThousandsInt(1920), '1,920');
    });
  });

  group('more than seven in a week (#312)', () {
    // Lift is planned 5 times; each test records some of them, two a day
    // on Friday and Monday.
    const planned = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 5);

    List<HealthWorkout> lifts(int n) => [
      // Fri 11 (twice), Sat 12, Sun 13, Mon 14 (twice), Tue 15, Wed 16, ...
      for (var i = 0; i < n; i++)
        workout(
          'traditionalStrengthTraining',
          DateTime(
            2026,
            12,
            const [11, 11, 12, 13, 14, 14, 15, 16, 16][i],
            7 + i,
          ),
        ),
    ];

    setUp(() {
      repo.data = const WorkoutsData(
        plan: WorkoutPlan(items: [planned]),
        links: {'traditionalStrengthTraining': 'lift'},
      );
    });

    test('the rule: a full row of seven, then a number', () {
      expect(isManyWorkouts(7), isFalse);
      expect(isManyWorkouts(8), isTrue);
      expect(workoutManyLabel(8), '8×');
    });

    testWidgets('seven: stones and "of", no number', (tester) async {
      health.workouts = lifts(7);
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.text('7 of 5'), findsOneWidget);
      expect(find.byType(WorkoutStone), findsNWidgets(7));
      expect(find.byKey(const Key('workoutMany_lift')), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Lift: 7 of 5 this week')),
        findsOneWidget,
      );
    });

    testWidgets('eight: one number instead of stones, "planned", no scoring', (
      tester,
    ) async {
      health.workouts = lifts(8);
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(find.byKey(const Key('workoutMany_lift')), findsOneWidget);
      expect(find.text('8×'), findsOneWidget);
      expect(find.text('8 this week, 5 planned'), findsOneWidget);
      expect(find.byType(WorkoutStone), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Lift: 8 this week, 5 planned')),
        findsOneWidget,
      );
      expect(find.textContaining('extra'), findsNothing);
      expect(find.textContaining('over'), findsNothing);
      expect(find.textContaining('missed'), findsNothing);
    });

    testWidgets('a "yes" still adds to the note, and counts toward eight', (
      tester,
    ) async {
      health.workouts = lifts(7);
      repo.data = repo.data.withAnswer(
        WorkoutAnswer(
          date: DateTime(2026, 12, 17),
          planItemId: 'lift',
          answeredAt: DateTime(2026, 12, 17, 21),
        ),
      );
      await pump(tester, TodayWorkoutsCard(day: monday));
      expect(
        find.text('8 this week, 5 planned, 1 you said yes to'),
        findsOneWidget,
      );
    });

    testWidgets('Week: two in a day show their count, an 8th shows 8× by the '
        'name', (tester) async {
      health.workouts = lifts(8);
      await pump(tester, WeekWorkoutsCard(day: monday));
      expect(find.byKey(const Key('weekWorkoutsMany')), findsOneWidget);
      expect(find.text('8×'), findsOneWidget);
      // Fri 11 and Mon 14 hold two each; no other day holds more than one.
      expect(find.text('2'), findsNWidgets(2));
      expect(find.text('3'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('Lift: 8 this week, 5 planned')),
        findsOneWidget,
      );
    });

    testWidgets('Week: seven shows no number by the name, but still a double '
        'day', (tester) async {
      health.workouts = lifts(7);
      await pump(tester, WeekWorkoutsCard(day: monday));
      expect(find.byKey(const Key('weekWorkoutsMany')), findsNothing);
      expect(find.text('2'), findsNWidgets(2));
    });
  });
}

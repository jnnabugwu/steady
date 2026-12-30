import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/testing.dart';
import 'package:workouts_domain/workouts_domain.dart';
import 'package:workouts_presentation/workouts_presentation.dart';

const tennis = PlanItem(id: 'tennis', name: 'Tennis', timesPerWeek: 3);
const lift = PlanItem(id: 'lift', name: 'Lift', timesPerWeek: 2, days: [1, 4]);

/// Saves the plan, but can fail the link writes alone.
class _LinkFailingRepository extends InMemoryWorkoutsRepository {
  Failure? linkFailure;

  @override
  ResultFuture<WorkoutsData> linkWorkoutType(
    String activityType,
    String? planItemId,
  ) async => linkFailure != null
      ? Err(linkFailure!)
      : await super.linkWorkoutType(activityType, planItemId);
}

void main() {
  late InMemoryWorkoutsRepository repo;
  late List<RecordedWorkoutType> recorded;
  late List<DateTime> reads;

  setUp(() {
    repo = InMemoryWorkoutsRepository();
    recorded = [];
    reads = [];
  });

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget screen, {
    bool support = true,
  }) async {
    tester.view.physicalSize = const Size(390, 2400) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        workoutsSupportAvailableProvider.overrideWithValue(support),
        workoutsRepositoryProvider.overrideWithValue(repo),
        workoutsClockProvider.overrideWithValue(
          () => DateTime(2026, 12, 14, 9),
        ),
        workoutTypesReaderProvider.overrideWithValue(({required since}) async {
          reads.add(since);
          return Ok(recorded);
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ShadcnApp(theme: steadyTheme, home: screen),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Finder key(String k) => find.byKey(Key(k));

  group('plan screen', () {
    Widget plan({
      VoidCallback? onSaved,
      WorkoutRemindersChange? reminders,
      WorkoutRemindersRead? readReminders,
      VoidCallback? onCounts,
    }) => WorkoutPlanModule(
      onBack: () {},
      onWhatCountsRequested: onCounts ?? () {},
      onSaved: onSaved,
      onRemindersRead: readReminders,
      onRemindersChanged: reminders,
    );

    testWidgets('an empty plan says so, and the reminders start off', (
      tester,
    ) async {
      final calls = <(bool, bool)>[];
      await pump(
        tester,
        plan(
          reminders: ({required morning, required evening}) async {
            calls.add((morning, evening));
            return true;
          },
        ),
      );
      expect(key('workoutPlanEmpty'), findsOneWidget);
      expect(tester.widget<Switch>(key('workoutMorningSwitch')).value, isFalse);
      expect(tester.widget<Switch>(key('workoutEveningSwitch')).value, isFalse);
      await tester.tap(key('workoutEveningSwitch'));
      await tester.pumpAndSettle();
      expect(calls, [(false, true)]);
      expect(tester.widget<Switch>(key('workoutEveningSwitch')).value, isTrue);
      expect(key('workoutRemindersNotAllowed'), findsNothing);
    });

    testWidgets('the switches start as stored, and a no keeps one off', (
      tester,
    ) async {
      final calls = <(bool, bool)>[];
      await pump(
        tester,
        plan(
          readReminders: () async => (morning: true, evening: false),
          reminders: ({required morning, required evening}) async {
            calls.add((morning, evening));
            return false;
          },
        ),
      );
      expect(tester.widget<Switch>(key('workoutMorningSwitch')).value, isTrue);
      expect(tester.widget<Switch>(key('workoutEveningSwitch')).value, isFalse);
      await tester.tap(key('workoutEveningSwitch'));
      await tester.pumpAndSettle();
      expect(calls, [(true, true)]);
      // Notifications are off: the switch stays off, and the line says so.
      expect(tester.widget<Switch>(key('workoutEveningSwitch')).value, isFalse);
      expect(key('workoutRemindersNotAllowed'), findsOneWidget);
    });

    testWidgets('adds a workout, names it, steps its count and saves', (
      tester,
    ) async {
      var saved = 0;
      final container = await pump(tester, plan(onSaved: () => saved++));
      expect(
        tester.widget<PrimaryButton>(key('workoutSavePlan')).onPressed,
        isNull,
      );
      await tester.tap(key('workoutAdd'));
      await tester.pumpAndSettle();
      // An item with no name can't be saved yet.
      expect(key('workoutNameNeeded'), findsOneWidget);
      final id = container.read(workoutsControllerProvider).value!.plan.items;
      expect(id, isEmpty);
      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Tennis');
      await tester.pumpAndSettle();
      final more = find.byWidgetPredicate(
        (w) => w.key.toString().contains('workoutMore-'),
      );
      await tester.tap(more);
      await tester.pumpAndSettle();
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('3×'), findsOneWidget);
      await tester.tap(key('workoutSavePlan'));
      await tester.pumpAndSettle();
      final items = repo.data.plan.items;
      expect(items.single.name, 'Tennis');
      expect(items.single.timesPerWeek, 3);
      expect(saved, 1);
      expect(key('workoutPlanSaved'), findsOneWidget);
    });

    testWidgets('toggles days, Friday first', (tester) async {
      repo.data = const WorkoutsData(
        plan: WorkoutPlan(items: [tennis, lift]),
        links: {'tennis': 'tennis', 'pickleball': 'tennis'},
      );
      await pump(tester, plan());
      // Friday leads the week's days.
      final friday = tester.getTopLeft(key('workoutDay-lift-5'));
      final monday = tester.getTopLeft(key('workoutDay-lift-1'));
      expect(friday.dx, lessThan(monday.dx));
      await tester.tap(key('workoutDay-lift-3'));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutSavePlan'));
      await tester.pumpAndSettle();
      expect(repo.data.plan.itemById('lift')!.days, [1, 3, 4]);
    });

    testWidgets('stops at five workouts', (tester) async {
      repo.data = WorkoutsData(
        plan: WorkoutPlan(
          items: [
            for (var i = 0; i < 5; i++)
              PlanItem(id: 'i$i', name: 'W$i', timesPerWeek: 1),
          ],
        ),
      );
      await pump(tester, plan());
      expect(key('workoutAdd'), findsNothing);
      expect(key('workoutPlanFull'), findsOneWidget);
    });

    testWidgets('a failed save keeps the draft and shows the failure', (
      tester,
    ) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis]));
      await pump(tester, plan());
      await tester.tap(key('workoutMore-tennis'));
      await tester.pumpAndSettle();
      repo.failWith = const WorkoutsStorageFailure('disk full');
      await tester.tap(key('workoutSavePlan'));
      await tester.pumpAndSettle();
      expect(key('workoutPlanSaveFailed'), findsOneWidget);
      expect(find.textContaining('disk full'), findsOneWidget);
      expect(find.text('4×'), findsOneWidget);
    });

    testWidgets('removing an item and saving drops it', (tester) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis, lift]));
      await pump(tester, plan());
      await tester.tap(key('workoutRemove-lift'));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutSavePlan'));
      await tester.pumpAndSettle();
      expect(repo.data.plan.items.map((i) => i.id), ['tennis']);
    });

    testWidgets('"What counts" opens the links screen', (tester) async {
      var opened = 0;
      await pump(tester, plan(onCounts: () => opened++));
      await tester.tap(key('workoutWhatCounts'));
      expect(opened, 1);
    });
  });

  group('links screen', () {
    Widget links() => WorkoutLinksModule(onBack: () {});

    testWidgets('lists recorded types with counts, and links one', (
      tester,
    ) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis, lift]));
      recorded = const [
        RecordedWorkoutType(activityType: 'tennis', count: 14),
        RecordedWorkoutType(
          activityType: 'traditionalStrengthTraining',
          count: 1,
        ),
      ];
      await pump(tester, links());
      expect(key('workoutLinksScreen'), findsOneWidget);
      expect(find.text('From Apple Health'), findsOneWidget);
      expect(find.text('14 workouts'), findsOneWidget);
      expect(find.text('1 workout'), findsOneWidget);
      // Asked about 90 days.
      expect(DateTime(2026, 12, 14, 9).difference(reads.single).inDays, 90);

      await tester.tap(key('workoutChoice-tennis'));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutPick-tennis'));
      await tester.pumpAndSettle();
      expect(repo.data.links, {'tennis': 'tennis'});

      // The type with no choice yet is now asked once, in "Something new".
      expect(
        find.textContaining('Traditional strength training showed up'),
        findsOneWidget,
      );
      await tester.tap(key('newWorkoutTypeNone'));
      await tester.pumpAndSettle();
      expect(repo.data.links['traditionalStrengthTraining'], isNull);
      expect(repo.data.isLinked('traditionalStrengthTraining'), isTrue);
      expect(find.text('Not in the plan'), findsWidgets);
    });

    testWidgets('dismissing the choice changes nothing', (tester) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis]));
      recorded = const [RecordedWorkoutType(activityType: 'tennis', count: 3)];
      await pump(tester, links());
      await tester.tap(key('workoutChoice-tennis'));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutPickCancel'));
      await tester.pumpAndSettle();
      expect(repo.data.links, isEmpty);
    });

    testWidgets("with no Health workouts, offers Apple's full list", (
      tester,
    ) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis]));
      await pump(tester, links());
      expect(find.text('From Apple’s list'), findsOneWidget);
      expect(key('workoutType-running'), findsOneWidget);
      await tester.ensureVisible(key('workoutChoice-climbing'));
      expect(key('workoutType-climbing'), findsOneWidget);
      await tester.tap(key('workoutChoice-climbing'));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutPick-tennis'));
      await tester.pumpAndSettle();
      expect(repo.data.links, {'climbing': 'tennis'});
    });

    testWidgets('a new type asks once; the answer is kept', (tester) async {
      repo.data = const WorkoutsData(
        plan: WorkoutPlan(items: [tennis]),
        links: {'tennis': 'tennis'},
      );
      recorded = const [
        RecordedWorkoutType(activityType: 'tennis', count: 14),
        RecordedWorkoutType(activityType: 'pickleball', count: 1),
      ];
      final container = await pump(tester, links());
      expect(
        find.text(
          'Pickleball showed up in Apple Health. Does it count toward '
          'anything?',
        ),
        findsOneWidget,
      );
      // Not also in the list below, where it would ask twice.
      expect(key('workoutType-pickleball'), findsNothing);
      await tester.tap(key('newWorkoutTypeNone'));
      await tester.pumpAndSettle();
      expect(repo.data.links, {'tennis': 'tennis', 'pickleball': null});
      expect(key('newWorkoutTypeCard'), findsNothing);
      expect(key('workoutType-pickleball'), findsOneWidget);
      container.invalidate(unlinkedWorkoutTypesProvider);
      expect(
        await container.read(unlinkedWorkoutTypesProvider.future),
        isEmpty,
      );
    });

    testWidgets('a first visit lists every type to choose, with no question', (
      tester,
    ) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis]));
      recorded = const [
        RecordedWorkoutType(activityType: 'tennis', count: 14),
        RecordedWorkoutType(activityType: 'pickleball', count: 1),
      ];
      await pump(tester, links());
      expect(key('newWorkoutTypeCard'), findsNothing);
      expect(key('workoutType-tennis'), findsOneWidget);
      expect(key('workoutType-pickleball'), findsOneWidget);
    });

    testWidgets('with no plan it says to add a workout first', (tester) async {
      recorded = const [RecordedWorkoutType(activityType: 'tennis', count: 3)];
      await pump(tester, links());
      expect(key('workoutLinksNeedPlan'), findsOneWidget);
      expect(
        tester.widget<OutlineButton>(key('workoutChoice-tennis')).onPressed,
        isNull,
      );
    });
  });

  group('setup from Today', () {
    testWidgets('the invite shows for no plan, and "Not now" hides it', (
      tester,
    ) async {
      var opened = 0;
      await pump(
        tester,
        Scaffold(child: WorkoutSetupCard(onPlanRequested: () => opened++)),
      );
      expect(find.text('Plan your workout week'), findsOneWidget);
      await tester.tap(key('workoutSetupPlan'));
      expect(opened, 1);
      await tester.tap(key('workoutSetupNotNow'));
      await tester.pumpAndSettle();
      expect(key('workoutSetupCard'), findsNothing);
    });

    testWidgets('the invite is gone with a plan, or where unsupported', (
      tester,
    ) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis]));
      await pump(
        tester,
        Scaffold(child: WorkoutSetupCard(onPlanRequested: () {})),
      );
      expect(key('workoutSetupCard'), findsNothing);
    });

    testWidgets('the invite is gone where the workout week is not bound', (
      tester,
    ) async {
      await pump(
        tester,
        Scaffold(child: WorkoutSetupCard(onPlanRequested: () {})),
        support: false,
      );
      expect(key('workoutSetupCard'), findsNothing);
    });

    Widget setup({
      required List<String> log,
      WorkoutRemindersChange? reminders,
    }) => WorkoutSetupModule(
      onWorkoutAccessRequested: () async => log.add('access'),
      onFinished: () => log.add('finished'),
      onLeft: () => log.add('left'),
      onRemindersChanged: reminders,
    );

    testWidgets('why, then Health, then a plan with suggested counts', (
      tester,
    ) async {
      recorded = const [
        RecordedWorkoutType(activityType: 'tennis', count: 39),
        RecordedWorkoutType(activityType: 'walking', count: 31),
        RecordedWorkoutType(
          activityType: 'highIntensityIntervalTraining',
          count: 2,
        ),
      ];
      final log = <String>[];
      final calls = <(bool, bool)>[];
      await pump(
        tester,
        setup(
          log: log,
          reminders: ({required morning, required evening}) async {
            calls.add((morning, evening));
            return true;
          },
        ),
      );
      expect(find.text(WorkoutCopy.whyBody), findsOneWidget);
      expect(log, isEmpty, reason: 'Health is not asked before Continue');
      await tester.tap(key('workoutSetupContinue'));
      await tester.pumpAndSettle();
      expect(log, ['access']);
      expect(key('workoutSetupIntro'), findsOneWidget);
      expect(find.text(WorkoutCopy.setupFromHealth), findsOneWidget);
      // No days are asked here.
      expect(find.textContaining('Days'), findsNothing);
      // Tennis: 39 in 90 days is about 3 a week.
      expect(find.text('3×'), findsOneWidget);
      // The reminders are offered, off.
      expect(tester.widget<Switch>(key('workoutMorningSwitch')).value, isFalse);
      expect(tester.widget<Switch>(key('workoutEveningSwitch')).value, isFalse);

      // Drop walking, keep the rest, turn the morning reminder on.
      final walkingRow = find.byWidgetPredicate(
        (w) => w.key.toString().contains('workoutRemove-'),
      );
      await tester.tap(walkingRow.at(1));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutMorningSwitch'));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutSetupSave'));
      await tester.pumpAndSettle();

      expect(repo.data.plan.items.map((i) => i.name), ['Tennis', 'HIIT']);
      final tennisId = repo.data.plan.items.first.id;
      final hiitId = repo.data.plan.items.last.id;
      expect(repo.data.links, {
        'tennis': tennisId,
        'highIntensityIntervalTraining': hiitId,
        // Removed rows are answered, so they aren't asked again.
        'walking': null,
      });
      expect(calls, [(true, false)]);
      expect(log, ['access', 'finished']);
    });

    testWidgets('a removed row typed back in by hand still counts', (
      tester,
    ) async {
      recorded = const [RecordedWorkoutType(activityType: 'tennis', count: 13)];
      await pump(tester, setup(log: []));
      await tester.tap(key('workoutSetupContinue'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) => w.key.toString().contains('workoutRemove-'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(key('workoutAdd'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Tennis');
      await tester.pumpAndSettle();
      await tester.tap(key('workoutSetupSave'));
      await tester.pumpAndSettle();
      expect(repo.data.links, {'tennis': repo.data.plan.items.single.id});
    });

    testWidgets("Health declined still works, from Apple's list", (
      tester,
    ) async {
      final log = <String>[];
      await pump(tester, setup(log: log));
      await tester.tap(key('workoutSetupContinue'));
      await tester.pumpAndSettle();
      expect(find.text(WorkoutCopy.setupFromList), findsOneWidget);
      expect(key('workoutSetupNeedsOne'), findsOneWidget);
      expect(
        tester.widget<PrimaryButton>(key('workoutSetupSave')).onPressed,
        isNull,
      );
      await tester.ensureVisible(key('workoutQuickPick-tennis'));
      await tester.tap(key('workoutQuickPick-tennis'));
      await tester.pumpAndSettle();
      // The pick is a row now, no longer offered.
      expect(key('workoutQuickPick-tennis'), findsNothing);
      await tester.tap(key('workoutSetupSave'));
      await tester.pumpAndSettle();
      expect(repo.data.plan.items.single.name, 'Tennis');
      expect(repo.data.links, {'tennis': repo.data.plan.items.single.id});
      expect(log, ['access', 'finished']);
    });

    testWidgets('a Health sheet that throws is treated as declined', (
      tester,
    ) async {
      await pump(
        tester,
        WorkoutSetupModule(
          onWorkoutAccessRequested: () async => throw StateError('no sheet'),
          onFinished: () {},
          onLeft: () {},
        ),
      );
      await tester.tap(key('workoutSetupContinue'));
      await tester.pumpAndSettle();
      expect(find.text(WorkoutCopy.setupFromList), findsOneWidget);
    });

    testWidgets('Not now leaves without asking Health or saving', (
      tester,
    ) async {
      final log = <String>[];
      await pump(tester, setup(log: log));
      await tester.tap(key('workoutSetupWhyNotNow'));
      expect(log, ['left']);
      expect(repo.data, WorkoutsData.empty);
    });

    testWidgets('a failed save stays on the plan, with the failure', (
      tester,
    ) async {
      final log = <String>[];
      await pump(tester, setup(log: log));
      await tester.tap(key('workoutSetupContinue'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(key('workoutQuickPick-running'));
      await tester.tap(key('workoutQuickPick-running'));
      await tester.pumpAndSettle();
      repo.failWith = const WorkoutsStorageFailure('disk full');
      await tester.tap(key('workoutSetupSave'));
      await tester.pumpAndSettle();
      expect(key('workoutSetupSaveFailed'), findsOneWidget);
      expect(log, ['access']);
    });
  });

  group('setup, when a link write fails', () {
    testWidgets('stays on the plan with the failure, and a retry finishes', (
      tester,
    ) async {
      final linkRepo = _LinkFailingRepository()
        ..linkFailure = const WorkoutsStorageFailure('disk full');
      repo = linkRepo;
      recorded = const [RecordedWorkoutType(activityType: 'tennis', count: 39)];
      final log = <String>[];
      await pump(
        tester,
        WorkoutSetupModule(
          onWorkoutAccessRequested: () async {},
          onFinished: () => log.add('finished'),
          onLeft: () => log.add('left'),
        ),
      );
      await tester.tap(key('workoutSetupContinue'));
      await tester.pumpAndSettle();
      await tester.tap(key('workoutSetupSave'));
      await tester.pumpAndSettle();
      expect(key('workoutSetupSaveFailed'), findsOneWidget);
      expect(log, isEmpty, reason: 'not finished while a link is unwritten');
      expect(key('workoutSetupPlanStep'), findsOneWidget);

      linkRepo.linkFailure = null;
      await tester.tap(key('workoutSetupSave'));
      await tester.pumpAndSettle();
      expect(log, ['finished']);
      expect(repo.data.links.keys, ['tennis']);
    });
  });

  group('settings card', () {
    Widget card({VoidCallback? edit, VoidCallback? counts}) => Scaffold(
      child: WorkoutsSettingsCard(
        onEditPlanRequested: edit ?? () {},
        onWhatCountsRequested: counts ?? () {},
      ),
    );

    testWidgets('summarises the plan and opens both screens', (tester) async {
      repo.data = const WorkoutsData(plan: WorkoutPlan(items: [tennis, lift]));
      var edits = 0;
      var counts = 0;
      await pump(tester, card(edit: () => edits++, counts: () => counts++));
      expect(
        find.textContaining('Tennis 3×, Lift 2× (Mon, Thu).'),
        findsOneWidget,
      );
      await tester.tap(key('workoutsSettingsEdit'));
      await tester.tap(key('workoutsSettingsWhatCounts'));
      expect((edits, counts), (1, 1));
    });

    testWidgets('with no plan, offers to set one up', (tester) async {
      await pump(tester, card());
      expect(find.text('Set up plan'), findsOneWidget);
      expect(
        tester.widget<SteadyLink>(key('workoutsSettingsWhatCounts')).onPressed,
        isNull,
      );
    });

    testWidgets('renders nothing where unsupported', (tester) async {
      await pump(tester, card(), support: false);
      expect(key('workoutsSettingsCard'), findsNothing);
    });
  });
}

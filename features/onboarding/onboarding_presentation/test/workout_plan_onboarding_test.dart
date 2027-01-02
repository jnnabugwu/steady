import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';

import 'helpers/recording_onboarding_repository.dart';

late RecordingOnboardingRepository repository;
late List<(WorkoutPlan, Map<String, String?>)> saved;
late List<(bool, bool)> reminderCalls;
bool remindersAllowed = true;
({bool morning, bool evening})? storedReminders;
bool saveThrows = false;

Future<void> pump(
  WidgetTester tester, {
  required OnboardingRecord record,
  WorkoutSetup setup = WorkoutSetup.empty,
  bool withWorkouts = true,
}) async {
  tester.view
    ..physicalSize = const Size(390 * 3, 844 * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  repository = RecordingOnboardingRepository(record);
  saved = [];
  reminderCalls = [];
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: ProviderContainer.test(
        overrides: [onboardingRepositoryProvider.overrideWithValue(repository)],
      ),
      child: ShadcnApp(
        theme: steadyTheme,
        home: OnboardingModule(
          onFinished: () {},
          onLeft: (_) {},
          onSourceChosen: (_) {},
          onHealthRequested: () async {},
          onConsentRequested: () async => true,
          workouts: withWorkouts
              ? OnboardingWorkouts(
                  load: () async => setup,
                  save: (plan, links) async {
                    if (saveThrows) throw StateError('disk full');
                    saved.add((plan, links));
                  },
                )
              : null,
          onWorkoutRemindersChosen:
              ({required morning, required evening}) async {
                reminderCalls.add((morning, evening));
                return remindersAllowed;
              },
          onWorkoutRemindersRead: () async => storedReminders,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

String timesText(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key('onboardingPlanTimes_$key'))).data!;

const _health = WorkoutSetup(
  suggestions: [
    WorkoutSuggestion(typeCode: 'tennis', count: 39),
    WorkoutSuggestion(typeCode: 'traditionalStrengthTraining', count: 26),
    WorkoutSuggestion(typeCode: 'walking', count: 4),
  ],
);

const _yogaPlan = WorkoutSetup(
  plan: WorkoutPlan(
    items: [PlanItem(id: 'p', name: 'Yoga', timesPerWeek: 2)],
  ),
);

void main() {
  test('suggested times a week: 90 days over 12.9 weeks, "—" under one', () {
    expect(suggestedTimesPerWeek(39), 3);
    expect(suggestedTimesPerWeek(26), 2);
    expect(suggestedTimesPerWeek(6), isNull);
    expect(suggestedTimesPerWeek(500), 7);
    expect(
      workoutTypeName('traditionalStrengthTraining'),
      'Traditional strength training',
    );
    expect(workoutTypeName('martialArts'), 'Martial arts');
  });

  test('About me activities come from the plan and its links', () {
    const plan = WorkoutPlan(
      items: [
        PlanItem(id: 'a', name: 'Tennis', timesPerWeek: 3),
        PlanItem(id: 'b', name: 'Lift', timesPerWeek: 2),
        PlanItem(id: 'c', name: 'Yoga', timesPerWeek: 1),
        PlanItem(id: 'd', name: 'Plyometrics', timesPerWeek: 1),
      ],
    );
    expect(
      activitiesFromPlan(plan, const {
        'tennis': 'a',
        'traditionalStrengthTraining': 'b',
        'walking': null,
      }),
      {
        OnboardingActivity.tennis,
        OnboardingActivity.gym,
        OnboardingActivity.yoga,
        OnboardingActivity.other,
      },
    );
    expect(activitiesFromPlan(WorkoutPlan.empty, const {}), isEmpty);
  });

  testWidgets('screen 4 names workouts and samples the workouts card', (
    tester,
  ) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.health),
    );
    expect(find.textContaining('and workouts on Today'), findsOneWidget);
    for (final (name, line) in OnboardingCopy.healthSampleRows) {
      expect(find.widgetWithText(SteadyRow, name), findsOneWidget);
      expect(find.text(line), findsWidgets);
    }
  });

  testWidgets('screen 5 rows come from Health; "—" is left out; no days', (
    tester,
  ) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
      setup: _health,
    );
    expect(timesText(tester, 'tennis'), '3×');
    expect(timesText(tester, 'walking'), '—');
    expect(
      find.textContaining(RegExp('which days|Monday', caseSensitive: false)),
      findsNothing,
    );

    await tapKey(tester, 'onboardingPlanMore_tennis');
    await tapKey(tester, 'onboardingContinue');

    expect(saved, hasLength(1));
    final (plan, links) = saved.single;
    expect(plan.items.map((i) => (i.name, i.timesPerWeek)), [
      ('Tennis', 4),
      ('Traditional strength training', 2),
    ]);
    expect(plan.items.every((i) => i.days.isEmpty), isTrue);
    expect(links.containsKey('walking'), isTrue);
    expect(links['walking'], isNull);
    expect(links['tennis'], plan.items.first.id);
    // About me's activities are derived from the plan.
    expect(repository.record.aboutMe.activities, {
      OnboardingActivity.tennis,
      OnboardingActivity.gym,
    });
    expect(repository.record.step, OnboardingStep.hardParts);
  });

  testWidgets('without Health the chips make the plan', (tester) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
    );
    expect(find.byKey(const Key('onboardingPlanRow_chip_yoga')), findsNothing);
    await tapKey(tester, 'onboardingOption_yoga');
    expect(
      find.byKey(const Key('onboardingPlanRow_chip_yoga')),
      findsOneWidget,
    );
    await tapKey(tester, 'onboardingContinue');
    expect(saved.single.$1.items.single.name, 'Yoga');
    expect(saved.single.$1.items.single.timesPerWeek, 2);
    expect(repository.record.aboutMe.activities, {OnboardingActivity.yoga});
  });

  testWidgets('a plan holds five, and the chips stop there', (tester) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
    );
    for (final a in ['tennis', 'gym', 'walks', 'runs', 'yoga']) {
      await tapKey(tester, 'onboardingOption_$a');
    }
    expect(find.byKey(const Key('onboardingPlanFull')), findsOneWidget);
  });

  testWidgets('Skip saves no plan', (tester) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
    );
    await tapKey(tester, 'onboardingSkip');
    expect(saved, isEmpty);
    expect(repository.record.step, OnboardingStep.hardParts);
  });

  testWidgets('resuming screen 5 keeps the stored plan', (tester) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
      setup: const WorkoutSetup(
        plan: WorkoutPlan(
          items: [PlanItem(id: 'p', name: 'Tennis', timesPerWeek: 3)],
        ),
        links: {'tennis': 'p'},
        suggestions: [WorkoutSuggestion(typeCode: 'tennis', count: 10)],
      ),
    );
    expect(timesText(tester, 'tennis'), '3×');
  });

  testWidgets('resuming keeps a linked item id, one item for shared links', (
    tester,
  ) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
      setup: const WorkoutSetup(
        plan: WorkoutPlan(
          items: [
            PlanItem(id: 'p', name: 'Strength training', timesPerWeek: 2),
          ],
        ),
        links: {
          'traditionalStrengthTraining': 'p',
          'functionalStrengthTraining': 'p',
        },
        suggestions: [
          WorkoutSuggestion(typeCode: 'traditionalStrengthTraining', count: 26),
          WorkoutSuggestion(typeCode: 'functionalStrengthTraining', count: 26),
        ],
      ),
    );
    await tapKey(tester, 'onboardingContinue');
    final (plan, links) = saved.single;
    expect(plan.items.map((i) => i.id), ['p']);
    expect(links['traditionalStrengthTraining'], 'p');
    expect(links['functionalStrengthTraining'], 'p');
  });

  testWidgets('a stored linked item stays when Health suggests nothing', (
    tester,
  ) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
      setup: const WorkoutSetup(
        plan: WorkoutPlan(
          items: [PlanItem(id: 'p', name: 'Tennis', timesPerWeek: 3)],
        ),
        links: {'tennis': 'p'},
      ),
    );
    expect(
      find.byKey(const Key('onboardingPlanRow_chip_tennis')),
      findsOneWidget,
    );
    await tapKey(tester, 'onboardingContinue');
    final (plan, links) = saved.single;
    expect(plan.items.single.id, 'p');
    expect(links['tennis'], 'p');
  });

  testWidgets('Health defaults never push the plan past five', (tester) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
      setup: const WorkoutSetup(
        suggestions: [
          WorkoutSuggestion(typeCode: 'tennis', count: 40),
          WorkoutSuggestion(typeCode: 'walking', count: 40),
          WorkoutSuggestion(typeCode: 'running', count: 40),
          WorkoutSuggestion(typeCode: 'cycling', count: 40),
          WorkoutSuggestion(typeCode: 'swimming', count: 40),
          WorkoutSuggestion(typeCode: 'yoga', count: 40),
        ],
        plan: WorkoutPlan(
          items: [PlanItem(id: 'own', name: 'Plyometrics', timesPerWeek: 1)],
        ),
      ),
    );
    await tapKey(tester, 'onboardingContinue');
    final (plan, _) = saved.single;
    expect(plan.items.length, lessThanOrEqualTo(workoutPlanMaxItems));
    // The stored item comes first.
    expect(plan.items.any((i) => i.id == 'own'), isTrue);
  });

  testWidgets('an answered activity a Health row covers is not a second row', (
    tester,
  ) async {
    await pump(
      tester,
      record: const OnboardingRecord(
        step: OnboardingStep.week,
        aboutMe: AboutMe(activities: {OnboardingActivity.tennis}),
      ),
      setup: _health,
    );
    expect(
      find.byKey(const Key('onboardingPlanRow_chip_tennis')),
      findsNothing,
    );
    await tapKey(tester, 'onboardingContinue');
    expect(
      saved.single.$1.items.where((i) => i.name == 'Tennis'),
      hasLength(1),
    );
  });

  testWidgets('a failed plan save says so and stays on screen 5', (
    tester,
  ) async {
    saveThrows = true;
    addTearDown(() => saveThrows = false);
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
      setup: _health,
    );
    await tapKey(tester, 'onboardingContinue');
    expect(tester.takeException(), isA<StateError>());
    expect(find.byKey(const Key('onboardingSaveFailed')), findsOneWidget);
    expect(repository.record.step, OnboardingStep.week);
  });

  test('screen 4 does not say workouts are never saved', () {
    expect(OnboardingCopy.healthReason, isNot(contains('never saves')));
    expect(OnboardingCopy.healthReason, contains('doesn’t keep the numbers'));
  });

  testWidgets('screen 9 shows both reminder switches off only with a plan', (
    tester,
  ) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.firstWeek),
      setup: _yogaPlan,
    );
    final morning = find.byKey(const Key('onboardingReminderMorning'));
    final evening = find.byKey(const Key('onboardingReminderEvening'));
    expect(tester.widget<Switch>(morning).value, isFalse);
    expect(tester.widget<Switch>(evening).value, isFalse);
    await tester.tap(morning);
    await tester.pumpAndSettle();
    expect(reminderCalls, [(true, false)]);
    expect(tester.widget<Switch>(morning).value, isTrue);
  });

  testWidgets('screen 9 shows the reminders as stored, coming back to it', (
    tester,
  ) async {
    storedReminders = (morning: false, evening: true);
    addTearDown(() => storedReminders = null);
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.firstWeek),
      setup: _yogaPlan,
    );
    final morning = find.byKey(const Key('onboardingReminderMorning'));
    final evening = find.byKey(const Key('onboardingReminderEvening'));
    expect(tester.widget<Switch>(morning).value, isFalse);
    expect(tester.widget<Switch>(evening).value, isTrue);
    await tester.tap(morning);
    await tester.pumpAndSettle();
    expect(reminderCalls, [(true, true)]);
  });

  testWidgets('screen 9 has no reminders without a plan', (tester) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.firstWeek),
    );
    expect(find.byKey(const Key('onboardingReminderMorning')), findsNothing);
  });

  testWidgets('screen 9 has no reminders where there is no workout week', (
    tester,
  ) async {
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.firstWeek),
      setup: _yogaPlan,
      withWorkouts: false,
    );
    expect(find.byKey(const Key('onboardingReminderMorning')), findsNothing);
  });

  testWidgets('a reminder notifications refuse stays off, quietly', (
    tester,
  ) async {
    remindersAllowed = false;
    addTearDown(() => remindersAllowed = true);
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.firstWeek),
      setup: _yogaPlan,
    );
    final evening = find.byKey(const Key('onboardingReminderEvening'));
    await tester.tap(evening);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(evening).value, isFalse);
    expect(
      find.byKey(const Key('onboardingRemindersNotAllowed')),
      findsOneWidget,
    );
  });

  testWidgets('About me shows plan-set activities instead of chips', (
    tester,
  ) async {
    final repo = RecordingOnboardingRepository(
      const OnboardingRecord(
        completed: true,
        aboutMe: AboutMe(activities: {OnboardingActivity.tennis}),
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: ProviderContainer.test(
          overrides: [onboardingRepositoryProvider.overrideWithValue(repo)],
        ),
        child: ShadcnApp(
          theme: steadyTheme,
          home: AboutMeModule(
            onBack: () {},
            onAboutMeChanged: () {},
            planActivities: const {OnboardingActivity.tennis},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aboutMeActivitiesFromPlan')), findsOneWidget);
    expect(find.byKey(const Key('aboutMeOption_yoga')), findsNothing);
  });

  testWidgets('a stored item keeps its days and the workouts inside it', (
    tester,
  ) async {
    const lift = PlanItem(
      id: 'p',
      name: 'Yoga',
      timesPerWeek: 2,
      days: [DateTime.monday],
      workouts: [PlanWorkout(id: 'd1', name: 'Day 1')],
    );
    await pump(
      tester,
      record: const OnboardingRecord(step: OnboardingStep.week),
      setup: const WorkoutSetup(plan: WorkoutPlan(items: [lift])),
    );
    await tapKey(tester, 'onboardingContinue');
    expect(saved.single.$1.items, [lift]);
  });
}

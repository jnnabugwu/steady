// Screens 9 and 10 where there are weekly promises (#403).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:workouts_domain/workouts_domain.dart';

import 'helpers/recording_onboarding_repository.dart';

void main() {
  late RecordingOnboardingRepository repository;
  late List<String> saved;
  late List<ReminderTime> turnedOn;
  late int turnedOff;
  late int finished;
  late bool saves;
  late bool allowed;
  String? made;

  setUp(() {
    saved = [];
    turnedOn = [];
    turnedOff = 0;
    finished = 0;
    saves = true;
    allowed = true;
    made = null;
  });

  Future<void> pump(
    WidgetTester tester,
    OnboardingStep step, {
    double textScale = 1,
    bool plan = false,
  }) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    repository = RecordingOnboardingRepository(OnboardingRecord(step: step));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [onboardingRepositoryProvider.overrideWithValue(repository)],
        child: ShadcnApp(
          theme: steadyTheme,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: OnboardingModule(
                onFinished: () => finished++,
                onLeft: (_) {},
                onSourceChosen: (_) {},
                onHealthRequested: () async {},
                onConsentRequested: () async => true,
                workouts: plan
                    ? OnboardingWorkouts(
                        load: () async => const WorkoutSetup(
                          plan: WorkoutPlan(
                            items: [
                              PlanItem(id: 'a', name: 'Yoga', timesPerWeek: 2),
                            ],
                          ),
                        ),
                        save: (_, _) async {},
                      )
                    : null,
                onWorkoutRemindersChosen: ({
                  required morning,
                  required evening,
                }) async => true,
                promise: OnboardingPromise(
                  suggestions: const ['Walk after dinner', 'Water first'],
                  maxLength: 80,
                  load: () async => made,
                  save: (text) async {
                    saved.add(text);
                    return saves;
                  },
                  reminder: OnboardingReminder(
                    readTime: () async => (hour: 20, minute: 30),
                    turnOn: (time) async {
                      turnedOn.add(time);
                      return allowed;
                    },
                    turnOff: () async => turnedOff++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder byKey(String key) => find.byKey(Key(key));

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(byKey(key));
    await tester.tap(byKey(key));
    await tester.pumpAndSettle();
  }

  bool canContinue(WidgetTester tester) =>
      tester.widget<PrimaryButton>(byKey('onboardingContinue')).onPressed !=
      null;

  group('screen 9', () {
    testWidgets('a suggestion becomes the promise', (tester) async {
      await pump(tester, OnboardingStep.firstWeek);
      expect(find.text(OnboardingCopy.promiseTitle), findsOneWidget);
      expect(canContinue(tester), isFalse);

      await tap(tester, 'onboardingPromise_1');
      await tap(tester, 'onboardingContinue');

      expect(saved, ['Water first']);
      expect(find.text(OnboardingCopy.cairnTitle), findsOneWidget);
    });

    testWidgets('so do their own words, trimmed; blank ones do not', (
      tester,
    ) async {
      await pump(tester, OnboardingStep.firstWeek);
      await tester.enterText(byKey('onboardingPromiseField'), '   ');
      await tester.pump();
      expect(canContinue(tester), isFalse);

      await tester.enterText(byKey('onboardingPromiseField'), ' Read a page ');
      await tester.pump();
      await tap(tester, 'onboardingContinue');
      expect(saved, ['Read a page']);
    });

    testWidgets('skip makes none and moves on', (tester) async {
      await pump(tester, OnboardingStep.firstWeek);
      await tap(tester, 'onboardingSkip');

      expect(saved, isEmpty);
      expect(find.text(OnboardingCopy.cairnTitle), findsOneWidget);
    });

    testWidgets('one that could not be saved stays, and says so', (
      tester,
    ) async {
      saves = false;
      await pump(tester, OnboardingStep.firstWeek);
      await tap(tester, 'onboardingPromise_0');
      await tap(tester, 'onboardingContinue');

      expect(find.text(OnboardingCopy.promiseTitle), findsOneWidget);
      expect(find.text(OnboardingCopy.saveFailed), findsOneWidget);
      expect(repository.record.step, OnboardingStep.firstWeek);
    });

    testWidgets('resuming shows the promise already made', (tester) async {
      made = 'Water first';
      await pump(tester, OnboardingStep.firstWeek);
      expect(canContinue(tester), isTrue);
      expect(find.text('Water first'), findsNWidgets(2));
    });
  });

  group('screen 10', () {
    testWidgets('the reminder starts on, and is asked for only on finishing', (
      tester,
    ) async {
      await pump(tester, OnboardingStep.cairn);
      expect(
        tester.widget<Switch>(byKey('onboardingEveningReminder')).value,
        isTrue,
      );
      expect(byKey('onboardingEveningReminderTime'), findsOneWidget);
      expect(turnedOn, isEmpty);

      await tap(tester, 'onboardingContinue');
      expect(turnedOn, [(hour: 20, minute: 30)]);
      expect(finished, 1);
      expect(repository.record.completed, isTrue);
    });

    testWidgets('switched off, nothing is asked', (tester) async {
      await pump(tester, OnboardingStep.cairn);
      await tap(tester, 'onboardingEveningReminder');
      expect(byKey('onboardingEveningReminderTime'), findsNothing);

      await tap(tester, 'onboardingContinue');
      expect(turnedOn, isEmpty);
      expect(turnedOff, 1);
      expect(finished, 1);
    });

    testWidgets('a no from iOS says so once, then lets them finish', (
      tester,
    ) async {
      allowed = false;
      await pump(tester, OnboardingStep.cairn);
      await tap(tester, 'onboardingContinue');

      expect(finished, 0);
      expect(
        tester.widget<Switch>(byKey('onboardingEveningReminder')).value,
        isFalse,
      );
      expect(byKey('onboardingEveningReminderNotAllowed'), findsOneWidget);

      await tap(tester, 'onboardingContinue');
      expect(finished, 1);
      expect(turnedOn, hasLength(1));
    });

    testWidgets('has the workout reminders with a plan, resumed here too', (
      tester,
    ) async {
      await pump(tester, OnboardingStep.cairn, plan: true);
      expect(byKey('onboardingReminderMorning'), findsOneWidget);
    });
  });

  for (final step in [OnboardingStep.firstWeek, OnboardingStep.cairn]) {
    testWidgets('${step.name} reads at twice the text size', (tester) async {
      await pump(tester, step, textScale: 2, plan: true);
      expect(tester.takeException(), isNull);
    });
  }
}

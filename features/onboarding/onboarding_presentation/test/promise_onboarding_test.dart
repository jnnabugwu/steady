// Screens 9 and 10 where there are weekly promises (#403).
import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:onboarding_presentation/src/onboarding_widgets.dart';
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
  late List<CheckInStatus> checkedIn;
  CheckInStatus? today;
  late Future<bool> Function() checkInSaves;

  setUp(() {
    saved = [];
    turnedOn = [];
    turnedOff = 0;
    finished = 0;
    saves = true;
    allowed = true;
    made = null;
    checkedIn = [];
    today = null;
    checkInSaves = () async => true;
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
                  checkIn: OnboardingCheckIn(
                    load: () async => today,
                    save: (status) {
                      checkedIn.add(status);
                      return checkInSaves();
                    },
                    label: (status, {required promised}) => switch (status) {
                      CheckInStatus.logged =>
                        promised ? 'Kept it' : 'Went well',
                      CheckInStatus.partial => 'Partly',
                      CheckInStatus.skipped => 'Not today',
                    },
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

  group("screen 10's check-in (#512)", () {
    List<OnboardingStone> stones(WidgetTester tester) =>
        tester.widget<OnboardingCairn>(byKey('onboardingFinalCairn')).stones;
    bool selected(WidgetTester tester, CheckInStatus status) => tester
        .widget<OnboardingChip>(byKey('onboardingCheckIn_${status.name}'))
        .selected;

    for (final status in CheckInStatus.values) {
      testWidgets('${status.name} is saved at once and places a full stone', (
        tester,
      ) async {
        await pump(tester, OnboardingStep.cairn);
        expect(stones(tester).last, OnboardingStone.pending);

        await tap(tester, 'onboardingCheckIn_${status.name}');

        expect(checkedIn, [status]);
        expect(stones(tester).last, OnboardingStone.placed);
        expect(selected(tester, status), isTrue);
        expect(find.text(OnboardingCopy.cairnToday), findsOneWidget);
        expect(finished, 0);
      });
    }

    testWidgets('once answered, the reminder says it starts tomorrow', (
      tester,
    ) async {
      await pump(tester, OnboardingStep.cairn);
      expect(find.text(OnboardingCopy.eveningReminderDetail), findsOneWidget);
      await tap(tester, 'onboardingCheckIn_logged');
      expect(find.text(OnboardingCopy.eveningReminderTomorrow), findsOneWidget);
    });

    testWidgets('finishing without an answer saves none', (tester) async {
      await pump(tester, OnboardingStep.cairn);
      await tap(tester, 'onboardingContinue');
      expect(checkedIn, isEmpty);
      expect(finished, 1);
    });

    testWidgets('an answer can be changed; the same one is not saved twice', (
      tester,
    ) async {
      await pump(tester, OnboardingStep.cairn);
      await tap(tester, 'onboardingCheckIn_skipped');
      await tap(tester, 'onboardingCheckIn_skipped');
      await tap(tester, 'onboardingCheckIn_logged');
      expect(checkedIn, [CheckInStatus.skipped, CheckInStatus.logged]);
      expect(selected(tester, CheckInStatus.skipped), isFalse);
    });

    testWidgets('with a promise it names it, and the first answer is Kept it', (
      tester,
    ) async {
      made = 'Water first';
      await pump(tester, OnboardingStep.cairn);
      expect(find.text('Your promise: Water first'), findsOneWidget);
      expect(find.text('Kept it'), findsOneWidget);
    });

    testWidgets('without one, it is Went well', (tester) async {
      await pump(tester, OnboardingStep.cairn);
      expect(byKey('onboardingCheckInPromise'), findsNothing);
      expect(find.text('Went well'), findsOneWidget);
    });

    testWidgets('a day already answered shows its answer', (tester) async {
      today = CheckInStatus.partial;
      await pump(tester, OnboardingStep.cairn);
      expect(selected(tester, CheckInStatus.partial), isTrue);
      expect(stones(tester).last, OnboardingStone.placed);
    });

    testWidgets('a failed save says so, leaves no stone, and finishing works', (
      tester,
    ) async {
      checkInSaves = () async => false;
      await pump(tester, OnboardingStep.cairn);
      await tap(tester, 'onboardingCheckIn_logged');
      expect(find.text(OnboardingCopy.checkInSaveFailed), findsOneWidget);
      expect(stones(tester).last, OnboardingStone.pending);
      expect(selected(tester, CheckInStatus.logged), isFalse);

      await tap(tester, 'onboardingContinue');
      expect(finished, 1);
    });

    testWidgets('nothing else can be tapped while it saves', (tester) async {
      final saving = Completer<bool>();
      checkInSaves = () => saving.future;
      await pump(tester, OnboardingStep.cairn);
      await tap(tester, 'onboardingCheckIn_logged');
      await tap(tester, 'onboardingCheckIn_partial');
      expect(checkedIn, [CheckInStatus.logged]);
      expect(canContinue(tester), isFalse);

      saving.complete(true);
      await tester.pumpAndSettle();
      expect(canContinue(tester), isTrue);
    });
  });

  for (final step in [OnboardingStep.firstWeek, OnboardingStep.cairn]) {
    testWidgets('${step.name} reads at twice the text size', (tester) async {
      await pump(tester, step, textScale: 2, plan: true);
      expect(tester.takeException(), isNull);
    });
  }
}

import 'package:analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

void main() {
  group('AnalyticsEvent', () {
    test('every property is a label, a yes/no or a count', () {
      final events = [
        AnalyticsEvent.healthConnected(steps: true, caloriesEaten: false),
        AnalyticsEvent.checkInLogged(status: 'partial'),
        for (final from in WorkoutPlanSource.values)
          AnalyticsEvent.workoutPlanSaved(items: 3, from: from),
        AnalyticsEvent.workoutAnswered(yes: true),
        for (final source in WorkoutLogSource.values)
          AnalyticsEvent.workoutLogged(
            from: WorkoutLogFrom.addSheet,
            source: source,
            minutes: true,
          ),
        AnalyticsEvent.mealSaved(items: 3, from: MealSavedFrom.edit),
        AnalyticsEvent.mealLogged(
          items: 3,
          portion: MealPortionLabel.oneAndHalf,
          from: MealLogFrom.chip,
        ),
        AnalyticsEvent.workoutRemindersChanged(morning: true, evening: false),
        for (final how in PromiseSave.values)
          AnalyticsEvent.promiseSaved(how: how),
        for (final from in ReminderAnsweredFrom.values)
          AnalyticsEvent.checkInReminderAnswered(on: true, from: from),
        AnalyticsEvent.pdfImported(days: 7, sample: false),
        AnalyticsEvent.pdfImportFailed(stage: PdfImportStage.save),
        for (final method in FoodLogMethod.values)
          AnalyticsEvent.foodLogged(method: method, items: 3, edited: true),
        for (final reason in CoachAvailabilityReason.values)
          AnalyticsEvent.coachAvailability(reason: reason),
        AnalyticsEvent.cravingFlowFinished,
        for (final source in onboardingSourceCodes)
          AnalyticsEvent.onboardingSource(source: source),
        for (final step in onboardingStepCodes)
          AnalyticsEvent.onboardingExited(step: step),
        for (final step in onboardingStepCodes.difference({'unknown'}))
          AnalyticsEvent.onboardingStepViewed(step: step),
        AnalyticsEvent.onboardingFinished,
        for (final screen in AnalyticsScreen.values) ...[
          AnalyticsEvent.screenViewed(screen),
          AnalyticsEvent.screenLeft(
            screen: screen,
            seconds: 12,
            backgrounded: true,
          ),
        ],
        for (final button in AnalyticsButton.values)
          AnalyticsEvent.buttonTapped(button),
        for (final from in CoachEntry.values) ...[
          AnalyticsEvent.paywallClosed(from: from, subscribed: false),
          AnalyticsEvent.coachConsentClosed(from: from, given: true),
          AnalyticsEvent.foodEstimateConsentClosed(from: from, given: false),
        ],
        AnalyticsEvent.coachSessionEnded(kind: 'chat', messages: 3),
        for (final outcome in storyShareOutcomes)
          AnalyticsEvent.storyShared(
            outcome: outcome,
            eaten: true,
            health: false,
            weight: true,
          ),
        for (final app in storyShareApps)
          AnalyticsEvent.storyShared(
            outcome: 'shared',
            app: app,
            eaten: true,
            health: true,
            weight: true,
          ),
        AnalyticsEvent.coachSessionEnded(
          kind: 'weekly',
          messages: 5,
          topicsReached: 3,
          topics: 4,
        ),
      ];
      for (final event in events) {
        for (final value in event.properties.values) {
          expect(value, anyOf(isA<String>(), isA<bool>(), isA<int>()));
        }
      }
    });

    test('names and properties are the ones PostHog receives', () {
      expect(
        AnalyticsEvent.checkInLogged(status: 'skipped'),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'check_in_logged')
            .having((e) => e.properties, 'properties', {'status': 'skipped'}),
      );
      expect(
        AnalyticsEvent.coachAvailability(
          reason: CoachAvailabilityReason.deviceNotVerified,
        ).properties,
        {'available': false, 'reason': 'deviceNotVerified'},
      );
      expect(
        AnalyticsEvent.healthConnected(
          steps: true,
          caloriesEaten: false,
        ).properties,
        {'steps': true, 'calories_eaten': false},
      );
      expect(
        AnalyticsEvent.pdfImportFailed(stage: PdfImportStage.parse).properties,
        {'stage': 'parse'},
      );
      expect(
        AnalyticsEvent.foodLogged(
          method: FoodLogMethod.voice,
          items: 4,
          edited: false,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'food_logged')
            .having((e) => e.properties, 'properties', {
              'method': 'voice',
              'items': 4,
              'edited': false,
            }),
      );
      expect(
        AnalyticsEvent.workoutPlanSaved(
          items: 3,
          from: WorkoutPlanSource.onboarding,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'workout_plan_saved')
            .having((e) => e.properties, 'properties', {
              'items': 3,
              'from': 'onboarding',
            }),
      );
      expect(
        AnalyticsEvent.stickerCopied(sticker: 'justHim', way: 'copy'),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'sticker_copied')
            .having((e) => e.properties, 'properties', {
              'sticker': 'justHim',
              'way': 'copy',
            }),
      );
      expect(
        AnalyticsEvent.mealSaved(items: 3, from: MealSavedFrom.createMeal),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'meal_saved')
            .having((e) => e.properties, 'properties', {
              'items': 3,
              'from': 'createMeal',
            }),
      );
      expect(
        AnalyticsEvent.mealLogged(
          items: 2,
          portion: MealPortionLabel.half,
          from: MealLogFrom.list,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'meal_logged')
            .having((e) => e.properties, 'properties', {
              'items': 2,
              'portion': 'half',
              'from': 'list',
            }),
      );
      expect(
        AnalyticsEvent.promiseSaved(how: PromiseSave.kept),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'promise_saved')
            .having((e) => e.properties, 'properties', {'how': 'kept'}),
      );
      expect(
        AnalyticsEvent.workoutAnswered(yes: false),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'workout_answered')
            .having((e) => e.properties, 'properties', {'yes': false}),
      );
      expect(
        AnalyticsEvent.workoutLogged(
          from: WorkoutLogFrom.addSheet,
          source: WorkoutLogSource.recorded,
          minutes: false,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'workout_logged')
            .having((e) => e.properties, 'properties', {
              'from': 'addSheet',
              'source': 'recorded',
              'minutes': false,
            }),
      );
      expect(
        AnalyticsEvent.workoutRemindersChanged(morning: false, evening: true),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'workout_reminders_changed')
            .having((e) => e.properties, 'properties', {
              'morning': false,
              'evening': true,
            }),
      );
      expect(
        AnalyticsEvent.checkInReminderAnswered(
          on: false,
          from: ReminderAnsweredFrom.today,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'checkin_reminder_answered')
            .having((e) => e.properties, 'properties', {
              'on': false,
              'from': 'today',
            }),
      );
      expect(
        AnalyticsEvent.onboardingSource(source: 'appStore'),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'onboarding_source')
            .having((e) => e.properties, 'properties', {'source': 'appStore'}),
      );
      expect(AnalyticsEvent.onboardingExited(step: null).properties, {
        'step': 'unknown',
      });
      expect(
        AnalyticsEvent.onboardingExited(step: 'meetCoach'),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'onboarding_exited')
            .having((e) => e.properties, 'properties', {'step': 'meetCoach'}),
      );
    });

    test('screens, buttons and the coach loop name fixed codes only', () {
      final viewed = AnalyticsEvent.screenViewed(AnalyticsScreen.checkIn);
      expect(viewed.name, 'screen_viewed');
      expect(viewed.screenName, 'checkIn');
      expect(viewed.properties, {'screen': 'checkIn'});
      expect(
        AnalyticsEvent.buttonTapped(AnalyticsButton.talkNow).screenName,
        isNull,
      );
      expect(
        AnalyticsEvent.screenLeft(
          screen: AnalyticsScreen.today,
          seconds: 42,
          backgrounded: false,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'screen_left')
            .having((e) => e.properties, 'properties', {
              'screen': 'today',
              'seconds': 42,
              'backgrounded': false,
            }),
      );
      expect(
        AnalyticsEvent.buttonTapped(AnalyticsButton.startCraving),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'button_tapped')
            .having((e) => e.properties, 'properties', {
              'button': 'startCraving',
            }),
      );
      expect(
        AnalyticsEvent.paywallClosed(
          from: CoachEntry.talkNow,
          subscribed: true,
        ).properties,
        {'from': 'talkNow', 'subscribed': true},
      );
      expect(
        AnalyticsEvent.coachConsentClosed(
          from: CoachEntry.onboarding,
          given: false,
        ).properties,
        {'from': 'onboarding', 'given': false},
      );
      expect(
        AnalyticsEvent.foodEstimateConsentClosed(
          from: CoachEntry.foodEstimate,
          given: true,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'food_estimate_consent_closed')
            .having((e) => e.properties, 'properties', {
              'from': 'foodEstimate',
              'given': true,
            }),
      );
      expect(AnalyticsEvent.onboardingStepViewed(step: 'health').properties, {
        'step': 'health',
      });
      expect(AnalyticsEvent.onboardingFinished.name, 'onboarding_finished');
      expect(
        AnalyticsEvent.storyShared(
          outcome: 'shared',
          app: 'instagram',
          eaten: true,
          health: false,
          weight: true,
        ),
        isA<AnalyticsEvent>()
            .having((e) => e.name, 'name', 'story_shared')
            .having((e) => e.properties, 'properties', {
              'outcome': 'shared',
              'app': 'instagram',
              'eaten': true,
              'health': false,
              'weight': true,
              'promise': false,
              'dance': 'none',
              'week': 'this',
            }),
      );
      expect(
        AnalyticsEvent.storyShared(
          outcome: 'shared',
          eaten: true,
          health: true,
          weight: false,
          dance: 'hop',
        ).properties['dance'],
        'hop',
      );
      expect(
        () => AnalyticsEvent.storyShared(
          outcome: 'shared',
          eaten: true,
          health: true,
          weight: false,
          dance: 'moonwalk',
        ),
        throwsA(isA<AssertionError>()),
      );
      expect(
        AnalyticsEvent.storyShared(
          outcome: 'shared',
          eaten: true,
          health: true,
          weight: false,
          week: 'last',
        ).properties['week'],
        'last',
      );
      expect(
        () => AnalyticsEvent.storyShared(
          outcome: 'shared',
          eaten: true,
          health: true,
          weight: false,
          week: '2026-12-18',
        ),
        throwsA(isA<AssertionError>()),
      );
      expect(
        AnalyticsEvent.storyShared(
          outcome: 'cancelled',
          eaten: false,
          health: false,
          weight: false,
        ).properties,
        {
          'outcome': 'cancelled',
          'eaten': false,
          'health': false,
          'weight': false,
          'promise': false,
          'dance': 'none',
          'week': 'this',
        },
      );
      // Only a fixed label, never the app's own identifier.
      expect(
        () => AnalyticsEvent.storyShared(
          outcome: 'shared',
          app: 'com.burbn.instagram.shareextension',
          eaten: true,
          health: true,
          weight: true,
        ),
        throwsA(isA<AssertionError>()),
      );
    });

    test('a screen left open over a day reports a day', () {
      expect(
        AnalyticsEvent.screenLeft(
          screen: AnalyticsScreen.week,
          seconds: 999999,
          backgrounded: true,
        ).properties['seconds'],
        maxScreenSeconds,
      );
    });

    test('a chat session leaves out the weekly topics', () {
      expect(
        AnalyticsEvent.coachSessionEnded(kind: 'chat', messages: 2).properties,
        {'kind': 'chat', 'messages': 2},
      );
      expect(
        AnalyticsEvent.coachSessionEnded(
          kind: 'weekly',
          messages: 6,
          topicsReached: 4,
          topics: 4,
        ).properties,
        {'kind': 'weekly', 'messages': 6, 'topics_reached': 4, 'topics': 4},
      );
      expect(
        () => AnalyticsEvent.coachSessionEnded(kind: 'therapy', messages: 1),
        throwsA(isA<AssertionError>()),
      );
    });

    test('the onboarding codes are fixed', () {
      expect(onboardingSourceCodes, {
        'friend',
        'instagram',
        'reddit',
        'appStore',
        'tiktok',
        'founder',
        'other',
      });
      // The ten screens, and `unknown`.
      expect(onboardingStepCodes, hasLength(11));
      expect(onboardingStepCodes, contains('unknown'));
    });

    test('an unknown onboarding source or step fails in debug', () {
      expect(
        () => AnalyticsEvent.onboardingSource(source: 'my sister Ana'),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => AnalyticsEvent.onboardingExited(step: 'screen 4'),
        throwsA(isA<AssertionError>()),
      );
      expect(
        () => AnalyticsEvent.onboardingStepViewed(step: 'unknown'),
        throwsA(isA<AssertionError>()),
      );
    });

    test('the Groups events carry no name, code or ID', () {
      expect(AnalyticsEvent.groupCreated().name, 'group_created');
      expect(AnalyticsEvent.groupCreated().properties, isEmpty);
      expect(AnalyticsEvent.groupLeft().name, 'group_left');
      expect(AnalyticsEvent.groupLeft().properties, isEmpty);
      expect(AnalyticsEvent.stickerUnlocked().name, 'sticker_unlocked');
      expect(AnalyticsEvent.stickerUnlocked().properties, isEmpty);
      for (final carried in WaveSentWith.values) {
        final wave = AnalyticsEvent.waveSent(carried: carried);
        expect(wave.name, 'wave_sent');
        expect(wave.properties, {'with': carried.name});
      }
      for (final how in GroupJoinedWith.values) {
        final joined = AnalyticsEvent.groupJoined(how: how);
        expect(joined.name, 'group_joined');
        expect(joined.properties, {'with': how.name});
      }
    });

    test('a purchase, an estimate and a notification are labels only', () {
      for (final what in PurchaseAttempt.values) {
        for (final why in PurchaseNotFinishedReason.values) {
          final event = AnalyticsEvent.purchaseNotFinished(
            what: what,
            why: why,
          );
          expect(event.name, 'purchase_not_finished');
          expect(event.properties, {'what': what.name, 'reason': why.name});
        }
      }
      final started = AnalyticsEvent.foodEstimateStarted(photo: true);
      expect(started.name, 'food_estimate_started');
      expect(started.properties, {'photo': true});
      for (final result in FoodEstimateResult.values) {
        final event = AnalyticsEvent.foodEstimateFinished(
          photo: false,
          result: result,
        );
        expect(event.name, 'food_estimate_finished');
        expect(event.properties, {'photo': false, 'result': result.name});
      }
      for (final kind in NotificationKind.values) {
        final event = AnalyticsEvent.notificationOpened(kind: kind);
        expect(event.name, 'notification_opened');
        expect(event.properties, {'kind': kind.name});
      }
    });

    test('an unknown check-in status fails in debug', () {
      expect(
        () => AnalyticsEvent.checkInLogged(status: '1850 kcal'),
        throwsA(isA<AssertionError>()),
      );
    });

    test('equal name and properties are equal', () {
      expect(
        AnalyticsEvent.pdfImported(days: 3, sample: true),
        AnalyticsEvent.pdfImported(days: 3, sample: true),
      );
      expect(
        AnalyticsEvent.pdfImported(days: 3, sample: true),
        isNot(AnalyticsEvent.pdfImported(days: 4, sample: true)),
      );
    });
  });

  test('analyticsProvider sends nothing unless overridden', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(analyticsProvider), isA<NoAnalytics>());
  });
}

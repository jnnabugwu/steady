import 'dart:async';

import 'package:checkin_domain/checkin_domain.dart';
import 'package:checkin_presentation/checkin_presentation.dart';
import 'package:coach_domain/coach_domain.dart';
import 'package:coach_presentation/coach_presentation.dart';
import 'package:cravings_domain/cravings_domain.dart';
import 'package:cravings_presentation/cravings_presentation.dart';
import 'package:failures/failures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:metrics_presentation/metrics_presentation.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:onboarding_domain/testing/in_memory_onboarding_repository.dart';
import 'package:onboarding_presentation/onboarding_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show Switch;
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';
import 'package:subscription_domain/subscription_domain.dart';
import 'package:subscription_domain/testing/in_memory_subscription_repository.dart';
import 'package:subscription_presentation/subscription_presentation.dart';
import 'package:ui_kit/ui_kit.dart';

/// The coach's screens in the real app (#80): a Coach tab on the iPhone,
/// and no coach UI or reachable coach route on the Mac.
void main() {
  final tabBar = find.byKey(const Key('appTabBar'));

  List<String> tabLabels(WidgetTester tester) => [
    for (final item in tester.widget<GlassTabBar>(tabBar).items) item.label,
  ];

  Future<void> tapTab(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: tabBar, matching: find.text(label)));
    await tester.pumpAndSettle();
  }

  /// Pumps the real app. [isIOS] is the injected platform; on iOS the
  /// coach's model and store are fakes ([model], [repository]), bound on
  /// the Mac list exactly as `appProviderOverridesFor(isIOS: true)` binds
  /// the real ones (`coach_binding_test.dart` checks that wiring).
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    required bool isIOS,
    _FakeModel? model,
    _MemoryRepository? repository,
    bool consentGiven = true,
    _MemoryConsent? consent,
    String? coldStart,
    DateTime? now,
    DateTime Function()? clock,
    int checkInsLastWeek = 0,
    InMemorySubscriptionRepository? subscription,
    bool food = false,
    bool onboarding = false,
    bool cravings = false,
  }) async {
    final readClock = clock ?? (now == null ? null : () => now);
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (coldStart != null) {
      tester.platformDispatcher.defaultRouteNameTestValue = coldStart;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        if (isIOS) ...[
          coachSupportAvailableProvider.overrideWithValue(true),
          // The real consent Notifier over an in-memory store (the file
          // store's own tests are in `coach_data`).
          coachConsentRepositoryProvider.overrideWithValue(
            consent ??
                _MemoryConsent(
                  agreed: consentGiven ? CoachConsent.currentVersion : null,
                ),
          ),
          coachModelProvider.overrideWithValue(model ?? _FakeModel()),
          coachRepositoryProvider.overrideWithValue(
            repository ?? _MemoryRepository(),
          ),
          coachCheckInRepositoryProvider.overrideWith(
            (ref) => ref.watch(checkInRepositoryProvider),
          ),
          coachMetricsRepositoryProvider.overrideWith(
            (ref) => ref.watch(metricsRepositoryProvider),
          ),
          // The subscription (#183), over the in-memory store, when a test
          // gives one; otherwise unbound, as before.
          if (subscription != null) ...[
            subscriptionSupportAvailableProvider.overrideWithValue(true),
            subscriptionRepositoryProvider.overrideWithValue(subscription),
          ],
        ],
        // Food logging, which brings the + and the three-tab bar (#229).
        if (food) ...[
          foodLogSupportAvailableProvider.overrideWithValue(true),
          foodLogRepositoryProvider.overrideWithValue(
            InMemoryFoodLogRepository(),
          ),
          foodEstimatorProvider.overrideWithValue(FakeFoodEstimator()),
          pendingEstimateRepositoryProvider.overrideWithValue(
            InMemoryPendingEstimateRepository(),
          ),
        ],
        if (cravings) ...[
          cravingSupportAvailableProvider.overrideWithValue(true),
          cravingRepositoryProvider.overrideWithValue(
            _MemoryCravingRepository(),
          ),
        ],
        if (onboarding) ...[
          onboardingSupportAvailableProvider.overrideWithValue(true),
          onboardingRepositoryProvider.overrideWithValue(
            InMemoryOnboardingRepository(OnboardingRecord.whenUnreadable),
          ),
        ],
        if (readClock != null) ...[
          coachClockProvider.overrideWithValue(readClock),
          checkInClockProvider.overrideWithValue(readClock),
        ],
      ],
    );
    addTearDown(container.dispose);
    // Check-ins on the first days of the week the weekly session looks
    // back on, through the app's shared store.
    if (readClock != null) {
      final first = coachWeeklyWindow(readClock()).first;
      for (var i = 0; i < checkInsLastWeek; i++) {
        await container
            .read(checkInRepositoryProvider)
            .logCheckIn(
              DateTime(first.year, first.month, first.day + i),
              CheckInStatus.logged,
            );
      }
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  String location(ProviderContainer container) =>
      container.read(routerProvider).state.matchedLocation;

  /// Talk to Charles, as the + sheet opens it (its own tests are below), for
  /// the tests with no + (food logging unbound).
  Future<void> openCoach(WidgetTester tester) async {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SteadyApp)),
    );
    unawaited(container.read(routerProvider).push<void>('/coach'));
    await tester.pumpAndSettle();
  }

  /// Back from Talk to Charles.
  Future<void> leaveCoach(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('coachHomeBack')));
    await tester.pumpAndSettle();
  }

  group('macOS', () {
    testWidgets('the bar has no Coach tab, and no tab shows coach UI', (
      tester,
    ) async {
      await pumpApp(tester, isIOS: false);
      expect(tabLabels(tester), ['Today', 'Week', 'Settings']);
      // No food logging on the Mac: no +, and Settings keeps its tab.
      expect(find.byKey(const Key('glassTabBarAdd')), findsNothing);
      for (final tab in ['Week', 'Settings', 'Today']) {
        await tapTab(tester, tab);
        expect(find.byType(CoachHomeModule), findsNothing);
        expect(find.byType(CoachSessionModule), findsNothing);
      }
      expect(tester.widget<GlassTabBar>(tabBar).selectedIndex, 0);
    });

    testWidgets('Today has no coach nudge, even on a Friday with a full '
        'week', (tester) async {
      await pumpApp(
        tester,
        isIOS: false,
        now: DateTime(2026, 10, 23, 20),
        checkInsLastWeek: 7,
      );
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byKey(const Key('coachNudgeCard')), findsNothing);
    });

    for (final path in [
      '/coach',
      '/coach/chat',
      '/coach/sessions/abc',
      '/weekly-check-in',
      '/coach-consent',
      '/subscribe',
    ]) {
      testWidgets('a cold start at $path goes home', (tester) async {
        final container = await pumpApp(tester, isIOS: false, coldStart: path);
        expect(location(container), '/');
        expect(find.byType(TodayScreen), findsOneWidget);
        expect(find.byType(CoachHomeModule), findsNothing);
        expect(find.byType(CoachSessionModule), findsNothing);
        expect(find.byType(CoachTranscriptModule), findsNothing);
      });
    }
  });

  group('iPhone with the + (#229)', () {
    Future<void> tapKey(WidgetTester tester, String key) async {
      final target = find.byKey(Key(key));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    int? selected(WidgetTester tester) =>
        tester.widget<GlassTabBar>(tabBar).selectedIndex;

    testWidgets('two tabs, Today and Week, and the + beside them', (
      tester,
    ) async {
      await pumpApp(tester, isIOS: true, food: true);
      expect(tabLabels(tester), ['Today', 'Week']);
      expect(find.byKey(const Key('glassTabBarAdd')), findsOneWidget);
      await tapTab(tester, 'Week');
      expect(selected(tester), 1);
    });

    testWidgets('Settings from the Today gear and the Week gear, with no '
        'tab lit', (tester) async {
      final container = await pumpApp(tester, isIOS: true, food: true);
      await tapKey(tester, 'settingsButton_header');
      expect(location(container), '/settings');
      expect(find.byKey(const Key('coachSettingsCard')), findsOneWidget);
      expect(selected(tester), isNull);

      await tapTab(tester, 'Week');
      await tapKey(tester, 'openSettingsButton');
      expect(location(container), '/settings');
      expect(selected(tester), isNull);
      await tapTab(tester, 'Today');
      expect(location(container), '/');
      expect(selected(tester), 0);
    });

    testWidgets('a cold start at /settings/about-me still opens About me '
        'over Settings, with the bar up', (tester) async {
      final container = await pumpApp(
        tester,
        isIOS: true,
        food: true,
        onboarding: true,
        coldStart: '/settings/about-me',
      );
      expect(location(container), '/settings/about-me');
      expect(find.byType(AboutMeModule), findsOneWidget);
      expect(tabBar, findsOneWidget);
      expect(selected(tester), isNull);
      await tester.tap(find.byKey(const Key('aboutMeBack')));
      await tester.pumpAndSettle();
      expect(location(container), '/settings');
    });

    testWidgets('the + sheet: Talk to Charles opens the coach', (tester) async {
      final container = await pumpApp(tester, isIOS: true, food: true);
      await tapKey(tester, 'glassTabBarAdd');
      await tapKey(tester, 'addSheetCoach');
      expect(find.byType(AddSheet), findsNothing);
      expect(location(container), '/coach');
      expect(find.byType(CoachHomeModule), findsOneWidget);
      expect(find.byKey(const Key('coachStartChat')), findsOneWidget);
      // Over the shell, with its own way back.
      expect(tabBar.hitTestable(), findsNothing);
      await leaveCoach(tester);
      expect(location(container), '/');
    });

    testWidgets('the + sheet: back from Talk to Charles returns to the tab '
        'it was opened from', (tester) async {
      final container = await pumpApp(tester, isIOS: true, food: true);
      await tapTab(tester, 'Week');
      await tapKey(tester, 'glassTabBarAdd');
      await tapKey(tester, 'addSheetCoach');
      expect(find.byType(CoachHomeModule), findsOneWidget);
      await leaveCoach(tester);
      expect(location(container), '/week');
      expect(selected(tester), 1);
    });

    testWidgets('the + sheet: Talk to Charles without consent offers to turn '
        'him on, and nothing is sent before a chat', (tester) async {
      final model = _FakeModel();
      final container = await pumpApp(
        tester,
        isIOS: true,
        food: true,
        model: model,
        consentGiven: false,
      );
      await tapKey(tester, 'glassTabBarAdd');
      await tapKey(tester, 'addSheetCoach');
      expect(find.byKey(const Key('coachStartChat')), findsNothing);
      await tapKey(tester, 'coachTurnOn');
      expect(location(container), '/coach-consent');
      await tapKey(tester, 'coachConsentAllow');
      expect(location(container), '/coach');
      expect(find.byKey(const Key('coachStartChat')), findsOneWidget);
      expect(model.requests, isEmpty);
    });

    for (final (path, screen, back) in [
      ('/coach', CoachHomeModule, 'coachHomeBack'),
      ('/coach/chat', CoachSessionModule, 'coachSessionClose'),
      ('/coach/sessions/abc', CoachTranscriptModule, 'coachTranscriptBack'),
    ]) {
      testWidgets('a cold start at $path opens it, with a way back to Today', (
        tester,
      ) async {
        final container = await pumpApp(
          tester,
          isIOS: true,
          food: true,
          coldStart: path,
        );
        expect(find.byType(screen), findsOneWidget);
        await tapKey(tester, back);
        if (path != '/coach') {
          expect(location(container), '/coach');
          await tapKey(tester, 'coachHomeBack');
        }
        expect(location(container), '/');
        expect(find.byType(TodayScreen), findsOneWidget);
        expect(tabBar.hitTestable(), findsOneWidget);
      });
    }

    testWidgets('the + sheet: Talk to Charles still opens without a '
        'subscription, onto the plans card', (tester) async {
      final container = await pumpApp(
        tester,
        isIOS: true,
        food: true,
        subscription: InMemorySubscriptionRepository(),
      );
      await tapKey(tester, 'glassTabBarAdd');
      expect(
        find.descendant(
          of: find.byKey(const Key('addSheetCoach')),
          matching: find.byType(PaidBadge),
        ),
        findsOneWidget,
      );
      await tapKey(tester, 'addSheetCoach');
      expect(location(container), '/coach');
      expect(find.byType(CoachSubscriptionCard), findsOneWidget);
    });

    testWidgets('the + sheet: Create a meal opens its screen', (tester) async {
      final container = await pumpApp(tester, isIOS: true, food: true);
      await tapKey(tester, 'glassTabBarAdd');
      expect(find.byKey(const Key('addSheetCreateMeal')), findsOneWidget);
      await tapKey(tester, 'addSheetCreateMeal');
      expect(find.byType(AddSheet), findsNothing);
      expect(location(container), '/food/meals/new');
      expect(find.byType(CreateMealModule), findsOneWidget);
    });

    testWidgets('the + sheet: Describe it, Search foods and Add by hand open '
        'Log food; '
        'the craving row is there, and the Cal AI import is not (#370)', (
      tester,
    ) async {
      final container = await pumpApp(
        tester,
        isIOS: true,
        food: true,
        cravings: true,
      );
      await tapKey(tester, 'glassTabBarAdd');
      expect(find.byType(AddSheet), findsOneWidget);
      // No Snap a photo row until it's built (#230).
      expect(find.byKey(const Key('addSheetPhoto')), findsNothing);
      expect(find.byKey(const Key('addSheetCraving')), findsOneWidget);
      expect(find.byKey(const Key('addSheetImport')), findsNothing);
      await tapKey(tester, 'addSheetDescribe');
      expect(find.byType(AddSheet), findsNothing);
      expect(location(container), '/food/log');
      expect(find.byKey(const Key('foodLogDescribe')), findsOneWidget);

      await tapKey(tester, 'foodLogClose');
      await tapKey(tester, 'glassTabBarAdd');
      await tapKey(tester, 'addSheetSearchGroup');
      await tapKey(tester, 'addSheetByHand');
      expect(find.byKey(const Key('foodLogByHand')), findsOneWidget);

      await tapKey(tester, 'foodLogClose');
      await tapKey(tester, 'glassTabBarAdd');
      await tapKey(tester, 'addSheetSearchGroup');
      await tapKey(tester, 'addSheetSearch');
      expect(location(container), '/food/log');
      expect(
        container.read(routerProvider).state.uri.queryParameters['start'],
        'search',
      );
      expect(find.byKey(const Key('foodSearchScreen')), findsOneWidget);

      await tapKey(tester, 'foodLogClose');
      await tapKey(tester, 'glassTabBarAdd');
      await tapKey(tester, 'addSheetClose');
      expect(find.byType(AddSheet), findsNothing);
    });

    testWidgets("Today's own craving section stays for this release", (
      tester,
    ) async {
      await pumpApp(tester, isIOS: true, food: true);
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byKey(const Key('foodTodayCard')), findsOneWidget);
      expect(find.byKey(const Key('foodTodayLogFood')), findsNothing);
    });
  });

  group('iOS', () {
    testWidgets('without food logging bound, the bar keeps Today, Week '
        'and Settings, and no +', (tester) async {
      await pumpApp(tester, isIOS: true);
      expect(tabLabels(tester), ['Today', 'Week', 'Settings']);
      expect(find.byKey(const Key('glassTabBarAdd')), findsNothing);

      await tapTab(tester, 'Settings');
      expect(tester.widget<GlassTabBar>(tabBar).selectedIndex, 2);
      expect(find.byKey(const Key('coachSettingsCard')), findsOneWidget);
    });

    group('consent (#153)', () {
      final consentScreen = find.byType(CoachConsentModule);

      Future<void> tapKey(WidgetTester tester, String key) async {
        final target = find.byKey(Key(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> scrollToNudge(WidgetTester tester) async {
        await tester.scrollUntilVisible(
          find.byKey(const Key('coachNudgeTalkNow')),
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('todayScroll')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.drag(
          find.byKey(const Key('todayScroll')),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('Talk to Charles: "Turn on your AI coach" shows the consent '
          'screen; "Not now" leaves it off, "Allow and continue" turns it '
          'on; nothing is sent either way', (tester) async {
        final model = _FakeModel();
        final consent = _MemoryConsent();
        final container = await pumpApp(
          tester,
          isIOS: true,
          model: model,
          consent: consent,
        );
        await openCoach(tester);
        expect(find.text("Talking to Charles isn't turned on"), findsOneWidget);
        expect(find.byKey(const Key('coachStartChat')), findsNothing);

        await tapKey(tester, 'coachTurnOn');
        expect(location(container), '/coach-consent');
        expect(consentScreen, findsOneWidget);
        expect(find.text(CoachConsent.title), findsOneWidget);
        // Over the shell.
        expect(tabBar.hitTestable(), findsNothing);

        await tapKey(tester, 'coachConsentNotNow');
        expect(location(container), '/coach');
        expect(find.text("Talking to Charles isn't turned on"), findsOneWidget);
        expect(consent.agreed, isNull);

        await tapKey(tester, 'coachTurnOn');
        await tapKey(tester, 'coachConsentAllow');
        expect(location(container), '/coach');
        expect(consent.agreed, CoachConsent.currentVersion);
        expect(find.byKey(const Key('coachStartChat')), findsOneWidget);
        expect(model.requests, isEmpty);
      });

      testWidgets('the nudge without consent: Talk now shows the consent '
          'screen first; "Not now" returns to Today; allowed, it opens the '
          'weekly session, which sends nothing before Begin', (tester) async {
        final model = _FakeModel();
        final consent = _MemoryConsent();
        final container = await pumpApp(
          tester,
          isIOS: true,
          model: model,
          consent: consent,
          now: DateTime(2026, 10, 23, 20),
          checkInsLastWeek: 4,
        );
        await scrollToNudge(tester);
        expect(find.textContaining('Oct 16 – 22 is ready'), findsOneWidget);

        await tapKey(tester, 'coachNudgeTalkNow');
        expect(location(container), '/coach-consent');
        expect(consentScreen, findsOneWidget);

        await tapKey(tester, 'coachConsentNotNow');
        expect(location(container), '/');
        expect(find.byType(CoachSessionModule), findsNothing);
        expect(find.byKey(const Key('coachNudgeTalkNow')), findsOneWidget);
        expect(consent.agreed, isNull);

        await tapKey(tester, 'coachNudgeTalkNow');
        await tapKey(tester, 'coachConsentAllow');
        expect(location(container), '/weekly-check-in');
        expect(find.byKey(const Key('coachWeeklyBegin')), findsOneWidget);
        expect(model.requests, isEmpty);

        await tapKey(tester, 'coachWeeklyBegin');
        expect(model.requests.single.kind, CoachRequestKind.weekly);
      });

      testWidgets('the nudge with consent goes straight to the weekly '
          'session', (tester) async {
        final container = await pumpApp(
          tester,
          isIOS: true,
          now: DateTime(2026, 10, 23, 20),
          checkInsLastWeek: 4,
        );
        await scrollToNudge(tester);
        await tapKey(tester, 'coachNudgeTalkNow');
        expect(location(container), '/weekly-check-in');
        expect(consentScreen, findsNothing);
      });

      testWidgets('the weekly session opened without consent (a link): no '
          'Begin until "Turn on your AI coach" and "Allow and continue"', (
        tester,
      ) async {
        final model = _FakeModel();
        final container = await pumpApp(
          tester,
          isIOS: true,
          model: model,
          consentGiven: false,
          now: DateTime(2026, 10, 23, 20),
          checkInsLastWeek: 4,
          coldStart: '/weekly-check-in',
        );
        expect(location(container), '/weekly-check-in');
        expect(find.byKey(const Key('coachWeeklyBegin')), findsNothing);
        expect(find.text("Talking to Charles isn't turned on"), findsOneWidget);

        await tapKey(tester, 'coachTurnOn');
        expect(consentScreen, findsOneWidget);
        await tapKey(tester, 'coachConsentAllow');
        expect(location(container), '/weekly-check-in');
        expect(find.byKey(const Key('coachWeeklyBegin')), findsOneWidget);
        expect(model.requests, isEmpty);
      });

      testWidgets('a chat opened without consent (a link) sends nothing, and '
          'starts once it is allowed', (tester) async {
        final model = _FakeModel();
        await pumpApp(
          tester,
          isIOS: true,
          model: model,
          consentGiven: false,
          coldStart: '/coach/chat',
        );
        expect(find.byKey(const Key('coachMessageField')), findsNothing);
        await tapKey(tester, 'coachTurnOn');
        await tapKey(tester, 'coachConsentAllow');
        expect(find.byKey(const Key('coachMessageField')), findsOneWidget);
        expect(model.requests, isEmpty);
      });

      testWidgets('Settings: the switch on goes through the consent screen '
          '("Not now" keeps it off), and off withdraws at once', (
        tester,
      ) async {
        final consent = _MemoryConsent();
        final container = await pumpApp(tester, isIOS: true, consent: consent);
        await tapTab(tester, 'Settings');
        final switchFinder = find.byKey(const Key('coachConsentSwitch'));
        bool on() => tester.widget<Switch>(switchFinder).value;
        expect(on(), isFalse);

        await tapKey(tester, 'coachConsentSwitch');
        expect(location(container), '/coach-consent');
        await tapKey(tester, 'coachConsentNotNow');
        expect(location(container), '/settings');
        expect(on(), isFalse);
        expect(consent.agreed, isNull);

        await tapKey(tester, 'coachConsentSwitch');
        await tapKey(tester, 'coachConsentAllow');
        expect(location(container), '/settings');
        expect(on(), isTrue);
        expect(consent.agreed, CoachConsent.currentVersion);

        await tapKey(tester, 'coachConsentSwitch');
        expect(on(), isFalse);
        expect(consent.agreed, isNull);
        expect(
          isCoachConsentGiven(container.read(coachConsentGivenProvider)),
          isFalse,
        );

        // The Coach tab follows: off again.
        await openCoach(tester);
        expect(find.text("Talking to Charles isn't turned on"), findsOneWidget);
      });

      testWidgets('a cold start at /coach-consent: "Not now" goes home, and '
          'nothing changes', (tester) async {
        final consent = _MemoryConsent();
        final container = await pumpApp(
          tester,
          isIOS: true,
          consent: consent,
          coldStart: '/coach-consent',
        );
        expect(consentScreen, findsOneWidget);
        await tapKey(tester, 'coachConsentNotNow');
        expect(location(container), '/');
        expect(consent.agreed, isNull);
      });
    });

    testWidgets('the coach turned off says why on Talk to Charles; the rest '
        'of the app is unaffected', (tester) async {
      final model = _FakeModel()
        ..availability = const Err(CoachTurnedOffFailure());
      await pumpApp(tester, isIOS: true, model: model);
      expect(find.byType(TodayScreen), findsOneWidget);

      await openCoach(tester);
      expect(find.text("Charles isn't available right now"), findsOneWidget);
      expect(find.byKey(const Key('coachStartChat')), findsNothing);

      await leaveCoach(tester);
      await tapTab(tester, 'Week');
      await tapTab(tester, 'Today');
      expect(find.byType(TodayScreen), findsOneWidget);
    });

    testWidgets('a chat opens over the shell, is saved with its summary, '
        'and shows in the history with its transcript', (tester) async {
      final repository = _MemoryRepository();
      final container = await pumpApp(
        tester,
        isIOS: true,
        repository: repository,
      );
      await openCoach(tester);
      await tester.tap(find.byKey(const Key('coachStartChat')));
      await tester.pumpAndSettle();

      expect(location(container), '/coach/chat');
      expect(find.byType(CoachSessionModule), findsOneWidget);
      // Presented over the shell: no tab bar under the message box.
      expect(tabBar.hitTestable(), findsNothing);

      await tester.enterText(
        find.byKey(const Key('coachMessageField')),
        'How was my week?',
      );
      await tester.tap(find.byKey(const Key('coachSend')));
      await tester.pumpAndSettle();
      expect(find.text('Coach reply.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('coachSessionClose')));
      await tester.pumpAndSettle();
      expect(location(container), '/coach');

      final stored = repository.sessions.single;
      expect(stored.summary, 'A short summary.');
      expect(stored.messages.map((m) => m.text), [
        'How was my week?',
        'Coach reply.',
      ]);

      final tile = find.byKey(Key('coachSession_${stored.id}'));
      await tester.scrollUntilVisible(
        tile,
        200,
        scrollable: find.descendant(
          of: find.byKey(const Key('coachHomeScroll')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.drag(
        find.byKey(const Key('coachHomeScroll')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(location(container), '/coach/sessions/${stored.id}');
      expect(find.byType(CoachTranscriptModule), findsOneWidget);
      expect(find.text('How was my week?'), findsOneWidget);
      expect(find.byType(CharlesFace), findsOneWidget);
    });

    testWidgets("Friday: Today's nudge offers the weekly check-in, and Talk "
        'now opens it over the shell', (tester) async {
      final repository = _MemoryRepository();
      final container = await pumpApp(
        tester,
        isIOS: true,
        repository: repository,
        now: DateTime(2026, 10, 23, 20),
        checkInsLastWeek: 4,
      );
      final nudge = find.byKey(const Key('coachNudgeCard'));
      await tester.scrollUntilVisible(
        nudge,
        200,
        scrollable: find.descendant(
          of: find.byKey(const Key('todayScroll')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.textContaining('Oct 16 – 22 is ready'), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('todayScroll')),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('coachNudgeTalkNow')));
      await tester.pumpAndSettle();
      expect(location(container), '/weekly-check-in');
      expect(find.text('Look back on Oct 16 – 22'), findsOneWidget);

      await tester.tap(find.byKey(const Key('coachWeeklyBegin')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('coachMessageField')),
        'It went fine.',
      );
      await tester.tap(find.byKey(const Key('coachSend')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('coachSessionEnd')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('coachSessionDone')));
      await tester.pumpAndSettle();

      expect(location(container), '/');
      expect(repository.sessions.single.kind, CoachSessionKind.weekly);
      // Done for this week: the nudge is gone.
      expect(nudge, findsNothing);
    });

    testWidgets('"Not tonight" lasts the day: back in the app the next '
        'morning, the nudge is offered again', (tester) async {
      var now = DateTime(2026, 10, 23, 20);
      await pumpApp(tester, isIOS: true, clock: () => now, checkInsLastWeek: 4);
      final nudge = find.byKey(const Key('coachNudgeCard'));
      final scrollable = find.descendant(
        of: find.byKey(const Key('todayScroll')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(nudge, 200, scrollable: scrollable);
      await tester.tap(find.byKey(const Key('coachNudgeNotTonight')));
      await tester.pumpAndSettle();
      expect(nudge, findsNothing);

      // Saturday morning, back in the app.
      now = DateTime(2026, 10, 24, 9);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(nudge, 200, scrollable: scrollable);
      expect(nudge, findsOneWidget);
    });

    testWidgets('a week with three check-ins: no nudge', (tester) async {
      await pumpApp(
        tester,
        isIOS: true,
        now: DateTime(2026, 10, 23, 20),
        checkInsLastWeek: 3,
      );
      expect(find.byKey(const Key('coachNudgeCard')), findsNothing);
    });

    group('the subscription (#183)', () {
      final paywall = find.byType(PaywallModule);
      final consentScreen = find.byType(CoachConsentModule);

      Future<void> tapKey(WidgetTester tester, String key) async {
        final target = find.byKey(Key(key));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> scrollToNudge(WidgetTester tester) async {
        await tester.scrollUntilVisible(
          find.byKey(const Key('coachNudgeTalkNow')),
          200,
          scrollable: find.descendant(
            of: find.byKey(const Key('todayScroll')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.drag(
          find.byKey(const Key('todayScroll')),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('Talk to Charles, not subscribed: the subscription card in '
          'place of the chat and "Turn on your AI coach"; See plans opens the '
          'paywall; subscribed, consent comes next', (tester) async {
        final store = InMemorySubscriptionRepository();
        final model = _FakeModel();
        final consent = _MemoryConsent();
        final container = await pumpApp(
          tester,
          isIOS: true,
          model: model,
          consent: consent,
          subscription: store,
        );
        await openCoach(tester);
        expect(find.byType(CoachSubscriptionCard), findsOneWidget);
        expect(find.byKey(const Key('coachStartChat')), findsNothing);
        expect(find.byKey(const Key('coachTurnOn')), findsNothing);

        await tapKey(tester, 'coachSubscriptionSeePlans');
        expect(location(container), '/subscribe');
        expect(paywall, findsOneWidget);
        expect(tabBar.hitTestable(), findsNothing);

        await tapKey(tester, 'paywallNotNow');
        expect(location(container), '/coach');
        expect(store.purchaseCalls, 0);

        await tapKey(tester, 'coachSubscriptionSeePlans');
        await tapKey(tester, 'paywallBuy');
        expect(location(container), '/coach');
        expect(find.byType(CoachSubscriptionCard), findsNothing);
        // Subscribed, not yet agreed: the consent step is still there.
        expect(find.byKey(const Key('coachTurnOn')), findsOneWidget);
        expect(consent.agreed, isNull);
        expect(model.requests, isEmpty);
      });

      testWidgets('the nudge, not subscribed: Talk now shows the paywall; '
          '"Not now" returns to Today; subscribing goes on to consent, then '
          'the weekly session', (tester) async {
        final store = InMemorySubscriptionRepository();
        final consent = _MemoryConsent();
        final container = await pumpApp(
          tester,
          isIOS: true,
          consent: consent,
          subscription: store,
          now: DateTime(2026, 10, 23, 20),
          checkInsLastWeek: 4,
        );
        // Free people still get the Friday nudge (decision item 9).
        await scrollToNudge(tester);
        await tapKey(tester, 'coachNudgeTalkNow');
        expect(location(container), '/subscribe');

        await tapKey(tester, 'paywallNotNow');
        expect(location(container), '/');
        expect(consentScreen, findsNothing);
        expect(find.byKey(const Key('coachNudgeTalkNow')), findsOneWidget);

        await tapKey(tester, 'coachNudgeTalkNow');
        await tapKey(tester, 'paywallBuy');
        expect(location(container), '/coach-consent');
        expect(consentScreen, findsOneWidget);
        await tapKey(tester, 'coachConsentAllow');
        expect(location(container), '/weekly-check-in');
      });

      testWidgets('subscribed and agreed: Talk now goes straight to the '
          'weekly session', (tester) async {
        final store = InMemorySubscriptionRepository();
        await store.purchase(SubscriptionPlan.yearly);
        final container = await pumpApp(
          tester,
          isIOS: true,
          subscription: store,
          now: DateTime(2026, 10, 23, 20),
          checkInsLastWeek: 4,
        );
        await scrollToNudge(tester);
        await tapKey(tester, 'coachNudgeTalkNow');
        expect(location(container), '/weekly-check-in');
        expect(paywall, findsNothing);
      });

      testWidgets('lapsed: the screen says it ended, and past sessions stay '
          'readable', (tester) async {
        final store = InMemorySubscriptionRepository();
        await store.purchase(SubscriptionPlan.monthly);
        store.expire();
        final repository = _MemoryRepository()
          ..sessions.add(
            CoachSession(
              id: 'old',
              kind: CoachSessionKind.chat,
              startedAt: DateTime(2026, 10, 20, 20),
              summary: 'An old chat.',
            ),
          );
        final container = await pumpApp(
          tester,
          isIOS: true,
          repository: repository,
          subscription: store,
        );
        await openCoach(tester);
        expect(find.text('Your subscription has ended'), findsOneWidget);
        await tapKey(tester, 'coachSession_old');
        expect(location(container), '/coach/sessions/old');
        expect(find.byType(CoachTranscriptModule), findsOneWidget);
      });

      testWidgets('the store could not say: the coach is not locked (the '
          'proxy is the gate)', (tester) async {
        final store = InMemorySubscriptionRepository()
          ..failNextWith = const SubscriptionNotConfiguredFailure();
        await pumpApp(tester, isIOS: true, subscription: store);
        await openCoach(tester);
        expect(find.byType(CoachSubscriptionCard), findsNothing);
        expect(find.byKey(const Key('coachStartChat')), findsOneWidget);
      });

      testWidgets('Settings: the subscription section, and See plans opens '
          'the paywall', (tester) async {
        final store = InMemorySubscriptionRepository();
        final container = await pumpApp(
          tester,
          isIOS: true,
          subscription: store,
        );
        await tapTab(tester, 'Settings');
        expect(
          find.byKey(const Key('subscriptionSettingsCard')),
          findsOneWidget,
        );
        await tapKey(tester, 'subscriptionSeePlans');
        expect(location(container), '/subscribe');
        await tapKey(tester, 'paywallNotNow');
        expect(location(container), '/settings');
      });

      testWidgets('Settings: the coach switch, not subscribed, opens the '
          'paywall first', (tester) async {
        final store = InMemorySubscriptionRepository();
        final consent = _MemoryConsent();
        final container = await pumpApp(
          tester,
          isIOS: true,
          consent: consent,
          subscription: store,
        );
        await tapTab(tester, 'Settings');
        await tapKey(tester, 'coachConsentSwitch');
        expect(location(container), '/subscribe');
        await tapKey(tester, 'paywallNotNow');
        expect(location(container), '/settings');
        expect(consent.agreed, isNull);
      });
    });

    testWidgets('deleting coach history in Settings empties Talk to '
        'Charles', (tester) async {
      final repository = _MemoryRepository()
        ..sessions.add(
          CoachSession(
            id: 'old',
            kind: CoachSessionKind.chat,
            startedAt: DateTime(2026, 10, 20, 20),
            summary: 'An old chat.',
          ),
        );
      await pumpApp(tester, isIOS: true, repository: repository);
      await openCoach(tester);
      expect(find.text('An old chat.'), findsOneWidget);

      await leaveCoach(tester);
      await tapTab(tester, 'Settings');
      final delete = find.byKey(const Key('coachDeleteHistoryButton'));
      await tester.ensureVisible(delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('coachDeleteConfirm')));
      await tester.pumpAndSettle();

      await openCoach(tester);
      expect(find.text('An old chat.'), findsNothing);
      expect(find.byKey(const Key('coachHistoryEmpty')), findsOneWidget);
    });
  });
}

/// A model that's available and answers at once.
class _FakeModel implements CoachModel {
  Result<Unit> availability = const Ok(unit);

  /// Every request, in order.
  final List<CoachRequest> requests = [];

  @override
  ResultFuture<Unit> checkAvailability() async => availability;

  @override
  Stream<Result<CoachReplySnapshot>> reply(CoachRequest request) {
    requests.add(request);
    return Stream.value(
      Ok(
        CoachReplySnapshot(
          text: request.kind == CoachRequestKind.summary
              ? 'A short summary.'
              : 'Coach reply.',
          stopReason: CoachStopReason.endTurn,
        ),
      ),
    );
  }
}

/// An in-memory consent store.
class _MemoryConsent implements CoachConsentRepository {
  _MemoryConsent({this.agreed});

  int? agreed;

  @override
  ResultFuture<int?> readAgreedVersion() async => Ok(agreed);

  @override
  ResultFuture<Unit> giveConsent(int version) async {
    agreed = version;
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> withdrawConsent() async {
    agreed = null;
    return const Ok(unit);
  }
}

/// An in-memory coach store (the file store's own tests are in
/// `coach_data`; file I/O doesn't run under a widget test's fake clock).
class _MemoryRepository implements CoachRepository {
  final List<CoachSession> sessions = [];

  @override
  ResultFuture<List<CoachSession>> listSessions() async =>
      Ok([...sessions]..sort(compareCoachSessionsNewestFirst));

  @override
  ResultFuture<CoachSession?> getSession(String id) async =>
      Ok(sessions.where((s) => s.id == id).firstOrNull);

  @override
  ResultFuture<Unit> saveSession(CoachSession session) async {
    sessions
      ..removeWhere((s) => s.id == session.id)
      ..add(session);
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> deleteAll() async {
    sessions.clear();
    return const Ok(unit);
  }
}

/// An in-memory [CravingRepository], so the + sheet's craving row shows
/// (real file I/O doesn't run under a widget test's fake clock).
class _MemoryCravingRepository implements CravingRepository {
  final List<CravingEvent> events = [];

  @override
  ResultFuture<Unit> save(CravingEvent event) async {
    events
      ..removeWhere((e) => e.id == event.id)
      ..add(event);
    return const Ok(unit);
  }

  @override
  ResultFuture<List<CravingEvent>> getBetween(
    DateTime start,
    DateTime end,
  ) async => Ok([
    for (final e in events)
      if (!e.startedAt.isBefore(start) && e.startedAt.isBefore(end)) e,
  ]);

  @override
  ResultFuture<Unit> deleteAll() async {
    events.clear();
    return const Ok(unit);
  }
}

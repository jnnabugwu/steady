import 'package:analytics/analytics.dart' show CoachEntry;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' show Switch;
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/privacy_card.dart';
import 'package:steady/providers.dart';
import 'package:steady/today_screen.dart';
import 'package:steady/usage_sharing.dart';
import 'package:subscription_domain/subscription_domain.dart';
import 'package:subscription_domain/testing/in_memory_subscription_repository.dart';
import 'package:subscription_presentation/subscription_presentation.dart';

import 'helpers/fake_post_hog.dart';

/// The food-estimate consent in the real app (#203): its route, the way
/// into an estimate ([unlockFoodEstimate]: the paywall while not
/// subscribed, then this consent), Settings → Food estimates, and the
/// paywall's food line. Nothing here calls the estimator: the consent is
/// what decides whether it may send (`bootstrap_test.dart` checks the
/// binding).
void main() {
  final consentScreen = find.byType(FoodEstimateConsentModule);
  final paywall = find.byType(PaywallModule);
  final tabBar = find.byKey(const Key('appTabBar'));

  late InMemoryFoodEstimateConsentRepository consent;
  late FakePostHogClient client;
  late List<Uri> links;

  setUp(() {
    consent = InMemoryFoodEstimateConsentRepository();
    client = FakePostHogClient();
    links = [];
  });

  /// Pumps the real app. With [food], food logging is bound as
  /// `appProviderOverridesFor(isIOS: true)` binds it, over the in-memory
  /// consent store; [subscription] binds the store the paywall reads.
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    bool food = true,
    InMemorySubscriptionRepository? subscription,
    String? coldStart,
  }) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    if (coldStart != null) {
      tester.platformDispatcher.defaultRouteNameTestValue = coldStart;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    // Usage events through the real sink (an App Store install, sharing
    // on) to a fake PostHog client.
    final postHog = sharingPostHog(client);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        if (food) ...[
          foodLogSupportAvailableProvider.overrideWithValue(true),
          foodEstimateConsentRepositoryProvider.overrideWithValue(consent),
          // Read from launch: the app resumes waiting estimates (#231).
          pendingEstimateRepositoryProvider.overrideWithValue(
            InMemoryPendingEstimateRepository(),
          ),
        ],
        if (subscription != null) ...[
          subscriptionSupportAvailableProvider.overrideWithValue(true),
          subscriptionRepositoryProvider.overrideWithValue(subscription),
        ],
        postHogAnalyticsProvider.overrideWithValue(postHog),
        appLinkOpenerProvider.overrideWithValue((uri) async {
          links.add(uri);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SteadyApp()),
    );
    await tester.runAsync(() => postHog.status);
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

  /// Settings, from Today's gear: with food logging bound the bar has no
  /// Settings tab (#229).
  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('settingsButton_header')));
    await tester.pumpAndSettle();
  }

  /// Starts [unlockFoodEstimate] from Today, as an estimate's entry point
  /// will (#202, #229). Pump to let its first screen show.
  Future<bool> startUnlock(WidgetTester tester) => unlockFoodEstimate(
    tester.element(find.byType(TodayScreen)),
    from: CoachEntry.foodEstimate,
  );

  /// The `from` and the answer of each event named [name] PostHog got.
  List<(Object?, Object?)> sent(String name, String answer) => [
    for (final properties in client.sent(name))
      (properties['from'], properties[answer]),
  ];

  List<(Object?, Object?)> consentEvents() =>
      sent('food_estimate_consent_closed', 'given');

  List<(Object?, Object?)> paywallEvents() =>
      sent('paywall_closed', 'subscribed');

  group('where food logging is not bound (the Mac)', () {
    testWidgets('a cold start at /food-consent goes home', (tester) async {
      final container = await pumpApp(
        tester,
        food: false,
        coldStart: '/food-consent',
      );
      expect(location(container), '/');
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(consentScreen, findsNothing);
    });

    testWidgets('unlockFoodEstimate shows nothing and says no', (tester) async {
      final container = await pumpApp(
        tester,
        food: false,
        subscription: InMemorySubscriptionRepository(),
      );
      final unlocked = startUnlock(tester);
      await tester.pumpAndSettle();
      expect(await unlocked, isFalse);
      expect(location(container), '/');
      expect(paywall, findsNothing);
      expect(consentScreen, findsNothing);
      expect(consent.calls, isEmpty);
    });

    testWidgets('Settings has no Food estimates card', (tester) async {
      await pumpApp(tester, food: false);
      await openSettings(tester);
      expect(find.byKey(const Key('foodEstimatesSettingsCard')), findsNothing);
    });
  });

  group('unlockFoodEstimate: the paywall, then the consent', () {
    testWidgets('not subscribed: the paywall first, with the food line; '
        '"Not now" there ends it, and the consent never shows', (tester) async {
      final store = InMemorySubscriptionRepository();
      final container = await pumpApp(tester, subscription: store);
      final unlocked = startUnlock(tester);
      await tester.pumpAndSettle();
      expect(location(container), '/subscribe');
      expect(paywall, findsOneWidget);
      expect(find.text(PaywallCopy.foodEstimates), findsOneWidget);

      await tapKey(tester, 'paywallNotNow');
      expect(await unlocked, isFalse);
      expect(location(container), '/');
      expect(consentScreen, findsNothing);
      expect(consent.agreed, isNull);
      expect(paywallEvents(), [('foodEstimate', false)]);
      expect(consentEvents(), isEmpty);
    });

    testWidgets('not subscribed: subscribing goes on to the consent; '
        '"Allow and continue" unlocks it', (tester) async {
      final store = InMemorySubscriptionRepository();
      final container = await pumpApp(tester, subscription: store);
      final unlocked = startUnlock(tester);
      await tester.pumpAndSettle();
      await tapKey(tester, 'paywallBuy');
      expect(location(container), '/food-consent');
      expect(consentScreen, findsOneWidget);
      expect(tabBar.hitTestable(), findsNothing);
      expect(consent.agreed, isNull);

      await tapKey(tester, 'foodConsentAllow');
      expect(await unlocked, isTrue);
      expect(location(container), '/');
      expect(consent.agreed, FoodEstimateConsent.currentVersion);
      expect(
        isFoodEstimateConsentGiven(
          container.read(foodEstimateConsentGivenProvider),
        ),
        isTrue,
      );
      expect(consentEvents(), [('foodEstimate', true)]);
    });

    testWidgets('subscribed, not agreed: the consent only; "Not now" says '
        'no and changes nothing', (tester) async {
      final store = InMemorySubscriptionRepository();
      await store.purchase(SubscriptionPlan.monthly);
      final container = await pumpApp(tester, subscription: store);
      final unlocked = startUnlock(tester);
      await tester.pumpAndSettle();
      expect(paywall, findsNothing);
      expect(location(container), '/food-consent');

      await tapKey(tester, 'foodConsentNotNow');
      expect(await unlocked, isFalse);
      expect(location(container), '/');
      expect(consent.agreed, isNull);
      expect(consentEvents(), [('foodEstimate', false)]);
    });

    testWidgets('subscribed and agreed: straight through, no screen', (
      tester,
    ) async {
      final store = InMemorySubscriptionRepository();
      await store.purchase(SubscriptionPlan.yearly);
      consent.agreed = FoodEstimateConsent.currentVersion;
      final container = await pumpApp(tester, subscription: store);
      final unlocked = startUnlock(tester);
      await tester.pumpAndSettle();
      expect(await unlocked, isTrue);
      expect(location(container), '/');
      expect(paywall, findsNothing);
      expect(consentScreen, findsNothing);
      expect(consentEvents(), isEmpty);
      expect(paywallEvents(), isEmpty);
    });

    testWidgets('an agreement to an earlier version asks again', (
      tester,
    ) async {
      final store = InMemorySubscriptionRepository();
      await store.purchase(SubscriptionPlan.yearly);
      consent.agreed = FoodEstimateConsent.currentVersion - 1;
      final container = await pumpApp(tester, subscription: store);
      final unlocked = startUnlock(tester);
      await tester.pumpAndSettle();
      expect(location(container), '/food-consent');
      await tapKey(tester, 'foodConsentAllow');
      expect(await unlocked, isTrue);
      expect(consent.agreed, FoodEstimateConsent.currentVersion);
    });

    testWidgets("the store can't say (no key, an outage): no paywall, the "
        'proxy is the gate; the consent is still asked', (tester) async {
      final store = InMemorySubscriptionRepository()
        ..failNextWith = const SubscriptionNotConfiguredFailure();
      final container = await pumpApp(tester, subscription: store);
      final unlocked = startUnlock(tester);
      await tester.pumpAndSettle();
      expect(paywall, findsNothing);
      expect(location(container), '/food-consent');
      await tapKey(tester, 'foodConsentAllow');
      expect(await unlocked, isTrue);
    });
  });

  group('/food-consent', () {
    testWidgets('a cold start: "Not now" goes home, and nothing changes', (
      tester,
    ) async {
      final container = await pumpApp(tester, coldStart: '/food-consent');
      expect(consentScreen, findsOneWidget);
      await tapKey(tester, 'foodConsentNotNow');
      expect(location(container), '/');
      expect(consent.agreed, isNull);
    });

    testWidgets('a cold start: "Allow and continue" saves it and goes home', (
      tester,
    ) async {
      final container = await pumpApp(tester, coldStart: '/food-consent');
      await tapKey(tester, 'foodConsentAllow');
      expect(location(container), '/');
      expect(consent.agreed, FoodEstimateConsent.currentVersion);
    });

    testWidgets('the privacy policy link opens the policy', (tester) async {
      await pumpApp(tester, coldStart: '/food-consent');
      await tapKey(tester, 'foodConsentPrivacy');
      expect(links, [privacyPolicyUrl]);
      expect(consentScreen, findsOneWidget);
    });
  });

  group('Settings → Food estimates', () {
    final switchFinder = find.byKey(const Key('foodEstimatesSwitch'));

    testWidgets('subscribed: on goes through the consent screen ("Not now" '
        'keeps it off), and off withdraws at once', (tester) async {
      final store = InMemorySubscriptionRepository();
      await store.purchase(SubscriptionPlan.monthly);
      final container = await pumpApp(tester, subscription: store);
      await openSettings(tester);
      bool on() => tester.widget<Switch>(switchFinder).value;
      expect(
        find.byKey(const Key('foodEstimatesSettingsCard')),
        findsOneWidget,
      );
      expect(find.text(FoodEstimateConsent.settingsLine), findsOneWidget);
      expect(on(), isFalse);

      await tapKey(tester, 'foodEstimatesSwitch');
      expect(location(container), '/food-consent');
      await tapKey(tester, 'foodConsentNotNow');
      expect(location(container), '/settings');
      expect(on(), isFalse);
      expect(consent.agreed, isNull);

      await tapKey(tester, 'foodEstimatesSwitch');
      await tapKey(tester, 'foodConsentAllow');
      expect(location(container), '/settings');
      expect(on(), isTrue);
      expect(consent.agreed, FoodEstimateConsent.currentVersion);

      await tapKey(tester, 'foodEstimatesSwitch');
      expect(location(container), '/settings');
      expect(on(), isFalse);
      expect(consent.agreed, isNull);
      expect(
        isFoodEstimateConsentGiven(
          container.read(foodEstimateConsentGivenProvider),
        ),
        isFalse,
      );

      expect(
        client
            .sent('button_tapped')
            .where((p) => p['button'] == 'turnOnFoodEstimates'),
        hasLength(2),
      );
      expect(consentEvents(), [
        ('settingsFoodEstimates', false),
        ('settingsFoodEstimates', true),
      ]);
    });

    testWidgets('not subscribed: on opens the paywall first', (tester) async {
      final store = InMemorySubscriptionRepository();
      final container = await pumpApp(tester, subscription: store);
      await openSettings(tester);
      await tapKey(tester, 'foodEstimatesSwitch');
      expect(location(container), '/subscribe');
      await tapKey(tester, 'paywallNotNow');
      expect(location(container), '/settings');
      expect(consent.agreed, isNull);
      expect(tester.widget<Switch>(switchFinder).value, isFalse);
    });
  });

  testWidgets('the paywall from Settings → Subscription lists food estimates '
      'where food logging is bound', (tester) async {
    final store = InMemorySubscriptionRepository();
    await pumpApp(tester, subscription: store);
    await openSettings(tester);
    await tapKey(tester, 'subscriptionSeePlans');
    expect(paywall, findsOneWidget);
    expect(find.text(PaywallCopy.foodEstimates), findsOneWidget);
  });
}

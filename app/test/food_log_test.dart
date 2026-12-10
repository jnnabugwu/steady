import 'package:analytics/analytics.dart' show AnalyticsScreen;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:health_sync_data/health_sync_data.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:onboarding_domain/onboarding_domain.dart';
import 'package:steady/app_router.dart';
import 'package:steady/main.dart';
import 'package:steady/onboarding.dart';
import 'package:steady/providers.dart';
import 'package:steady/screen_tracking.dart';
import 'package:steady/today_screen.dart';
import 'package:steady/usage_sharing.dart';
import 'package:subscription_domain/subscription_domain.dart';
import 'package:subscription_domain/testing/in_memory_subscription_repository.dart';
import 'package:subscription_presentation/subscription_presentation.dart';

import 'helpers/fake_post_hog.dart';

/// Food logging in the real app (#202): Today's food card, Log food and an
/// entry, wired through `app_router.dart` to Apple Health (an in-memory
/// `HealthKitRepository` under the real `HealthFoodLogRepository`, so the
/// write permission goes through `requestFoodWriteAccess`), the paywall and
/// the food-estimate consent.
void main() {
  final logFood = find.byType(FoodLogModule);
  final tabBar = find.byKey(const Key('appTabBar'));

  late InMemoryHealthKitRepository health;
  late FakeFoodEstimator estimator;
  late InMemoryFoodEstimateConsentRepository consent;
  late InMemorySavedFoodRepository saved;
  late FakePostHogClient client;

  setUp(() async {
    health = InMemoryHealthKitRepository(
      status: HealthAuthorizationStatus.requested,
    );
    estimator = FakeFoodEstimator();
    consent = InMemoryFoodEstimateConsentRepository();
    await consent.giveConsent(FoodEstimateConsent.currentVersion);
    saved = InMemorySavedFoodRepository();
    client = FakePostHogClient();
  });

  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    bool food = true,
    FoodTracking? tracking,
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
    final postHog = sharingPostHog(client);
    final container = ProviderContainer(
      overrides: [
        ...appProviderOverridesFor(isIOS: false),
        if (food) ...[
          healthKitRepositoryProvider.overrideWithValue(health),
          foodLogSupportAvailableProvider.overrideWithValue(true),
          foodLogRepositoryProvider.overrideWith(
            (ref) => HealthFoodLogRepository(health),
          ),
          foodEstimatorProvider.overrideWithValue(estimator),
          pendingEstimateRepositoryProvider.overrideWithValue(
            InMemoryPendingEstimateRepository(),
          ),
          foodEstimateConsentRepositoryProvider.overrideWithValue(consent),
          savedFoodRepositoryProvider.overrideWithValue(saved),
        ],
        if (tracking != null)
          onboardingFoodTrackingProvider.overrideWith((ref) async => tracking),
        if (subscription != null) ...[
          subscriptionSupportAvailableProvider.overrideWithValue(true),
          subscriptionRepositoryProvider.overrideWithValue(subscription),
        ],
        postHogAnalyticsProvider.overrideWithValue(postHog),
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

  /// Log food, from the + beside the bar (#229): Describe it.
  Future<void> openLogFood(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('glassTabBarAdd')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addSheetDescribe')));
    await tester.pumpAndSettle();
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

  group('where food logging is not bound (the Mac)', () {
    testWidgets('no food card, and /food/log goes home', (tester) async {
      final container = await pumpApp(
        tester,
        food: false,
        coldStart: '/food/log',
      );
      expect(location(container), '/');
      expect(find.byKey(const Key('foodTodayCard')), findsNothing);
      expect(logFood, findsNothing);
    });

    testWidgets('/food/entries/<id> goes home too', (tester) async {
      final container = await pumpApp(
        tester,
        food: false,
        coldStart: '/food/entries/abc',
      );
      expect(location(container), '/');
    });

    testWidgets('/food/saved goes home too', (tester) async {
      final container = await pumpApp(
        tester,
        food: false,
        coldStart: '/food/saved',
      );
      expect(location(container), '/');
      expect(find.byType(SavedFoodsModule), findsNothing);
    });
  });

  testWidgets('Today shows the food card under the tiles; the Cal AI '
      'answer makes it compact', (tester) async {
    await pumpApp(tester);
    expect(find.byKey(const Key('foodTodayEmpty')), findsOneWidget);
    expect(find.byKey(const Key('foodTodayCalAiNote')), findsNothing);
  });

  testWidgets('Cal AI: no empty card on Today; Log food says it would '
      'count twice', (tester) async {
    await pumpApp(tester, tracking: FoodTracking.calAi);
    expect(find.byKey(const Key('foodTodayCard')), findsNothing);
    await openLogFood(tester);
    expect(find.byKey(const Key('foodLogCalAiNote')), findsOneWidget);
  });

  testWidgets('add by hand from Today: Health is asked the first time, the '
      'food is saved there, and Today follows at once', (tester) async {
    final container = await pumpApp(tester);
    await openLogFood(tester);
    expect(location(container), '/food/log');
    expect(logFood, findsOneWidget);
    expect(tabBar, findsNothing);

    await tapKey(tester, 'foodLogByHandInstead');
    await tester.enterText(find.byKey(const Key('foodItemName')), 'Apple');
    await tester.enterText(find.byKey(const Key('foodItemKcal')), '95');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogSave');

    expect(health.requestFoodWriteAccessCalls, 1);
    expect(health.foodEntries.values.single.kcal, 95);
    expect(location(container), '/');
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('95'), findsWidgets);
    expect(client.sent('food_logged'), [
      {'method': 'manual', 'items': 1, 'edited': false},
    ]);
  });

  testWidgets('Health write turned off: the screen says where, nothing is '
      'saved', (tester) async {
    health.allowFoodWriteWhenAsked = false;
    await pumpApp(tester);
    await openLogFood(tester);
    await tapKey(tester, 'foodLogByHandInstead');
    await tester.enterText(find.byKey(const Key('foodItemKcal')), '95');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogSave');
    expect(find.byKey(const Key('foodLogOpenSettings')), findsOneWidget);
    expect(health.foodEntries, isEmpty);
  });

  testWidgets('describe and estimate, subscribed with consent: the review, '
      'then Apple Health', (tester) async {
    final store = InMemorySubscriptionRepository();
    await store.purchase(SubscriptionPlan.monthly);
    final container = await pumpApp(tester, subscription: store);
    await openLogFood(tester);
    await tester.enterText(find.byKey(const Key('foodLogWords')), 'two eggs');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogEstimate');
    expect(find.byType(PaywallModule), findsNothing);
    expect(find.text('Review'), findsOneWidget);
    expect(estimator.sent.single.requestId, isNotEmpty);
    await tapKey(tester, 'foodLogSave');
    expect(location(container), '/');
    expect(health.foodEntries.values.single.estimated, isTrue);
  });

  testWidgets('not subscribed: Estimate opens the paywall; "Not now" sends '
      'nothing', (tester) async {
    await pumpApp(tester, subscription: InMemorySubscriptionRepository());
    await openLogFood(tester);
    expect(find.byKey(const Key('foodLogEstimateIsPaid')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('foodLogWords')), 'two eggs');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogEstimate');
    expect(find.byType(PaywallModule), findsOneWidget);
    await tapKey(tester, 'paywallNotNow');
    expect(logFood, findsOneWidget);
    expect(estimator.sent, isEmpty);
  });

  testWidgets('an entry opens inside the Today tab, and a cold start to it '
      'lands with Today beneath', (tester) async {
    health.foodWritePermission = HealthWriteStatus.allowed;
    final saved = await HealthFoodLogRepository(health).saveMeal(const [
      FoodItemDraft(name: 'Latte', kcal: 190),
    ], eatenAt: DateTime.now().subtract(const Duration(minutes: 1)));
    final id = saved.fold((f) => throw f, (e) => e.single.entryId);
    final container = await pumpApp(tester, coldStart: '/food/entries/$id');
    expect(location(container), '/food/entries/$id');
    expect(find.byType(FoodEntryModule), findsOneWidget);
    expect(tabBar, findsOneWidget);

    await tapKey(tester, 'foodEntryDelete');
    await tapKey(tester, 'foodEntryDeleteYes');
    expect(health.foodEntries, isEmpty);
    expect(location(container), '/');
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(find.text('Latte'), findsNothing);
  });

  group('saved and recent foods (#237)', () {
    testWidgets('by hand with "Save for next time": the food is kept, and '
        'the + sheet logs it again in one tap, with Undo', (tester) async {
      final container = await pumpApp(tester);
      await openLogFood(tester);
      await tapKey(tester, 'foodLogByHandInstead');
      await tester.enterText(find.byKey(const Key('foodItemName')), 'Oats');
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '150');
      await tester.pumpAndSettle();
      await tapKey(tester, 'foodLogSaveFood');
      await tapKey(tester, 'foodLogSave');
      expect(saved.foods.values.single.name, 'Oats');
      expect(health.foodEntries, hasLength(1));

      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      final id = saved.foods.values.single.id;
      await tapKey(tester, 'foodPortion-two');
      await tapKey(tester, 'savedFood-$id');

      expect(location(container), '/');
      expect(health.foodEntries, hasLength(2));
      expect(health.foodEntries.values.map((e) => e.kcal), contains(300));
      expect(find.byKey(const Key('foodLoggedBanner')), findsOneWidget);
      expect(client.sent('food_logged').last, {
        'method': 'saved',
        'items': 1,
        'edited': false,
      });

      await tester.tap(find.byKey(const Key('foodLoggedUndo')));
      await tester.pumpAndSettle();
      expect(health.foodEntries, hasLength(1));
      expect(health.foodEntries.values.single.kcal, 150);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('foodLoggedBanner')), findsNothing);
    });

    testWidgets('a food logged before shows under recents and logs again '
        'as recent', (tester) async {
      health.foodWritePermission = HealthWriteStatus.allowed;
      await HealthFoodLogRepository(health).saveMeal(const [
        FoodItemDraft(name: 'Latte', kcal: 190),
      ], eatenAt: DateTime.now().subtract(const Duration(hours: 1)));
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'recentFood-0');
      expect(health.foodEntries, hasLength(2));
      expect(client.sent('food_logged').last['method'], 'recent');
    });

    testWidgets("the sheet's Edit and Settings' Edit open the saved foods "
        'screen', (tester) async {
      await saved.addSavedFood(const FoodItemDraft(name: 'Oats', kcal: 150));
      final container = await pumpApp(tester);
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFoodsEdit');
      expect(location(container), '/food/saved');
      expect(find.byType(SavedFoodsModule), findsOneWidget);
      expect(tabBar, findsNothing);
      await tapKey(tester, 'savedFoodsBack');
      expect(location(container), '/');

      container.read(routerProvider).go('/settings');
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFoodsEditButton');
      expect(find.byType(SavedFoodsModule), findsOneWidget);
    });
  });

  test('the food screens have their own usage screen names', () {
    expect(analyticsScreenFor('/food/log'), AnalyticsScreen.foodLog);
    expect(
      analyticsScreenFor('/food/entries/:entryId'),
      AnalyticsScreen.foodEntry,
    );
    expect(analyticsScreenFor('/food/saved'), AnalyticsScreen.savedFoods);
  });
}

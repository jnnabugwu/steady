import 'dart:typed_data';

import 'package:analytics/analytics.dart' show AnalyticsScreen;
import 'package:announcements_domain/testing.dart';
import 'package:announcements_presentation/announcements_presentation.dart';
import 'package:failures/failures.dart';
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
import 'package:steady/announcements.dart';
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
  late FakeFoodPhotoSource photoSource;
  late InMemoryFoodPhotoStore photoStore;
  late List<_FakeCamera> cameras;

  setUp(() async {
    photoSource = FakeFoodPhotoSource(reported: CameraPermission.allowed);
    photoStore = InMemoryFoodPhotoStore();
    cameras = [];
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
    bool photos = false,
    FoodTracking? tracking,
    InMemorySubscriptionRepository? subscription,
    InMemoryAnnouncementRepository? announcements,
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
          if (photos) ...[
            foodPhotoSourceProvider.overrideWithValue(photoSource),
            foodPhotoShrinkerProvider.overrideWithValue(_PassThroughShrinker()),
            foodPhotoStoreProvider.overrideWithValue(photoStore),
            foodCameraFactoryProvider.overrideWithValue(
              () => (cameras..add(_FakeCamera())).last,
            ),
          ],
          savedFoodRepositoryProvider.overrideWithValue(saved),
          mealRepositoryProvider.overrideWithValue(InMemoryMealRepository()),
        ],
        if (tracking != null)
          onboardingFoodTrackingProvider.overrideWith((ref) async => tracking),
        if (subscription != null) ...[
          subscriptionSupportAvailableProvider.overrideWithValue(true),
          subscriptionRepositoryProvider.overrideWithValue(subscription),
        ],
        // Today's announcements (#235), with the app's real list and rules.
        if (announcements != null) ...[
          announcementCandidatesProvider.overrideWith(steadyAnnouncements),
          announcementRepositoryProvider.overrideWithValue(announcements),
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
  });

  testWidgets('Cal AI: no empty card on Today; Log food never tells them '
      'not to log here', (tester) async {
    await pumpApp(tester, tracking: FoodTracking.calAi);
    expect(find.byKey(const Key('foodTodayCard')), findsNothing);
    await openLogFood(tester);
    expect(find.textContaining('Cal AI'), findsNothing);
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

  testWidgets("Today's food card shows the day's macros from Apple Health, "
      "other apps' and Steady's, and follows a save at once (#232)", (
    tester,
  ) async {
    final now = DateTime.now();
    health.days[DateTime(now.year, now.month, now.day)] = HealthDayTotals(
      date: DateTime(now.year, now.month, now.day),
      caloriesEatenOther: 500,
      proteinGramsOther: 20,
      carbsGramsOther: 60,
    );
    await pumpApp(tester);
    expect(find.byKey(const Key('foodTodayMacros')), findsOneWidget);
    expect(find.text('Protein 20 g'), findsOneWidget);
    expect(find.text('Carbs 60 g'), findsOneWidget);
    expect(find.byKey(const Key('foodMacroFat')), findsNothing);

    await openLogFood(tester);
    await tapKey(tester, 'foodLogByHandInstead');
    await tester.enterText(find.byKey(const Key('foodItemKcal')), '200');
    await tester.enterText(find.byKey(const Key('foodItemProtein')), '15');
    await tester.enterText(find.byKey(const Key('foodItemFat')), '9');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogSave');

    expect(health.foodEntries.values.single.proteinGrams, 15);
    expect(find.text('Protein 35 g'), findsOneWidget);
    expect(find.text('Carbs 60 g'), findsOneWidget);
    expect(find.text('Fat 9 g'), findsOneWidget);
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

  testWidgets('describe and estimate, subscribed with consent: back on Today '
      'at once, a row that counts nothing, the banner, then the review and '
      'Apple Health', (tester) async {
    final store = InMemorySubscriptionRepository();
    await store.purchase(SubscriptionPlan.monthly);
    final container = await pumpApp(tester, subscription: store);
    await openLogFood(tester);
    await tester.enterText(find.byKey(const Key('foodLogWords')), 'two eggs');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogEstimate');
    expect(find.byType(PaywallModule), findsNothing);
    expect(location(container), '/');
    expect(logFood, findsNothing);

    final id = estimator.sent.single.requestId;
    expect(id, isNotEmpty);
    expect(find.byKey(Key('foodTodayPending-$id')), findsOneWidget);
    expect(find.byKey(Key('foodTodayPendingReady-$id')), findsOneWidget);
    expect(find.byKey(const Key('foodReadyBanner')), findsOneWidget);
    // Nothing pending is counted: Health has no entry yet, and Today's
    // calories show no 180 until it's checked.
    expect(health.foodEntries, isEmpty);
    expect(find.text('180'), findsNothing);

    await tapKey(tester, 'foodReadyBannerReview');
    expect(location(container), '/food/review/$id');
    expect(find.byKey(const Key('foodReadyBanner')), findsNothing);
    expect(find.text('Scrambled eggs'), findsWidgets);
    await tapKey(tester, 'foodLogSave');
    expect(location(container), '/');
    expect(health.foodEntries.values.single.estimated, isTrue);
    expect(find.byKey(Key('foodTodayPending-$id')), findsNothing);
    expect(find.text('180 cal'), findsWidgets);
    final pending = await container
        .read(pendingEstimateRepositoryProvider)
        .pending();
    expect(pending.fold((f) => throw f, (meals) => meals), isEmpty);
  });

  testWidgets('a pending estimate opens from its row after the banner is '
      'closed', (tester) async {
    final store = InMemorySubscriptionRepository();
    await store.purchase(SubscriptionPlan.monthly);
    final container = await pumpApp(tester, subscription: store);
    await openLogFood(tester);
    await tester.enterText(find.byKey(const Key('foodLogWords')), 'two eggs');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogEstimate');
    final id = estimator.sent.single.requestId;
    await tapKey(tester, 'foodReadyBannerClose');
    expect(find.byKey(const Key('foodReadyBanner')), findsNothing);
    await tapKey(tester, 'foodTodayPendingReview-$id');
    expect(location(container), '/food/review/$id');
    expect(find.byKey(const Key('foodLogSave')), findsOneWidget);
  });

  testWidgets('a meal the proxy refused as not subscribed: Try again reads '
      'the subscription again and shows the paywall, even when the cached '
      'status says subscribed', (tester) async {
    final store = InMemorySubscriptionRepository();
    await store.purchase(SubscriptionPlan.monthly);
    estimator.results.add(const Err(FoodEstimateNotSubscribedFailure()));
    await pumpApp(tester, subscription: store);
    await openLogFood(tester);
    await tester.enterText(find.byKey(const Key('foodLogWords')), 'soup');
    await tester.pumpAndSettle();
    await tapKey(tester, 'foodLogEstimate');
    final id = estimator.sent.single.requestId;

    await tapKey(tester, 'foodTodayPendingRetry-$id');
    expect(find.byType(PaywallModule), findsOneWidget);
    await tapKey(tester, 'paywallNotNow');
    expect(estimator.sent, hasLength(1));
  });

  testWidgets('a cold start to a review that is gone says so, with Today '
      'beneath', (tester) async {
    final container = await pumpApp(tester, coldStart: '/food/review/gone');
    expect(location(container), '/food/review/gone');
    await tapKey(tester, 'foodLogReviewGoneClose');
    expect(location(container), '/');
    expect(find.byType(TodayScreen), findsOneWidget);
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

  group('Snap a photo (#230)', () {
    testWidgets('the + sheet has no photo row where photos are not bound, '
        'and /food/photo goes home', (tester) async {
      final container = await pumpApp(tester, coldStart: '/food/photo');
      expect(location(container), '/');
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      // Photo opens barcode and label, but no Snap a photo.
      await tapKey(tester, 'addSheetPhotoGroup');
      expect(find.byKey(const Key('addSheetBarcode')), findsOneWidget);
      expect(find.byKey(const Key('addSheetPhoto')), findsNothing);
    });

    testWidgets('subscribed with consent: + → Snap a photo opens the camera '
        'over the shell; the shutter and Estimate go back to Today with a '
        'waiting photo row, and the photo is kept until its estimate is '
        'back', (tester) async {
      final store = InMemorySubscriptionRepository();
      await store.purchase(SubscriptionPlan.monthly);
      final container = await pumpApp(
        tester,
        photos: true,
        subscription: store,
      );
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'addSheetPhotoGroup');
      await tapKey(tester, 'addSheetPhoto');
      expect(location(container), '/food/photo');
      expect(find.byType(FoodPhotoModule), findsOneWidget);
      expect(tabBar, findsNothing);
      expect(cameras.single.isOpen, isTrue);

      await tapKey(tester, 'foodPhotoShutter');
      expect(cameras.single.isOpen, isFalse);
      await tapKey(tester, 'foodPhotoEstimate');
      expect(location(container), '/');
      final sent = estimator.sent.single;
      expect(sent, isA<PhotoFoodEstimateRequest>());
      // The estimate came back (the fake answers at once), so the photo is
      // gone from the phone.
      expect(photoStore.photos, isEmpty);
      expect(photoStore.deleted, [sent.requestId]);
      expect(find.byKey(Key('foodTodayPending-${sent.requestId}')), findsOne);
      expect(client.sent('button_tapped').map((e) => e['button']), [
        'addSheet',
        'addPhoto',
      ]);
    });

    testWidgets('not subscribed: Snap a photo opens the paywall first, and '
        '"Not now" never opens the camera', (tester) async {
      await pumpApp(
        tester,
        photos: true,
        subscription: InMemorySubscriptionRepository(),
      );
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'addSheetPhotoGroup');
      await tapKey(tester, 'addSheetPhoto');
      expect(find.byType(PaywallModule), findsOneWidget);
      await tapKey(tester, 'paywallNotNow');
      expect(find.byType(FoodPhotoModule), findsNothing);
      expect(cameras, isEmpty);
      expect(photoSource.sheetsShown, 0);
    });

    testWidgets('Describe it instead replaces the camera with Log food', (
      tester,
    ) async {
      final store = InMemorySubscriptionRepository();
      await store.purchase(SubscriptionPlan.monthly);
      final container = await pumpApp(
        tester,
        photos: true,
        subscription: store,
      );
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'addSheetPhotoGroup');
      await tapKey(tester, 'addSheetPhoto');
      await tapKey(tester, 'foodPhotoDescribe');
      expect(location(container), '/food/log');
      expect(logFood, findsOneWidget);
      expect(cameras.single.isOpen, isFalse);
    });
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
      // The portion is one pill that cycles: 1×, 1½×, 2×.
      await tapKey(tester, 'foodPortionCycle');
      await tapKey(tester, 'foodPortionCycle');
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

  group('See all (#369)', () {
    testWidgets('a row logs from the screen with the undo banner; Create a '
        'meal opens its screen', (tester) async {
      await saved.addSavedFood(const FoodItemDraft(name: 'Oats', kcal: 150));
      final container = await pumpApp(tester);
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'savedFoodsEdit');
      expect(find.text('What’s on the menu?'), findsOneWidget);

      final id =
          ((await saved.savedFoods()) as Ok<List<SavedFood>>).value.first.id;
      await tapKey(tester, 'savedFoodLog-$id');
      await tester.pumpAndSettle();
      expect(health.foodEntries, hasLength(1));
      expect(find.text('Logged Oats'), findsOneWidget);
      expect(find.byType(SavedFoodsModule), findsOneWidget);

      await tapKey(tester, 'seeAllCreateMeal');
      expect(location(container), '/food/meals/new');
      expect(find.byType(CreateMealModule), findsOneWidget);
    });
  });

  group('meal_saved (#371)', () {
    testWidgets('saving a meal sends its item count and where from, and '
        'never its name or a number', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('glassTabBarAdd')));
      await tester.pumpAndSettle();
      await tapKey(tester, 'addSheetCreateMeal');
      await tester.enterText(
        find.byKey(const Key('mealNameField')),
        'Secret bowl',
      );
      await tapKey(tester, 'mealAddItems');
      await tapKey(tester, 'mealPickerByHand');
      await tester.enterText(find.byKey(const Key('foodItemName')), 'Banana');
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '105');
      await tester.pump();
      await tapKey(tester, 'mealPickerAddTyped');
      await tapKey(tester, 'mealPickerDone');
      await tapKey(tester, 'mealSave');
      await tester.pumpAndSettle();
      expect(client.sent('meal_saved'), [
        {'items': 1, 'from': 'createMeal'},
      ]);
      expect(client.sent('meal_saved').toString(), isNot(contains('Secret')));
    });
  });

  group("Today's food-logging announcement (#235)", () {
    final title = find.text(foodLogAnnouncement.title);

    testWidgets('"Try it" opens the + sheet, and it is seen once', (
      tester,
    ) async {
      final seen = InMemoryAnnouncementRepository();
      await pumpApp(tester, announcements: seen);
      expect(title, findsOneWidget);
      expect(find.text(foodLogAnnouncement.body), findsOneWidget);

      await tapKey(tester, 'announcementOpen');
      expect(find.byType(AddSheet), findsOneWidget);
      expect(seen.seenIds, {foodLogAnnouncement.id});
      expect(client.sent('button_tapped'), [
        {'button': 'openAnnouncement'},
      ]);
      expect(title, findsNothing);
    });

    testWidgets('"Not now" hides it, and nothing opens', (tester) async {
      final seen = InMemoryAnnouncementRepository();
      await pumpApp(tester, announcements: seen);
      await tapKey(tester, 'announcementDismiss');
      expect(title, findsNothing);
      expect(find.byType(AddSheet), findsNothing);
      expect(seen.seenIds, {foodLogAnnouncement.id});
    });

    testWidgets('logging food from the + takes it away at once', (
      tester,
    ) async {
      final seen = InMemoryAnnouncementRepository();
      await pumpApp(tester, announcements: seen);
      expect(title, findsOneWidget);

      await openLogFood(tester);
      await tapKey(tester, 'foodLogByHandInstead');
      await tester.enterText(find.byKey(const Key('foodItemName')), 'Apple');
      await tester.enterText(find.byKey(const Key('foodItemKcal')), '95');
      await tester.pumpAndSettle();
      await tapKey(tester, 'foodLogSave');

      expect(find.byType(TodayScreen), findsOneWidget);
      expect(title, findsNothing);
      // Not dismissed: it's no longer for this person.
      expect(seen.seenIds, isEmpty);
    });

    testWidgets('someone who already logged food is never told', (
      tester,
    ) async {
      health.foodWritePermission = HealthWriteStatus.allowed;
      await HealthFoodLogRepository(health).saveMeal(const [
        FoodItemDraft(name: 'Latte', kcal: 190),
      ], eatenAt: DateTime.now().subtract(const Duration(minutes: 1)));
      await pumpApp(tester, announcements: InMemoryAnnouncementRepository());
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(title, findsNothing);
    });

    testWidgets('seen on this device: not shown again', (tester) async {
      await pumpApp(
        tester,
        announcements: InMemoryAnnouncementRepository({foodLogAnnouncement.id}),
      );
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(title, findsNothing);
    });
  });

  test('the food screens have their own usage screen names', () {
    expect(analyticsScreenFor('/food/photo'), AnalyticsScreen.foodPhoto);
    expect(analyticsScreenFor('/food/log'), AnalyticsScreen.foodLog);
    expect(
      analyticsScreenFor('/food/entries/:entryId'),
      AnalyticsScreen.foodEntry,
    );
    expect(analyticsScreenFor('/food/saved'), AnalyticsScreen.savedFoods);
    expect(
      analyticsScreenFor('/food/review/:mealId'),
      AnalyticsScreen.foodReview,
    );
  });
}

/// Passes a JPEG through as the shrink would leave it (the real shrink runs
/// on an isolate and has its own tests in food_log_data).
class _PassThroughShrinker implements FoodPhotoShrinker {
  @override
  ResultFuture<Uint8List> shrink(Uint8List original) async => Ok(original);
}

/// A camera like the plugin's: a preview while open, a JPEG per shot.
class _FakeCamera implements FoodCamera {
  bool isOpen = false;

  @override
  Future<Result<Unit>> open() async {
    isOpen = true;
    return const Ok(unit);
  }

  @override
  Widget preview() => const ColoredBox(color: Color(0xFF335544));

  @override
  Future<Result<Uint8List>> takePicture() async {
    if (!isOpen) return const Err(FoodPhotoCameraFailure('not open'));
    return Ok(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]));
  }

  @override
  Future<void> close() async => isOpen = false;
}

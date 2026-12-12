import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'helpers.dart';

void main() {
  late FoodFakes fakes;
  late List<String> reviewed;

  setUp(() {
    fakes = FoodFakes();
    reviewed = [];
  });

  const bowl = FoodEstimate(
    items: [
      EstimatedItem(
        name: 'Burrito bowl',
        kcal: 640,
        confidence: EstimateConfidence.medium,
      ),
    ],
  );

  /// Estimates a meal described at lunch, in the app, and pumps the banner.
  Future<String> estimateOnScreen(WidgetTester tester) async {
    fakes.estimator.results.add(const Ok(bowl));
    await pumpFood(
      tester,
      fakes,
      FoodEstimateReadyBanner(onReview: reviewed.add),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FoodEstimateReadyBanner)),
    );
    late String id;
    await tester.runAsync(() async {
      final meals = container.read(pendingMealsProvider.notifier);
      final started = await meals.estimateMealInBackground(
        kind: FoodEstimateKind.described,
        locale: 'en-US',
        text: 'burrito bowl',
      );
      id = (started as Ok<PendingEstimate>).value.id;
      await meals.settled;
    });
    await tester.pumpAndSettle();
    return id;
  }

  testWidgets('an estimate back on screen: the line and one action, Review', (
    tester,
  ) async {
    final id = await estimateOnScreen(tester);
    expect(
      find.text(
        'Your lunch estimate is ready. Check it, then it’s saved to Apple '
        'Health.',
      ),
      findsOneWidget,
    );
    expect(find.byType(PrimaryButton), findsOneWidget);
    await tapKey(tester, 'foodReadyBannerReview');
    await tester.pumpAndSettle();
    expect(reviewed, [id]);
    expect(find.byKey(const Key('foodReadyBanner')), findsNothing);
    // No notification while Steady is on screen.
    expect(fakes.notifications.posted, isEmpty);
  });

  testWidgets('close hides it; the meal keeps waiting', (tester) async {
    await estimateOnScreen(tester);
    await tapKey(tester, 'foodReadyBannerClose');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodReadyBanner')), findsNothing);
    expect(fakes.pending.stored.single.state, PendingEstimateState.ready);
  });

  testWidgets('it goes when the meal is discarded from its row', (
    tester,
  ) async {
    final id = await estimateOnScreen(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FoodEstimateReadyBanner)),
    );
    await tester.runAsync(
      () =>
          container.read(pendingMealsProvider.notifier).discardPendingMeal(id),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('foodReadyBanner')), findsNothing);
  });

  testWidgets('off screen: no banner; the notification says it instead', (
    tester,
  ) async {
    fakes.onScreen = false;
    final id = await estimateOnScreen(tester);
    expect(find.byKey(const Key('foodReadyBanner')), findsNothing);
    expect(fakes.notifications.posted, [id]);
  });

  testWidgets('nothing where food logging is not bound', (tester) async {
    fakes.supported = false;
    await pumpFood(
      tester,
      fakes,
      FoodEstimateReadyBanner(onReview: reviewed.add),
    );
    expect(find.byKey(const Key('foodReadyBanner')), findsNothing);
  });

  group('askEstimateNotificationsOnce', () {
    Future<EstimateNotificationPermission?> ask(
      WidgetTester tester,
      FakeFoodEstimateNotifications notifications, {
      String? tap,
    }) async {
      await pumpFood(tester, fakes, const Scaffold(child: SizedBox()));
      final context = tester.element(find.byType(Scaffold));
      final answer = askEstimateNotificationsOnce(context, notifications);
      await tester.pumpAndSettle();
      if (tap != null) {
        expect(find.byKey(const Key('foodNotifyPrompt')), findsOneWidget);
        expect(find.text('Know when it’s ready?'), findsOneWidget);
        await tapKey(tester, tap);
        await tester.pumpAndSettle();
      } else {
        expect(find.byKey(const Key('foodNotifyPrompt')), findsNothing);
      }
      return await answer;
    }

    testWidgets('never asked: the line, then iOS’s sheet; then never again', (
      tester,
    ) async {
      final notifications = FakeFoodEstimateNotifications();
      expect(
        await ask(tester, notifications, tap: 'foodNotifyContinue'),
        EstimateNotificationPermission.allowed,
      );
      expect(notifications.sheetsShown, 1);
      expect(await ask(tester, notifications), isNull);
      expect(notifications.sheetsShown, 1);
    });

    testWidgets('"Not now": no sheet, and not asked again', (tester) async {
      final notifications = FakeFoodEstimateNotifications();
      expect(await ask(tester, notifications, tap: 'foodNotifyNotNow'), isNull);
      expect(notifications.sheetsShown, 0);
      expect(notifications.asked, isTrue);
      expect(await ask(tester, notifications), isNull);
    });

    testWidgets('already allowed (the check-in reminder asked): nothing', (
      tester,
    ) async {
      final notifications = FakeFoodEstimateNotifications(
        reported: EstimateNotificationPermission.allowed,
        sheetAlreadyShown: true,
      );
      expect(await ask(tester, notifications), isNull);
      expect(notifications.sheetsShown, 0);
    });

    testWidgets('iOS 27 says denied before it ever asked: Steady still asks '
        'once, and iOS shows its sheet', (tester) async {
      final notifications = FakeFoodEstimateNotifications(
        reported: EstimateNotificationPermission.denied,
      );
      expect(
        await ask(tester, notifications, tap: 'foodNotifyContinue'),
        EstimateNotificationPermission.allowed,
      );
      expect(notifications.sheetsShown, 1);
    });
  });
}

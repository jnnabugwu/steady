import 'dart:async';

import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

/// Estimates in the background (#231): `PendingMeals`, with a fake clock,
/// a fake notification center (which behaves like iOS's: no posting
/// without permission) and a fake background task.
void main() {
  // Wednesday, Dec 9 2026, 12:30: lunch.
  var now = DateTime(2026, 12, 9, 12, 30);
  late InMemoryPendingEstimateRepository pending;
  late FakeFoodEstimator estimator;
  late FakeFoodEstimateNotifications notifications;
  late FakeFoodBackgroundWork background;
  late bool onScreen;
  late ProviderContainer container;

  ProviderContainer build({FoodEstimator? using}) => ProviderContainer(
    overrides: [
      pendingEstimateRepositoryProvider.overrideWithValue(pending),
      foodEstimatorProvider.overrideWithValue(using ?? estimator),
      foodEstimateNotificationsProvider.overrideWithValue(notifications),
      foodBackgroundWorkProvider.overrideWithValue(background),
      foodAppOnScreenProvider.overrideWithValue(() => onScreen),
      foodLogClockProvider.overrideWithValue(() => now),
    ],
  );

  setUp(() {
    now = DateTime(2026, 12, 9, 12, 30);
    pending = InMemoryPendingEstimateRepository(clock: () => now);
    estimator = FakeFoodEstimator();
    notifications = FakeFoodEstimateNotifications(
      reported: EstimateNotificationPermission.allowed,
      sheetAlreadyShown: true,
    );
    background = FakeFoodBackgroundWork();
    onScreen = true;
    container = build();
  });

  tearDown(() => container.dispose());

  PendingMeals meals() => container.read(pendingMealsProvider.notifier);
  Future<List<PendingMeal>> rows() =>
      container.read(pendingMealsProvider.future);
  Future<void> settle() => meals().settled;

  const bowl = FoodEstimate(
    items: [
      EstimatedItem(
        name: 'Burrito bowl',
        kcal: 640,
        confidence: EstimateConfidence.medium,
      ),
      EstimatedItem(
        name: 'Chips',
        kcal: 140,
        confidence: EstimateConfidence.high,
      ),
    ],
  );

  Future<PendingEstimate> start([String text = 'burrito bowl']) async {
    await rows();
    final started = await meals().estimateMealInBackground(
      kind: FoodEstimateKind.described,
      locale: 'en-US',
      text: text,
    );
    return (started as Ok<PendingEstimate>).value;
  }

  test('a meal is a row at once, estimating, while its request runs', () async {
    final gate = _GatedEstimator();
    container.dispose();
    container = build(using: gate);

    final meal = await start();
    final row = (await rows()).single;
    expect(row.id, meal.id);
    expect(row.status, PendingMealStatus.estimating);
    expect(row.sending, isTrue);
    // Under a background task, until the answer is back.
    expect(background.names, ['Food estimate']);
    expect(background.running, 1);

    gate.answer.complete(const Ok(bowl));
    await settle();
    expect(background.running, 0);
    expect((await rows()).single.status, PendingMealStatus.ready);
  });

  group('when it comes back', () {
    test('on screen: the banner, and no notification', () async {
      estimator.results.add(const Ok(bowl));
      final meal = await start();
      await settle();

      expect(container.read(readyEstimateBannerProvider), meal.id);
      expect(notifications.posted, isEmpty);
      final row = (await rows()).single;
      expect(row.status, PendingMealStatus.ready);
      expect(row.meal.estimate, bowl);
    });

    test('off screen: one notification, with the items and "about" '
        'calories, posted inside the background task', () async {
      final gate = _GatedEstimator();
      container.dispose();
      container = build(using: gate);
      final meal = await start();
      onScreen = false;
      var runningWhenPosted = -1;
      notifications.onPost = () => runningWhenPosted = background.running;

      gate.answer.complete(const Ok(bowl));
      await settle();

      expect(notifications.posted, [meal.id]);
      expect(runningWhenPosted, 1);
      expect(notifications.delivered[meal.id], (
        title: 'Your lunch estimate is ready',
        body:
            'Burrito bowl and chips, about 780 cal. Check it, then it’s saved '
            'to Apple Health.',
      ));
      expect(container.read(readyEstimateBannerProvider), isNull);
    });

    test('off screen with notifications off: nothing is posted, and the row '
        'still says it’s ready', () async {
      notifications.reported = EstimateNotificationPermission.denied;
      onScreen = false;
      estimator.results.add(const Ok(bowl));
      await start();
      await settle();

      expect(notifications.posted, isEmpty);
      expect((await rows()).single.status, PendingMealStatus.ready);
    });

    test(
      'nothing to log: the row says so, with no banner or notification',
      () async {
        estimator.results.add(const Ok(FoodEstimate.nothingToLog));
        await start('hello');
        await settle();
        expect((await rows()).single.status, PendingMealStatus.nothingFound);
        expect(container.read(readyEstimateBannerProvider), isNull);
        onScreen = false;
        expect(notifications.posted, isEmpty);
      },
    );
  });

  group('when it fails', () {
    test(
      'on screen: the row says why; Try again sends the same request',
      () async {
        estimator.results
          ..add(const Err(FoodEstimateOfflineFailure()))
          ..add(const Ok(bowl));
        final meal = await start();
        await settle();

        final failed = (await rows()).single;
        expect(failed.status, PendingMealStatus.failed);
        expect(failed.failure, isA<FoodEstimateOfflineFailure>());

        await meals().retryMealEstimate(meal.id);
        expect(estimator.sent.map((r) => r.requestId), [meal.id, meal.id]);
        expect((await rows()).single.status, PendingMealStatus.ready);
      },
    );

    test(
      'a failed meal isn’t sent again on resume; Try again is the way',
      () async {
        estimator.results.add(const Err(FoodEstimateRefusalFailure()));
        await start();
        await settle();
        await meals().resumePendingEstimates();
        await settle();
        expect(estimator.sent, hasLength(1));
        expect((await rows()).single.status, PendingMealStatus.failed);
      },
    );

    test('off screen, a dropped connection keeps it estimating, and it’s '
        'sent again when Steady comes back', () async {
      onScreen = false;
      estimator.results
        ..add(const Err(FoodEstimateOfflineFailure()))
        ..add(const Ok(bowl));
      final meal = await start();
      await settle();
      final row = (await rows()).single;
      expect(row.status, PendingMealStatus.estimating);
      expect(row.sending, isFalse);

      onScreen = true;
      await meals().resumePendingEstimates();
      await settle();
      expect(estimator.sent.map((r) => r.requestId), [meal.id, meal.id]);
      expect((await rows()).single.status, PendingMealStatus.ready);
    });

    test('off screen, a refusal still shows in the row', () async {
      onScreen = false;
      estimator.results.add(const Err(FoodEstimateRefusalFailure()));
      await start();
      await settle();
      expect((await rows()).single.status, PendingMealStatus.failed);
    });
  });

  group('resumePendingEstimates', () {
    test('after a relaunch, a meal still estimating is sent again under its '
        'id; a ready one is not', () async {
      final gate = _GatedEstimator();
      container.dispose();
      container = build(using: gate);
      final stopped = await start('soup');
      // iOS ended Steady before the answer came.
      container.dispose();

      estimator.results.add(const Ok(bowl));
      container = build();
      await meals().resumePendingEstimates();
      await settle();
      expect(estimator.sent.single.requestId, stopped.id);

      await meals().resumePendingEstimates();
      await settle();
      expect(estimator.sent, hasLength(1));
    });

    test('a meal in flight is never sent twice', () async {
      final gate = _GatedEstimator();
      container.dispose();
      container = build(using: gate);
      await start();
      await meals().resumePendingEstimates();
      await meals().resumePendingEstimates();
      expect(gate.requests, hasLength(1));
      gate.answer.complete(const Ok(bowl));
      await settle();
    });

    test('a meal 24 hours old leaves, with its notification', () async {
      onScreen = false;
      estimator.results.add(const Ok(bowl));
      await start();
      await settle();
      expect(await rows(), hasLength(1));

      final id = pending.stored.single.id;
      expect(notifications.delivered.keys, [id]);

      now = now.add(pendingEstimateLifetime);
      await meals().resumePendingEstimates();
      expect(await rows(), isEmpty);
      expect(pending.stored, isEmpty);
      expect(notifications.delivered, isEmpty);
    });
  });

  test('discard: the meal leaves, with its notification and banner', () async {
    estimator.results.add(const Ok(bowl));
    final meal = await start();
    await settle();
    expect(container.read(readyEstimateBannerProvider), meal.id);

    expect(await meals().discardPendingMeal(meal.id), isA<Ok<Unit>>());
    expect(await rows(), isEmpty);
    expect(notifications.withdrawn, contains(meal.id));
    expect(container.read(readyEstimateBannerProvider), isNull);
  });

  test(
    'reviewed: the meal leaves the store and its notification goes',
    () async {
      onScreen = false;
      estimator.results.add(const Ok(bowl));
      final meal = await start();
      await settle();
      expect(notifications.delivered.keys, [meal.id]);

      expect(await meals().markMealReviewed(meal.id), isA<Ok<Unit>>());
      expect(pending.stored, isEmpty);
      expect(notifications.delivered, isEmpty);
      expect(await rows(), isEmpty);
    },
  );

  test('a store that can’t be read is the rows’ failure', () async {
    pending.failure = const PendingEstimateStorageFailure('disk');
    await expectLater(rows(), throwsA(isA<PendingEstimateStorageFailure>()));
  });
}

/// An estimator whose answer the test releases.
class _GatedEstimator implements FoodEstimator {
  final answer = Completer<Result<FoodEstimate>>();
  final requests = <FoodEstimateRequest>[];

  @override
  ResultFuture<Unit> checkAvailability() async => const Ok(unit);

  @override
  ResultFuture<FoodEstimate> estimate(FoodEstimateRequest request) {
    requests.add(request);
    return answer.future;
  }
}

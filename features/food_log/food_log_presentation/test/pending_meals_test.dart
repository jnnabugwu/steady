import 'dart:async';
import 'dart:typed_data';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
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
  late InMemoryFoodPhotoStore photos;
  late RecordingAnalytics analytics;
  late ProviderContainer container;

  ProviderContainer build({FoodEstimator? using}) => ProviderContainer(
    overrides: [
      pendingEstimateRepositoryProvider.overrideWithValue(pending),
      foodEstimatorProvider.overrideWithValue(using ?? estimator),
      foodEstimateNotificationsProvider.overrideWithValue(notifications),
      foodBackgroundWorkProvider.overrideWithValue(background),
      foodAppOnScreenProvider.overrideWithValue(() => onScreen),
      foodLogClockProvider.overrideWithValue(() => now),
      foodPhotoStoreProvider.overrideWithValue(photos),
      analyticsProvider.overrideWithValue(analytics),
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
    photos = InMemoryFoodPhotoStore(clock: () => now);
    analytics = RecordingAnalytics();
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

  group('usage events', () {
    final started = AnalyticsEvent.foodEstimateStarted(photo: false);
    AnalyticsEvent finished(FoodEstimateResult result, {bool photo = false}) =>
        AnalyticsEvent.foodEstimateFinished(photo: photo, result: result);

    test('a meal that comes back, and one with no food in it', () async {
      estimator.results
        ..add(const Ok(bowl))
        ..add(const Ok(FoodEstimate.nothingToLog));
      await start();
      await settle();
      await start('hello');
      await settle();
      expect(analytics.events, [
        started,
        finished(FoodEstimateResult.ready),
        started,
        finished(FoodEstimateResult.nothingFound),
      ]);
    });

    test('each failure says why', () async {
      const reasons = <(FoodEstimateFailure, FoodEstimateResult)>[
        (FoodEstimateConsentNotGivenFailure(), FoodEstimateResult.noConsent),
        (FoodEstimateTurnedOffFailure(), FoodEstimateResult.turnedOff),
        (
          FoodEstimateDeviceNotVerifiedFailure(),
          FoodEstimateResult.deviceNotVerified,
        ),
        (FoodEstimateNotSubscribedFailure(), FoodEstimateResult.notSubscribed),
        (FoodEstimateDeviceLimitFailure(), FoodEstimateResult.deviceLimit),
        (FoodEstimateOfflineFailure(), FoodEstimateResult.offline),
        (FoodEstimateRateLimitedFailure(), FoodEstimateResult.dailyLimit),
        (FoodEstimateRefusalFailure(), FoodEstimateResult.refused),
        (FoodEstimateBadRequestFailure(), FoodEstimateResult.badRequest),
        (FoodEstimateServerFailure(), FoodEstimateResult.server),
      ];
      for (final (failure, result) in reasons) {
        analytics.events.clear();
        estimator.results.add(Err(failure));
        await start();
        await settle();
        expect(analytics.events, [started, finished(result)]);
      }
    });

    test('Try again: started once, and each ending counted', () async {
      estimator.results
        ..add(const Err(FoodEstimateOfflineFailure()))
        ..add(const Ok(bowl));
      final meal = await start();
      await settle();
      await meals().retryMealEstimate(meal.id);
      expect(analytics.events, [
        started,
        finished(FoodEstimateResult.offline),
        finished(FoodEstimateResult.ready),
      ]);
    });

    test('stopped in the background and sent again: only its end', () async {
      onScreen = false;
      estimator.results
        ..add(const Err(FoodEstimateOfflineFailure()))
        ..add(const Ok(bowl));
      await start();
      await settle();
      expect(analytics.events, [started]);
      await meals().resumePendingEstimates();
      await settle();
      expect(analytics.events, [started, finished(FoodEstimateResult.ready)]);
    });

    test('back, but this iPhone couldn’t save it', () async {
      final gate = _GatedEstimator();
      container.dispose();
      container = build(using: gate);
      await start();
      pending.writeFailure = const PendingEstimateStorageFailure('disk full');
      gate.answer.complete(const Ok(bowl));
      await settle();
      expect(analytics.events, [
        started,
        finished(FoodEstimateResult.notSaved),
      ]);
    });

    test('a photo, and one that’s gone by Try again', () async {
      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      await rows();
      final meal = (await meals().estimateMealInBackground(
        kind: FoodEstimateKind.photo,
        locale: 'en-US',
        jpeg: Uint8List.fromList([0xFF, 0xD8, 0xFF, 1]),
      ) as Ok<PendingEstimate>).value;
      await settle();
      await photos.delete(meal.id);
      await meals().retryMealEstimate(meal.id);
      expect(analytics.events, [
        AnalyticsEvent.foodEstimateStarted(photo: true),
        finished(FoodEstimateResult.offline, photo: true),
        finished(FoodEstimateResult.photoGone, photo: true),
      ]);
    });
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
      'nothing to log, on screen: the row says so, with no banner',
      () async {
        estimator.results.add(const Ok(FoodEstimate.nothingToLog));
        await start('hello');
        await settle();
        expect((await rows()).single.status, PendingMealStatus.nothingFound);
        expect(container.read(readyEstimateBannerProvider), isNull);
      },
    );

    test('nothing to log, off screen: no notification', () async {
      onScreen = false;
      estimator.results.add(const Ok(FoodEstimate.nothingToLog));
      await start('hello');
      await settle();
      expect((await rows()).single.status, PendingMealStatus.nothingFound);
      expect(notifications.posted, isEmpty);
      expect(container.read(readyEstimateBannerProvider), isNull);
    });

    test('back, but the store can’t keep it: the row fails with Try again, '
        'instead of estimating for ever', () async {
      final gate = _GatedEstimator();
      container.dispose();
      container = build(using: gate);
      final meal = await start();
      pending.writeFailure = const PendingEstimateStorageFailure('disk full');
      gate.answer.complete(const Ok(bowl));
      await settle();

      final row = (await rows()).single;
      expect(row.status, PendingMealStatus.failed);
      expect(
        row.failure,
        isA<FoodEstimateServerFailure>().having(
          (f) => f.cause,
          'cause',
          isA<PendingEstimateStorageFailure>(),
        ),
      );
      expect(
        FoodLogCopy.pendingProblem(row.failure!),
        FoodLogCopy.couldntKeepEstimate,
      );
      expect(container.read(readyEstimateBannerProvider), isNull);

      // Once the store works, Try again sends the same request.
      pending.writeFailure = null;
      await meals().retryMealEstimate(meal.id);
      expect(gate.requests.map((r) => r.requestId), [meal.id, meal.id]);
      expect((await rows()).single.status, PendingMealStatus.ready);
    });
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

  group('when the store can’t take a review or a discard', () {
    test('reviewed: the meal still leaves Today and can’t be reviewed '
        'again; resume writes it once the store works', () async {
      onScreen = false;
      estimator.results.add(const Ok(bowl));
      final meal = await start();
      await settle();
      pending.writeFailure = const PendingEstimateStorageFailure('disk full');

      expect(await meals().markMealReviewed(meal.id), isA<Err<Unit>>());
      expect(await rows(), isEmpty);
      expect(meals().hasLeft(meal.id), isTrue);
      expect(notifications.delivered, isEmpty);
      // Still in the store, but a resume neither shows nor sends it.
      expect(pending.stored.single.id, meal.id);
      await meals().resumePendingEstimates();
      expect(await rows(), isEmpty);
      expect(estimator.sent, hasLength(1));

      pending.writeFailure = null;
      await meals().resumePendingEstimates();
      expect(pending.stored, isEmpty);
      expect(meals().hasLeft(meal.id), isFalse);
    });

    test('discarded: the same, and a still-estimating meal isn’t sent '
        'again', () async {
      pending.writeFailure = null;
      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      onScreen = false;
      final meal = await start();
      await settle();
      expect((await rows()).single.status, PendingMealStatus.estimating);
      pending.writeFailure = const PendingEstimateStorageFailure('disk full');

      expect(await meals().discardPendingMeal(meal.id), isA<Err<Unit>>());
      expect(await rows(), isEmpty);
      await meals().resumePendingEstimates();
      await settle();
      expect(estimator.sent, hasLength(1));

      pending.writeFailure = null;
      await meals().resumePendingEstimates();
      expect(pending.stored, isEmpty);
    });
  });

  group('a photo meal (#230)', () {
    final photo = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xDB, 1, 2]);

    Future<PendingEstimate> snap({String? note}) async {
      await rows();
      final started = await meals().estimateMealInBackground(
        kind: FoodEstimateKind.photo,
        locale: 'en-US',
        text: note,
        jpeg: photo,
      );
      return (started as Ok<PendingEstimate>).value;
    }

    test('its photo waits under its id and goes out with the request, with '
        'the line; once the estimate is back, the photo is deleted', () async {
      final gate = _GatedEstimator();
      container.dispose();
      container = build(using: gate);
      final meal = await snap(note: 'I ate half');
      expect(photos.photos.keys, [meal.id]);

      final request = gate.requests.single as PhotoFoodEstimateRequest;
      expect(request.requestId, meal.id);
      expect(request.jpeg, photo);
      expect(request.text, 'I ate half');
      expect(meal.kind, FoodEstimateKind.photo);

      gate.answer.complete(const Ok(bowl));
      await settle();
      expect(photos.photos, isEmpty);
      expect(photos.deleted, [meal.id]);
      expect((await rows()).single.status, PendingMealStatus.ready);
    });

    test('a refusal deletes it too; a dropped connection keeps it for the '
        'resend', () async {
      estimator.results.add(const Err(FoodEstimateRefusalFailure()));
      final refused = await snap();
      await settle();
      expect(photos.photos.containsKey(refused.id), isFalse);

      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      final offline = await snap();
      await settle();
      expect(photos.photos.containsKey(offline.id), isTrue);

      estimator.results.add(const Ok(bowl));
      await meals().retryMealEstimate(offline.id);
      expect(photos.photos, isEmpty);
      expect(
        estimator.sent.whereType<PhotoFoodEstimateRequest>().map(
          (r) => r.requestId,
        ),
        [refused.id, offline.id, offline.id],
      );
    });

    test('discarding it (the person cancels) deletes its photo', () async {
      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      final meal = await snap();
      await settle();
      await meals().discardPendingMeal(meal.id);
      expect(photos.photos, isEmpty);
    });

    test('the sweep on resume deletes a photo whose meal is gone, and one '
        'a day old', () async {
      // A photo left behind by a crash: no meal waits for it.
      await photos.keep('00000000-0000-4000-8000-0000000000ff', photo);
      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      onScreen = false;
      final meal = await snap();
      await settle();

      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      await meals().resumePendingEstimates();
      await settle();
      expect(photos.photos.keys, [meal.id]);

      now = now.add(pendingEstimateLifetime);
      await meals().resumePendingEstimates();
      await settle();
      expect(photos.photos, isEmpty);
      expect(await rows(), isEmpty);
    });

    test('its photo gone: the row says so, with no Try again', () async {
      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      final meal = await snap();
      await settle();
      await photos.delete(meal.id);

      await meals().retryMealEstimate(meal.id);
      final row = (await rows()).single;
      expect(row.status, PendingMealStatus.failed);
      expect(row.failure, isA<FoodEstimateBadRequestFailure>());
      expect(
        FoodLogCopy.pendingProblem(row.failure!),
        FoodLogCopy.photoGoneRow,
      );
      expect(estimator.sent, hasLength(1));
    });

    test('a photo that can’t be kept: nothing is sent, and the meal '
        'doesn’t wait', () async {
      photos.failure = const FoodPhotoStorageFailure('disk full');
      await rows();
      final started = await meals().estimateMealInBackground(
        kind: FoodEstimateKind.photo,
        locale: 'en-US',
        jpeg: photo,
      );
      expect(started, isA<Err<PendingEstimate>>());
      expect(estimator.sent, isEmpty);
      expect(pending.stored, isEmpty);
    });

    test('a photo that can’t be kept, and a discard the store can’t take: '
        'the meal stays hidden and is discarded on resume', () async {
      container.dispose();
      photos = _KeepFailsStore(
        clock: () => now,
        onKeep: () => pending.writeFailure =
            const PendingEstimateStorageFailure('disk full'),
      );
      container = build();
      await rows();
      final started = await meals().estimateMealInBackground(
        kind: FoodEstimateKind.photo,
        locale: 'en-US',
        jpeg: photo,
      );
      expect(started, isA<Err<PendingEstimate>>());
      expect(estimator.sent, isEmpty);
      final id = pending.stored.single.id;
      expect(meals().hasLeft(id), isTrue);

      // Still in the store, but never shown, and never sent on resume.
      await meals().resumePendingEstimates();
      await settle();
      expect(await rows(), isEmpty);
      expect(pending.stored, hasLength(1));
      expect(estimator.sent, isEmpty);

      pending.writeFailure = null;
      await meals().resumePendingEstimates();
      await settle();
      expect(pending.stored, isEmpty);
      expect(await rows(), isEmpty);
      expect(estimator.sent, isEmpty);
    });
  });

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

/// A photo store that can't keep a photo, and calls [onKeep] first (to
/// make the meal store fail its next write too).
class _KeepFailsStore extends InMemoryFoodPhotoStore {
  _KeepFailsStore({required this.onKeep, super.clock});

  final void Function() onKeep;

  @override
  ResultFuture<Unit> keep(String mealId, Uint8List jpeg) async {
    onKeep();
    return const Err(FoodPhotoStorageFailure('disk full'));
  }
}

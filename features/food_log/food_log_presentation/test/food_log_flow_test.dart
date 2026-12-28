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

void main() {
  final now = DateTime(2026, 12, 9, 12, 30);
  late InMemoryFoodLogRepository log;
  late FakeFoodEstimator estimator;
  late InMemoryPendingEstimateRepository pending;
  late RecordingAnalytics analytics;
  late InMemoryFoodPhotoStore photos;
  late ProviderContainer container;
  late int asked;

  // What the app's `requestFoodWriteAccess` does: ask the first time, then
  // say where it stands.
  Future<Result<FoodWriteAccess>> allow() async {
    asked++;
    await log.requestWriteAccess();
    return await log.writeAccess();
  }

  setUp(() {
    photos = InMemoryFoodPhotoStore(clock: () => now);
    log = InMemoryFoodLogRepository(clock: () => now);
    estimator = FakeFoodEstimator();
    pending = InMemoryPendingEstimateRepository(clock: () => now);
    analytics = RecordingAnalytics();
    asked = 0;
    container =
        ProviderContainer(
            overrides: [
              foodLogRepositoryProvider.overrideWithValue(log),
              foodEstimatorProvider.overrideWithValue(estimator),
              pendingEstimateRepositoryProvider.overrideWithValue(pending),
              foodLogClockProvider.overrideWithValue(() => now),
              foodAppOnScreenProvider.overrideWithValue(() => true),
              foodPhotoStoreProvider.overrideWithValue(photos),
              analyticsProvider.overrideWithValue(analytics),
            ],
          )
          // Auto-dispose: keep the flow alive for the whole test.
          ..listen(foodLogFlowProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  FoodLogFlow flow() => container.read(foodLogFlowProvider.notifier);

  void useEstimator(FoodEstimator other) {
    container.dispose();
    container = ProviderContainer(
      overrides: [
        foodLogRepositoryProvider.overrideWithValue(log),
        foodEstimatorProvider.overrideWithValue(other),
        pendingEstimateRepositoryProvider.overrideWithValue(pending),
        foodLogClockProvider.overrideWithValue(() => now),
        foodAppOnScreenProvider.overrideWithValue(() => true),
        foodPhotoStoreProvider.overrideWithValue(photos),
        analyticsProvider.overrideWithValue(analytics),
      ],
    )..listen(foodLogFlowProvider, (_, _) {});
  }

  FoodLogState state() => container.read(foodLogFlowProvider);

  EstimatedItem item(String name, int kcal, {EstimateConfidence? confidence}) =>
      EstimatedItem(
        name: name,
        kcal: kcal,
        confidence: confidence ?? EstimateConfidence.high,
        proteinGrams: 1,
      );

  Future<void> settle() =>
      container.read(pendingMealsProvider.notifier).settled;

  group('estimateMeal', () {
    test('records the meal, sends it in the background under its id, and '
        'is done at once', () async {
      final gate = _GatedEstimator();
      useEstimator(gate);
      await flow().estimateMeal('  two eggs ', locale: 'en-US');

      // Back to Today while the estimate runs.
      final sent = state() as FoodLogSent;
      final meal = pending.stored.single;
      expect(sent.mealId, meal.id);
      expect(meal.state, PendingEstimateState.estimating);
      expect(meal.text, 'two eggs');
      final request = gate.requests.single as DescribedFoodEstimateRequest;
      expect(request.requestId, meal.id);
      expect(request.locale, 'en-US');

      gate.answer.complete(Ok(FoodEstimate(items: [item('Eggs', 180)])));
      await settle();
      expect(pending.stored.single.state, PendingEstimateState.ready);
    });

    test('blank words send nothing', () async {
      await flow().estimateMeal('   ', locale: 'en-US');
      await settle();
      expect(estimator.sent, isEmpty);
      expect(state(), isA<FoodLogDescribing>());
    });

    test('nothing is sent when the meal cannot be recorded', () async {
      pending.failure = const PendingEstimateStorageFailure('disk');
      await flow().estimateMeal('eggs', locale: 'en-US');
      await settle();
      expect(estimator.sent, isEmpty);
      expect((state() as FoodLogDescribing).notRecorded, isTrue);
    });

    test('closing the screen leaves the meal waiting', () async {
      await flow().estimateMeal('soup', locale: 'en-US');
      await settle();
      container.invalidate(foodLogFlowProvider);
      await pumpEventQueue();
      expect(pending.stored.single.state, PendingEstimateState.ready);
    });
  });

  group('openPendingReview', () {
    test(
      'a ready meal opens its review, at the time it was described',
      () async {
        estimator.results.add(Ok(FoodEstimate(items: [item('Eggs', 180)])));
        await flow().estimateMeal('eggs', locale: 'en-US');
        await settle();
        final id = pending.stored.single.id;
        container.invalidate(foodLogFlowProvider);

        final open = flow().openPendingReview(id);
        expect(state(), isA<FoodLogLoadingReview>());
        await open;
        final review = state() as FoodLogReviewing;
        expect(review.eatenAt, now);
        expect(review.items.single.draft.name, 'Eggs');
        expect(review.items.single.isEstimate, isTrue);
      },
    );

    test(
      'a meal still estimating, gone, or with no food has no review',
      () async {
        estimator.results.add(const Ok(FoodEstimate.nothingToLog));
        await flow().estimateMeal('hello', locale: 'en-US');
        await settle();
        await flow().openPendingReview(pending.stored.single.id);
        expect(state(), isA<FoodLogReviewGone>());

        await flow().openPendingReview('00000000-0000-4000-8000-0000000000ff');
        expect(state(), isA<FoodLogReviewGone>());
      },
    );
  });

  /// The `food_logged` events: an estimate records its own too.
  List<AnalyticsEvent> logged() => [
    for (final event in analytics.events)
      if (event.name == 'food_logged') event,
  ];

  group('review', () {
    Future<void> review(List<EstimatedItem> items) async {
      estimator.results.add(Ok(FoodEstimate(items: items)));
      await flow().estimateMeal('meal', locale: 'en-US');
      await settle();
      await flow().openPendingReview(pending.stored.single.id);
    }

    test('a 0 kcal item is shown but never saved', () async {
      await review([item('Black coffee', 0), item('Toast', 120)]);
      final state0 = state() as FoodLogReviewing;
      expect(state0.items.first.isSaved, isFalse);
      expect(state0.toSave.map((d) => d.name), ['Toast']);
      expect(state0.totalKcal, 120);

      expect(await flow().saveMeal(askWrite: allow), isTrue);
      expect(log.entries.values.map((e) => e.name), ['Toast']);
    });

    test('only 0 kcal items: nothing to save, and nothing is asked', () async {
      await review([item('Water', 0)]);
      expect((state() as FoodLogReviewing).toSave, isEmpty);
      expect(await flow().saveMeal(askWrite: allow), isFalse);
      expect(asked, 0);
      expect(log.entries, isEmpty);
    });

    test(
      'an edited or added item is saved as typed, not as an estimate',
      () async {
        await review([item('Eggs', 180), item('Toast', 120)]);
        flow()
          ..editReviewItem(
            0,
            const FoodItemDraft(name: 'Eggs', kcal: 150, estimated: true),
          )
          ..addReviewItem(
            const FoodItemDraft(name: 'Jam', kcal: 40, estimated: true),
          );
        await flow().saveMeal(askWrite: allow);
        final byName = {
          for (final e in log.entries.values) e.name: e.estimated,
        };
        expect(byName, {'Eggs': false, 'Toast': true, 'Jam': false});
      },
    );

    test('typing a number on a 0 kcal item saves it', () async {
      await review([item('Coffee', 0)]);
      flow().editReviewItem(
        0,
        const FoodItemDraft(name: 'Coffee with milk', kcal: 20),
      );
      expect(await flow().saveMeal(askWrite: allow), isTrue);
      expect(log.entries.values.single.kcal, 20);
    });

    test('an edited item is no longer "about" or a rough guess', () async {
      await review([item('Latte', 190, confidence: EstimateConfidence.low)]);
      var row = (state() as FoodLogReviewing).items.single;
      expect(row.isRoughGuess, isTrue);
      flow().editReviewItem(0, row.draft.copyWith(kcal: 150));
      row = (state() as FoodLogReviewing).items.single;
      expect(row.isEstimate, isFalse);
      expect(row.isRoughGuess, isFalse);
    });

    test('saveMeal asks for Health, saves one meal, records food_logged '
        'and marks the meal reviewed', () async {
      await review([item('Eggs', 180), item('Toast', 120)]);
      flow().removeReviewItem(1);

      expect(await flow().saveMeal(askWrite: allow), isTrue);
      expect(asked, 1);
      expect(state(), isA<FoodLogSaved>());
      final saved = log.entries.values.toList();
      expect(saved.single.estimated, isTrue);
      expect(saved.single.proteinGrams, 1);
      expect(pending.stored, isEmpty);
      expect(logged(), [
        AnalyticsEvent.foodLogged(
          method: FoodLogMethod.typed,
          items: 1,
          edited: true,
        ),
      ]);
    });

    test('saved to Health but the store can’t mark it reviewed: still '
        'saved, gone from Today, and its review can’t open again, so it’s '
        'never saved twice', () async {
      await review([item('Eggs', 180)]);
      final id = pending.stored.single.id;
      pending.writeFailure = const PendingEstimateStorageFailure('disk full');

      expect(await flow().saveMeal(askWrite: allow), isTrue);
      expect(state(), isA<FoodLogSaved>());
      expect(log.entries, hasLength(1));
      expect(await container.read(pendingMealsProvider.future), isEmpty);

      await flow().openPendingReview(id);
      expect(state(), isA<FoodLogReviewGone>());
      expect(log.entries, hasLength(1));

      // The store catches up on the next resume.
      pending.writeFailure = null;
      await container
          .read(pendingMealsProvider.notifier)
          .resumePendingEstimates();
      expect(pending.stored, isEmpty);
    });

    test('a photo meal is logged as photo', () async {
      estimator.results.add(Ok(FoodEstimate(items: [item('Salad', 320)])));
      final started = await container
          .read(pendingMealsProvider.notifier)
          .estimateMealInBackground(
            kind: FoodEstimateKind.photo,
            locale: 'en-US',
            jpeg: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xDB]),
          );
      final id = (started as Ok<PendingEstimate>).value.id;
      await settle();
      await flow().openPendingReview(id);
      expect(await flow().saveMeal(askWrite: allow), isTrue);
      expect(logged(), [
        AnalyticsEvent.foodLogged(
          method: FoodLogMethod.photo,
          items: 1,
          edited: false,
        ),
      ]);
    });

    test('spoken words are logged as voice, unedited', () async {
      estimator.results.add(Ok(FoodEstimate(items: [item('Eggs', 180)])));
      await flow().estimateMeal('eggs', locale: 'en-US', spoken: true);
      await settle();
      await flow().openPendingReview(pending.stored.single.id);
      await flow().saveMeal(askWrite: allow);
      expect(logged().single.properties, {
        'method': 'voice',
        'items': 1,
        'edited': false,
      });
    });

    test('Health write turned off keeps the review with the failure', () async {
      await review([item('Eggs', 180)]);
      final saved = await flow().saveMeal(
        askWrite: () async => const Ok(FoodWriteAccess.denied),
      );
      expect(saved, isFalse);
      final review0 = state() as FoodLogReviewing;
      expect(review0.saveFailure, isA<FoodLogWriteDeniedFailure>());
      expect(review0.saving, isFalse);
      expect(log.entries, isEmpty);
      expect(logged(), isEmpty);
    });

    test('a time later than now is refused before Health is asked', () async {
      await review([item('Eggs', 180)]);
      flow().changeMealTime(now.add(const Duration(hours: 1)));
      expect(await flow().saveMeal(askWrite: allow), isFalse);
      expect(asked, 0);
      expect(
        (state() as FoodLogReviewing).saveFailure,
        isA<ValidationFailure>(),
      );
    });

    test('yesterday evening saves at that time', () async {
      await review([item('Eggs', 180)]);
      final yesterday = DateTime(2026, 12, 8, 21);
      flow().changeMealTime(yesterday);
      await flow().saveMeal(askWrite: allow);
      expect(log.entries.values.single.loggedAt, yesterday);
    });
  });

  group('addFoodByHand', () {
    test(
      'saves the typed item, not as an estimate, and sends no estimate',
      () async {
        flow().startAddingByHand();
        final saved = await flow().addFoodByHand(
          const FoodItemDraft(name: 'Granola bar', kcal: 190, estimated: true),
          eatenAt: now,
          askWrite: allow,
        );
        expect(saved, isTrue);
        expect(estimator.sent, isEmpty);
        expect(pending.stored, isEmpty);
        expect(log.entries.values.single.estimated, isFalse);
        expect(logged().single.properties, {
          'method': 'manual',
          'items': 1,
          'edited': false,
        });
      },
    );

    test('in place of a waiting meal, discards it once saved', () async {
      estimator.results.add(const Err(FoodEstimateRefusalFailure()));
      await flow().estimateMeal('mystery', locale: 'en-US');
      await settle();
      final id = pending.stored.single.id;
      flow().startAddingByHand();
      await flow().addFoodByHand(
        const FoodItemDraft(kcal: 300),
        eatenAt: now,
        askWrite: allow,
        replaces: id,
      );
      expect(pending.stored, isEmpty);
      expect(log.entries, hasLength(1));
    });

    test('in place of a waiting meal the store can’t discard: saved, and the '
        'meal is off Today until the store takes it', () async {
      estimator.results.add(const Err(FoodEstimateRefusalFailure()));
      await flow().estimateMeal('mystery', locale: 'en-US');
      await settle();
      final id = pending.stored.single.id;
      pending.writeFailure = const PendingEstimateStorageFailure('disk full');
      flow().startAddingByHand();
      expect(
        await flow().addFoodByHand(
          const FoodItemDraft(kcal: 300),
          eatenAt: now,
          askWrite: allow,
          replaces: id,
        ),
        isTrue,
      );
      expect(log.entries, hasLength(1));
      expect(await container.read(pendingMealsProvider.future), isEmpty);

      pending.writeFailure = null;
      await container
          .read(pendingMealsProvider.notifier)
          .resumePendingEstimates();
      expect(pending.stored, isEmpty);
    });

    test('a Health failure keeps the form with the failure', () async {
      flow().startAddingByHand();
      log.failure = const FoodLogHealthFailure('busy');
      await flow().addFoodByHand(
        const FoodItemDraft(kcal: 190),
        eatenAt: now,
        askWrite: allow,
      );
      expect(
        (state() as FoodLogAddingByHand).saveFailure,
        isA<FoodLogHealthFailure>(),
      );
    });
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

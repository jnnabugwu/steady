import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

/// Read a label (#239) through Log food's flow: free, nothing sent.
void main() {
  final now = DateTime(2026, 12, 9, 12, 30);
  late InMemoryFoodLogRepository log;
  late FakeFoodEstimator estimator;
  late FakeLabelReader reader;
  late RecordingAnalytics analytics;
  late ProviderContainer container;

  Future<Result<FoodWriteAccess>> allow() async {
    await log.requestWriteAccess();
    return await log.writeAccess();
  }

  setUp(() {
    log = InMemoryFoodLogRepository(clock: () => now);
    estimator = FakeFoodEstimator();
    reader = FakeLabelReader();
    analytics = RecordingAnalytics();
    container = ProviderContainer(
      overrides: [
        foodLogRepositoryProvider.overrideWithValue(log),
        foodEstimatorProvider.overrideWithValue(estimator),
        pendingEstimateRepositoryProvider.overrideWithValue(
          InMemoryPendingEstimateRepository(clock: () => now),
        ),
        labelReaderProvider.overrideWithValue(reader),
        foodLogClockProvider.overrideWithValue(() => now),
        analyticsProvider.overrideWithValue(analytics),
      ],
    )..listen(foodLogFlowProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  FoodLogFlow flow() => container.read(foodLogFlowProvider.notifier);
  FoodLogState state() => container.read(foodLogFlowProvider);

  test('reads the label, then reviews the servings chosen', () async {
    final hold = reader.held = Completer();
    final reading = flow().readLabel();
    expect(state(), isA<FoodLogReadingLabel>());
    hold.complete(
      const Ok(
        NutritionLabel(
          kcal: 140,
          fatGrams: 7,
          carbsGrams: 19,
          proteinGrams: 3,
          servingSize: '1 bar (35g)',
        ),
      ),
    );
    expect(await reading, isTrue);
    final step = state() as FoodLogLabelRead;
    expect(step.label.kcal, 140);
    expect(step.servings, 1);

    flow().chooseLabelServings(
      const FoodItemDraft(
        name: 'Granola bar',
        kcal: 140,
        fatGrams: 7,
        carbsGrams: 19,
        proteinGrams: 3,
      ),
      2,
    );
    final review = state() as FoodLogReviewing;
    expect(review.source, FoodReviewSource.label);
    expect(review.eatenAt, now);
    final item = review.items.single;
    expect(item.isEstimate, isFalse);
    expect(item.draft.kcal, 280);
    expect(item.draft.fatGrams, 14);
    expect(item.draft.amount, '2 × 1 bar (35g)');
    expect(item.draft.estimated, isFalse);
    // Free: nothing went to the estimate service.
    expect(estimator.sent, isEmpty);
  });

  test('saving a label’s review writes it and records method label', () async {
    await flow().readLabel();
    flow().chooseLabelServings(const FoodItemDraft(kcal: 140), 1);
    expect(await flow().saveMeal(askWrite: allow), isTrue);
    final saved = (state() as FoodLogSaved).entries.single;
    expect(saved.kcal, 140);
    expect(saved.estimated, isFalse);
    expect(analytics.events.single.properties, {
      'method': 'label',
      'items': 1,
      'edited': false,
    });
  });

  test(
    'back from the review keeps the person’s numbers and servings',
    () async {
      await flow().readLabel();
      const perServing = FoodItemDraft(kcal: 150, proteinGrams: 2);
      flow().chooseLabelServings(perServing, 1.5);
      flow().backToWords();
      final step = state() as FoodLogLabelRead;
      expect(step.perServing, perServing);
      expect(step.servings, 1.5);
      expect(step.label.kcal, 140);
    },
  );

  test('a closed camera goes back where it was', () async {
    reader.results.add(const Ok(null));
    expect(await flow().readLabel(), isFalse);
    expect(state(), isA<FoodLogDescribing>());
  });

  test('a photo with no panel says so', () async {
    reader.results.add(const Ok(NutritionLabel()));
    expect(await flow().readLabel(), isTrue);
    expect((state() as FoodLogLabelUnread).failure, isNull);
  });

  test(
    'a camera that’s off says why, and adding by hand still works',
    () async {
      reader.results.add(const Err(FoodCameraDeniedFailure()));
      await flow().readLabel();
      expect(
        (state() as FoodLogLabelUnread).failure,
        isA<FoodCameraDeniedFailure>(),
      );
      flow().startAddingByHand();
      expect(state(), isA<FoodLogAddingByHand>());
    },
  );

  test('Back from adding by hand returns to the label’s card', () async {
    // Opened from the words, Back goes to the words.
    flow().startAddingByHand();
    flow().backToWords();
    expect(state(), isA<FoodLogDescribing>());

    reader.results.add(const Err(FoodCameraDeniedFailure()));
    await flow().readLabel();
    final unread = state();
    flow().startAddingByHand();
    flow().backToWords();
    expect(state(), same(unread));
  });

  test('any other failure reads as the camera failing', () async {
    reader.results.add(const Err(ValidationFailure('odd')));
    await flow().readLabel();
    expect(
      (state() as FoodLogLabelUnread).failure,
      isA<FoodCameraFailedFailure>(),
    );
  });

  test('servings outside the picker’s range are ignored', () async {
    await flow().readLabel();
    flow().chooseLabelServings(const FoodItemDraft(kcal: 140), 0);
    expect(state(), isA<FoodLogLabelRead>());
    flow().chooseLabelServings(const FoodItemDraft(kcal: 140), 51);
    expect(state(), isA<FoodLogLabelRead>());
  });

  test('a second read while the camera is up is ignored', () async {
    reader.held = Completer();
    unawaited(flow().readLabel());
    expect(await flow().readLabel(), isFalse);
    expect(reader.opened, 1);
  });
}

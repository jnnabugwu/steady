import 'dart:async';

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
              analyticsProvider.overrideWithValue(analytics),
            ],
          )
          // Auto-dispose: keep the flow alive for the whole test.
          ..listen(foodLogFlowProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  FoodLogFlow flow() => container.read(foodLogFlowProvider.notifier);
  FoodLogState state() => container.read(foodLogFlowProvider);

  EstimatedItem item(String name, int kcal, {EstimateConfidence? confidence}) =>
      EstimatedItem(
        name: name,
        kcal: kcal,
        confidence: confidence ?? EstimateConfidence.high,
        proteinGrams: 1,
      );

  group('estimateMeal', () {
    test('records the meal, sends it under its id, then reviews', () async {
      await flow().estimateMeal('  two eggs ', locale: 'en-US');

      expect(state(), isA<FoodLogReviewing>());
      expect(estimator.sent, hasLength(1));
      final request = estimator.sent.single as DescribedFoodEstimateRequest;
      expect(request.text, 'two eggs');
      expect(request.locale, 'en-US');
      final meal = pending.stored.single;
      expect(request.requestId, meal.id);
      expect(meal.state, PendingEstimateState.ready);
      final review = state() as FoodLogReviewing;
      expect(review.eatenAt, now);
      expect(review.items.single.isEstimate, isTrue);
    });

    test('blank words send nothing', () async {
      await flow().estimateMeal('   ', locale: 'en-US');
      expect(estimator.sent, isEmpty);
      expect(state(), isA<FoodLogDescribing>());
    });

    test('notFood goes back to the words with the not-food card', () async {
      estimator.results.add(const Ok(FoodEstimate.nothingToLog));
      await flow().estimateMeal('how much should I eat', locale: 'en-US');
      final problem = (state() as FoodLogDescribing).problem!;
      expect(problem.failure, isNull);
      expect(problem.notRecorded, isFalse);
    });

    test('a failure keeps the words and says why', () async {
      estimator.results.add(const Err(FoodEstimateOfflineFailure()));
      await flow().estimateMeal('soup', locale: 'en-US');
      expect(
        (state() as FoodLogDescribing).problem!.failure,
        isA<FoodEstimateOfflineFailure>(),
      );
    });

    test('trying the same words again reuses the meal and its id', () async {
      estimator.results.add(const Err(FoodEstimateServerFailure()));
      await flow().estimateMeal('soup', locale: 'en-US');
      await flow().estimateMeal('soup', locale: 'en-US');

      expect(estimator.sent, hasLength(2));
      expect(estimator.sent[0].requestId, estimator.sent[1].requestId);
      expect(pending.stored, hasLength(1));
    });

    test('changed words make a new meal and drop the old one', () async {
      estimator.results.add(const Err(FoodEstimateServerFailure()));
      await flow().estimateMeal('soup', locale: 'en-US');
      final first = estimator.sent.single.requestId;
      await flow().estimateMeal('soup and bread', locale: 'en-US');

      expect(estimator.sent.last.requestId, isNot(first));
      expect(pending.stored.map((m) => m.id), [estimator.sent.last.requestId]);
    });

    test(
      'back from the review and the same words: no second estimate',
      () async {
        await flow().estimateMeal('eggs', locale: 'en-US');
        flow().backToWords();
        await flow().estimateMeal('eggs', locale: 'en-US');
        expect(estimator.sent, hasLength(1));
        expect(state(), isA<FoodLogReviewing>());
      },
    );

    test('the same words after not-food show the card again, not an empty '
        'review', () async {
      estimator.results.add(const Ok(FoodEstimate.nothingToLog));
      await flow().estimateMeal('hello', locale: 'en-US');
      flow().dismissProblem();
      await flow().estimateMeal('hello', locale: 'en-US');
      expect(estimator.sent, hasLength(1));
      expect((state() as FoodLogDescribing).problem, isNotNull);
    });

    test('nothing is sent when the meal cannot be recorded', () async {
      pending.failure = const PendingEstimateStorageFailure('disk');
      await flow().estimateMeal('eggs', locale: 'en-US');
      expect(estimator.sent, isEmpty);
      expect((state() as FoodLogDescribing).problem!.notRecorded, isTrue);
    });

    test('cancel goes back to the words and drops the late answer', () async {
      final gate = _GatedEstimator();
      container.dispose();
      container = ProviderContainer(
        overrides: [
          foodLogRepositoryProvider.overrideWithValue(log),
          foodEstimatorProvider.overrideWithValue(gate),
          pendingEstimateRepositoryProvider.overrideWithValue(pending),
          foodLogClockProvider.overrideWithValue(() => now),
        ],
      )..listen(foodLogFlowProvider, (_, _) {});
      final future = flow().estimateMeal('eggs', locale: 'en-US');
      await pumpEventQueue();
      expect(state(), isA<FoodLogEstimating>());
      flow().cancelEstimate();
      gate.answer.complete(const Ok(FoodEstimate(items: [])));
      await future;
      expect(state(), isA<FoodLogDescribing>());
      expect((state() as FoodLogDescribing).problem, isNull);
    });
  });

  group('review', () {
    Future<void> review(List<EstimatedItem> items) async {
      estimator.results.add(Ok(FoodEstimate(items: items)));
      await flow().estimateMeal('meal', locale: 'en-US');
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
      expect(analytics.events, [
        AnalyticsEvent.foodLogged(
          method: FoodLogMethod.typed,
          items: 1,
          edited: true,
        ),
      ]);
    });

    test('spoken words are logged as voice, unedited', () async {
      estimator.results.add(Ok(FoodEstimate(items: [item('Eggs', 180)])));
      await flow().estimateMeal('eggs', locale: 'en-US', spoken: true);
      await flow().saveMeal(askWrite: allow);
      expect(analytics.events.single.properties, {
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
      expect(analytics.events, isEmpty);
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
        expect(analytics.events.single.properties, {
          'method': 'manual',
          'items': 1,
          'edited': false,
        });
      },
    );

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

  test('closing without saving discards the waiting meal', () async {
    estimator.results.add(const Err(FoodEstimateServerFailure()));
    await flow().estimateMeal('soup', locale: 'en-US');
    expect(pending.stored, hasLength(1));
    container.dispose();
    await Future<void>.delayed(Duration.zero);
    expect(pending.stored, isEmpty);
    // A fresh container for tearDown.
    container = ProviderContainer();
  });
}

/// An estimator whose answer the test releases.
class _GatedEstimator implements FoodEstimator {
  final answer = Completer<Result<FoodEstimate>>();

  @override
  ResultFuture<Unit> checkAvailability() async => const Ok(unit);

  @override
  ResultFuture<FoodEstimate> estimate(FoodEstimateRequest request) =>
      answer.future;
}

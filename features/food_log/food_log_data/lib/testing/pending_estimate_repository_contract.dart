import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// Runs the shared `PendingEstimateRepository` contract against whatever
/// [build] constructs, each test on a fresh, empty store whose "now" is
/// [build]'s `clock`: `FilePendingEstimateRepository` on a temp file and
/// the domain's `InMemoryPendingEstimateRepository`, so the in-memory one
/// that presentation tests use behaves like the real store by construction.
///
/// What a file does across launches, or when it's damaged, is the file
/// store's own tests. Lives under `lib/testing/` so `app/` can import it.
/// Test-only: never import it from `lib/src/`.
void runPendingEstimateRepositoryContractTests(
  PendingEstimateRepository Function({required DateTime Function() clock})
  build,
) {
  late DateTime now;
  late PendingEstimateRepository store;

  setUp(() {
    // A local clock: the store keeps createdAt in UTC.
    now = DateTime(2026, 12, 8, 12, 30);
    store = build(clock: () => now);
  });

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };

  Failure failureOf(Result<Object?> result) => switch (result) {
    Err(:final failure) => failure,
    Ok(:final value) => fail('Expected Err, got Ok($value)'),
  };

  const lunch = FoodEstimate(
    items: [
      EstimatedItem(
        name: 'Chicken salad',
        amount: '1 bowl',
        kcal: 420,
        proteinGrams: 35,
        carbsGrams: 12,
        fatGrams: 25,
        confidence: EstimateConfidence.medium,
      ),
      EstimatedItem(
        name: 'Sparkling water',
        kcal: 0,
        confidence: EstimateConfidence.high,
      ),
    ],
  );

  Future<PendingEstimate> photo() async {
    final started = await store.start(
      kind: FoodEstimateKind.photo,
      locale: 'en-US',
      text: 'I ate half',
    );
    return ok<PendingEstimate>(started);
  }

  Future<PendingEstimate> described() async {
    final started = await store.start(
      kind: FoodEstimateKind.described,
      locale: 'en-GB',
      text: 'two eggs on toast',
    );
    return ok<PendingEstimate>(started);
  }

  group('PendingEstimateRepository contract', () {
    test('an empty store has nothing waiting', () async {
      expect(ok(await store.pending()), isEmpty);
    });

    test('every meal’s id is a fresh UUID, its estimate’s request id '
        '(the proxy counts a retry with it once)', () async {
      final meals = [await photo(), await described(), await described()];
      for (final meal in meals) {
        expect(isFoodEstimateRequestId(meal.id), isTrue, reason: meal.id);
      }
      expect(meals.map((m) => m.id).toSet(), hasLength(3));
      final waiting = ok(await store.pending());
      final again = waiting.firstWhere((m) => m.id == meals[1].id);
      expect(ok(again.estimateRequest()).requestId, meals[1].id);
    });

    test(
      'start adds an estimating meal, now (in UTC), and returns it',
      () async {
        final meal = await photo();
        expect(meal.id.trim(), isNotEmpty);
        expect(
          meal,
          PendingEstimate(
            id: meal.id,
            createdAt: now.toUtc(),
            kind: FoodEstimateKind.photo,
            locale: 'en-US',
            text: 'I ate half',
            state: PendingEstimateState.estimating,
          ),
        );
        expect(ok(await store.pending()), [meal]);
      },
    );

    test('a photo alone has no text', () async {
      final meal = ok(
        await store.start(kind: FoodEstimateKind.photo, locale: 'fr-FR'),
      );
      expect(meal.text, isNull);
      expect(ok(await store.pending()), [meal]);
    });

    test('meals get different ids and come back oldest first', () async {
      final first = await photo();
      now = now.add(const Duration(minutes: 5));
      final second = await described();
      expect(first.id, isNot(second.id));
      expect(ok(await store.pending()), [first, second]);
    });

    test('markReady stores the estimate', () async {
      final meal = await photo();
      final ready = ok(await store.markReady(meal.id, lunch));
      expect(
        ready,
        meal.copyWith(state: PendingEstimateState.ready, estimate: lunch),
      );
      expect(ok(await store.pending()), [ready]);
    });

    test('a notFood answer is ready too', () async {
      final meal = await photo();
      final ready = ok(
        await store.markReady(meal.id, FoodEstimate.nothingToLog),
      );
      expect(ready.estimate?.notFood, isTrue);
      expect(ok(await store.pending()), [ready]);
    });

    test('markReviewed returns it reviewed, and it leaves the store', () async {
      final meal = await photo();
      final other = await described();
      ok(await store.markReady(meal.id, lunch));
      final reviewed = ok(await store.markReviewed(meal.id));
      expect(reviewed.state, PendingEstimateState.reviewed);
      expect(reviewed.estimate, lunch);
      expect(ok(await store.pending()), [other]);
    });

    test('discard works while estimating and when ready', () async {
      final estimating = await photo();
      final ready = await described();
      ok(await store.markReady(ready.id, lunch));
      expect(
        ok(await store.discard(estimating.id)).state,
        PendingEstimateState.discarded,
      );
      expect(
        ok(await store.discard(ready.id)).state,
        PendingEstimateState.discarded,
      );
      expect(ok(await store.pending()), isEmpty);
    });

    test('a meal still estimating cannot be reviewed', () async {
      final meal = await photo();
      expect(
        failureOf(await store.markReviewed(meal.id)),
        isA<ValidationFailure>(),
      );
      expect(ok(await store.pending()), [meal]);
    });

    test('a ready meal cannot be made ready again', () async {
      final meal = await photo();
      final ready = ok(await store.markReady(meal.id, lunch));
      expect(
        failureOf(await store.markReady(meal.id, FoodEstimate.nothingToLog)),
        isA<ValidationFailure>(),
      );
      expect(ok(await store.pending()), [ready]);
    });

    test('an id that is not waiting is not found', () async {
      final meal = await photo();
      expect(
        failureOf(await store.markReady('nope', lunch)),
        isA<NotFoundFailure>(),
      );
      ok(await store.discard(meal.id));
      expect(failureOf(await store.discard(meal.id)), isA<NotFoundFailure>());
      expect(
        failureOf(await store.markReviewed(meal.id)),
        isA<NotFoundFailure>(),
      );
    });

    test('a meal is dropped 24 hours after it was started', () async {
      final old = await photo();
      now = now.add(const Duration(hours: 20));
      final recent = await described();
      now = old.createdAt.add(
        pendingEstimateLifetime - const Duration(seconds: 1),
      );
      expect(ok(await store.pending()), [old, recent]);

      now = old.createdAt.add(pendingEstimateLifetime);
      expect(ok(await store.pending()), [recent]);
      expect(
        failureOf(await store.markReady(old.id, lunch)),
        isA<NotFoundFailure>(),
      );
    });

    test('a ready meal expires too', () async {
      final meal = await photo();
      ok(await store.markReady(meal.id, lunch));
      now = now.add(pendingEstimateLifetime);
      expect(ok(await store.pending()), isEmpty);
    });
  });
}

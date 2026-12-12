import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

import 'helpers.dart' show nutella, nutellaHits;

/// Search foods (#285) through Log food's flow: free, Open Food Facts only
/// on submit, a picked product looked up like a scanned barcode.
void main() {
  final now = DateTime(2026, 12, 12, 12, 30);
  late InMemoryFoodLogRepository log;
  late FakeFoodEstimator estimator;
  late FakeFoodSearch search;
  late FakeProductLookup lookup;
  late FakeBarcodeScanner scanner;
  late RecordingAnalytics analytics;
  late ProviderContainer container;

  Future<Result<FoodWriteAccess>> allow() async {
    await log.requestWriteAccess();
    return await log.writeAccess();
  }

  setUp(() {
    log = InMemoryFoodLogRepository(clock: () => now);
    estimator = FakeFoodEstimator();
    search = FakeFoodSearch(results: {'nutella': nutellaHits});
    lookup = FakeProductLookup(products: {nutella.code: nutella});
    scanner = FakeBarcodeScanner();
    analytics = RecordingAnalytics();
    container = ProviderContainer(
      overrides: [
        foodLogRepositoryProvider.overrideWithValue(log),
        foodEstimatorProvider.overrideWithValue(estimator),
        pendingEstimateRepositoryProvider.overrideWithValue(
          InMemoryPendingEstimateRepository(clock: () => now),
        ),
        foodSearchProvider.overrideWithValue(search),
        productLookupProvider.overrideWithValue(lookup),
        barcodeScannerProvider.overrideWithValue(scanner),
        foodLogClockProvider.overrideWithValue(() => now),
        analyticsProvider.overrideWithValue(analytics),
      ],
    )..listen(foodLogFlowProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  FoodLogFlow flow() => container.read(foodLogFlowProvider.notifier);
  FoodLogState state() => container.read(foodLogFlowProvider);

  test('searches, picks, chooses an amount, saves as a search', () async {
    final hold = search.held = Completer();
    final searching = flow().searchFoods('  Nutella ', language: 'fr');
    await pumpEventQueue();
    expect(
      state(),
      isA<FoodLogSearch>()
          .having((s) => s.query, 'query', 'Nutella')
          .having((s) => s.searching, 'searching', isTrue),
    );
    hold.complete(const Ok(nutellaHits));
    await searching;
    expect(search.searched, [('Nutella', 'fr')]);
    final results = state() as FoodLogSearch;
    expect(results.hits, nutellaHits);
    expect(results.searching, isFalse);

    await flow().chooseSearchedProduct(nutellaHits.first);
    // Looked up by its barcode, as if scanned: the full values.
    expect(lookup.lookedUp, [nutella.code]);
    expect(scanner.opened, 0);
    expect((state() as FoodLogProductFound).product, nutella);

    flow().chooseProductAmount(const FoodAmount.servings(1));
    final review = state() as FoodLogReviewing;
    expect(review.source, FoodReviewSource.barcode);
    expect(review.items.single.draft.kcal, 200);

    expect(await flow().saveMeal(askWrite: allow), isTrue);
    expect(log.entries.values.single.kcal, 200);
    expect(estimator.sent, isEmpty);
    expect(analytics.events.single.properties, {
      'method': FoodLogMethod.search.name,
      'items': 1,
      'edited': false,
    });
  });

  test(
    'back from the product, or from its review, ends on the results',
    () async {
      await flow().searchFoods('nutella');
      await flow().chooseSearchedProduct(nutellaHits.first);
      flow().chooseProductAmount(const FoodAmount.servings(2));
      flow().backToWords();
      expect(state(), isA<FoodLogProductFound>());
      flow().backToWords();
      final results = state() as FoodLogSearch;
      expect(results.query, 'nutella');
      expect(results.hits, nutellaHits);
    },
  );

  test('a product Open Food Facts lacks: back to the results', () async {
    await flow().searchFoods('nutella');
    await flow().chooseSearchedProduct(nutellaHits.last);
    final missing = state() as FoodLogProductMissing;
    expect(missing.barcode, nutellaHits.last.code);
    flow().backToWords();
    expect(state(), isA<FoodLogSearch>());
  });

  test('nothing found is an empty list, not a failure', () async {
    await flow().searchFoods('qxzvbnm');
    final results = state() as FoodLogSearch;
    expect(results.hits, isEmpty);
    expect(results.failure, isNull);
  });

  test('Open Food Facts busy: why, and the same search again', () async {
    search.failure = const ProductLookupServerFailure(statusCode: 503);
    await flow().searchFoods('nutella');
    expect(
      (state() as FoodLogSearch).failure,
      isA<ProductLookupServerFailure>(),
    );
    search.failure = null;
    await flow().searchFoods('nutella');
    expect((state() as FoodLogSearch).hits, nutellaHits);
    expect(search.searched, hasLength(2));
  });

  test('text under 2 characters is never sent', () async {
    await flow().searchFoods(' n ');
    expect(search.searched, isEmpty);
    expect(state(), isA<FoodLogDescribing>());
  });

  test('a second search while one is out is ignored', () async {
    final hold = search.held = Completer();
    final first = flow().searchFoods('nutella');
    await pumpEventQueue();
    await flow().searchFoods('banana');
    expect(search.searched, [('nutella', null)]);
    hold.complete(const Ok(nutellaHits));
    await first;
    expect((state() as FoodLogSearch).query, 'nutella');
  });

  test('Add by hand from the results comes back to them', () async {
    await flow().searchFoods('nutella');
    flow().startAddingByHand();
    expect(state(), isA<FoodLogAddingByHand>());
    flow().backToWords();
    expect((state() as FoodLogSearch).hits, nutellaHits);
  });

  test('Describe it from the results: the words, empty', () async {
    await flow().searchFoods('qxzvbnm');
    flow().describeInstead();
    expect(state(), isA<FoodLogDescribing>());
  });

  test('a scanned barcode after a search is still a barcode', () async {
    await flow().searchFoods('nutella');
    await flow().chooseSearchedProduct(nutellaHits.first);
    flow().describeInstead();
    await flow().scanBarcode();
    flow().chooseProductAmount(const FoodAmount.servings(1));
    await flow().saveMeal(askWrite: allow);
    expect(analytics.events.single.properties['method'], 'barcode');
  });
}

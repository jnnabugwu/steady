import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:analytics/testing.dart';
import 'package:failures/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_domain/testing.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

import 'helpers.dart' show nutella;

/// Scan a barcode (#238) through Log food's flow: free, only the barcode's
/// digits go to Open Food Facts.
void main() {
  final now = DateTime(2026, 12, 9, 12, 30);
  late InMemoryFoodLogRepository log;
  late FakeFoodEstimator estimator;
  late FakeBarcodeScanner scanner;
  late FakeProductLookup lookup;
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
    scanner = FakeBarcodeScanner();
    lookup = FakeProductLookup(products: {nutella.code: nutella});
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
        barcodeScannerProvider.overrideWithValue(scanner),
        productLookupProvider.overrideWithValue(lookup),
        foodLogClockProvider.overrideWithValue(() => now),
        analyticsProvider.overrideWithValue(analytics),
      ],
    )..listen(foodLogFlowProvider, (_, _) {});
  });

  tearDown(() => container.dispose());

  FoodLogFlow flow() => container.read(foodLogFlowProvider.notifier);
  FoodLogState state() => container.read(foodLogFlowProvider);

  test('scans, looks up, then reviews the amount chosen', () async {
    final hold = lookup.held = Completer();
    final scanning = flow().scanBarcode();
    await pumpEventQueue();
    expect(
      state(),
      isA<FoodLogScanning>().having((s) => s.barcode, 'barcode', nutella.code),
    );
    hold.complete(const Ok(nutella));
    expect(await scanning, isTrue);
    expect(lookup.lookedUp, [nutella.code]);
    final step = state() as FoodLogProductFound;
    expect(step.product, nutella);
    expect(step.amount, isNull);

    flow().chooseProductAmount(const FoodAmount.servings(1.5));
    final review = state() as FoodLogReviewing;
    expect(review.source, FoodReviewSource.barcode);
    expect(review.eatenAt, now);
    final item = review.items.single;
    expect(item.isEstimate, isFalse);
    expect(item.draft.name, 'Nutella Hazelnut Spread With Cocoa');
    expect(item.draft.kcal, 300);
    expect(item.draft.amount, '1½ × 2 tbsp (37 g)');
    // Free: nothing went to the estimate service.
    expect(estimator.sent, isEmpty);

    expect(await flow().saveMeal(askWrite: allow), isTrue);
    expect(log.entries.values.single.kcal, 300);
    expect(analytics.events.single.name, 'food_logged');
    expect(analytics.events.single.properties, {
      'method': FoodLogMethod.barcode.name,
      'items': 1,
      'edited': false,
    });
  });

  test('back from the review keeps the amount', () async {
    await flow().scanBarcode();
    flow().chooseProductAmount(const FoodAmount.package());
    flow().backToWords();
    final step = state() as FoodLogProductFound;
    expect(step.amount, const FoodAmount.package());
  });

  test('closing the scanner goes back to where it was', () async {
    scanner.results.add(const Ok(null));
    expect(await flow().scanBarcode(), isFalse);
    expect(state(), isA<FoodLogDescribing>());
    expect(lookup.lookedUp, isEmpty);
  });

  test('not found, or found without calories', () async {
    scanner.results.add(const Ok('0049000550924'));
    await flow().scanBarcode();
    var missing = state() as FoodLogProductMissing;
    expect(missing.barcode, '0049000550924');
    expect(missing.product, isNull);
    expect(missing.failure, isNull);

    lookup.products['0021000658947'] = const FoodProduct(
      code: '0021000658947',
      name: 'Macaroni & Cheese Dinner',
      brand: 'Kraft',
      servingQuantity: 70,
    );
    scanner.results.add(const Ok('0021000658947'));
    await flow().scanBarcode();
    missing = state() as FoodLogProductMissing;
    expect(missing.product!.hasValues, isFalse);
    expect(missing.failure, isNull);
  });

  test('a product at 0 calories has nothing to log', () async {
    lookup.products['0049000028911'] = const FoodProduct(
      code: '0049000028911',
      name: 'Diet Coke',
      perServing: ProductNutrients(kcal: 0),
      per100: ProductNutrients(kcal: 0),
      servingQuantity: 355,
    );
    scanner.results.add(const Ok('0049000028911'));
    await flow().scanBarcode();
    final missing = state() as FoodLogProductMissing;
    expect(missing.product!.hasValues, isTrue);
    expect(missing.failure, isNull);
  });

  test('a lookup that fails can be tried again', () async {
    lookup.failure = const ProductLookupOfflineFailure();
    await flow().scanBarcode();
    final missing = state() as FoodLogProductMissing;
    expect(missing.failure, isA<ProductLookupOfflineFailure>());

    lookup.failure = null;
    await flow().retryProductLookup();
    expect(state(), isA<FoodLogProductFound>());
    expect(lookup.lookedUp, [nutella.code, nutella.code]);
    expect(scanner.opened, 1);
  });

  test('a scanner failure says why, with no lookup', () async {
    scanner.results.add(const Err(FoodCameraDeniedFailure()));
    expect(await flow().scanBarcode(), isTrue);
    final missing = state() as FoodLogProductMissing;
    expect(missing.failure, isA<FoodCameraDeniedFailure>());
    expect(missing.barcode, isNull);
    expect(lookup.lookedUp, isEmpty);
    // Nothing to look up again.
    await flow().retryProductLookup();
    expect(lookup.lookedUp, isEmpty);
  });

  test('from nothing to log: read the label, or describe it', () async {
    scanner.results.add(const Ok('0049000550924'));
    await flow().scanBarcode();
    expect(await flow().readLabel(), isTrue);
    expect(state(), isA<FoodLogLabelRead>());

    scanner.results.add(const Ok('0049000550924'));
    await flow().scanBarcode();
    flow().describeInstead();
    expect(state(), isA<FoodLogDescribing>());
  });

  test('closing the label camera from there goes back to the card', () async {
    scanner.results.add(const Ok('0049000550924'));
    await flow().scanBarcode();
    reader.results.add(const Ok(null));
    expect(await flow().readLabel(), isFalse);
    expect(state(), isA<FoodLogProductMissing>());
  });

  test('an amount with no calories goes nowhere', () async {
    await flow().scanBarcode();
    // Nutella has a serving's values, but no weight-only path is needed;
    // an amount out of range is refused.
    flow().chooseProductAmount(const FoodAmount.servings(60));
    expect(state(), isA<FoodLogProductFound>());
    flow().chooseProductAmount(const FoodAmount.weight(0));
    expect(state(), isA<FoodLogProductFound>());
  });

  test('a second scan while one is open is ignored', () async {
    final hold = lookup.held = Completer();
    final first = flow().scanBarcode();
    await pumpEventQueue();
    expect(await flow().scanBarcode(), isFalse);
    expect(await flow().readLabel(), isFalse);
    hold.complete(const Ok(nutella));
    await first;
    expect(scanner.opened, 1);
  });
}

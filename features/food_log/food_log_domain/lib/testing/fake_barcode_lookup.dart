import 'dart:async';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [BarcodeScanner] that answers from [results] (then [fallback]) and
/// counts how often the scanner was opened.
class FakeBarcodeScanner implements BarcodeScanner {
  /// A fake answering [fallback] once [results] runs out.
  FakeBarcodeScanner({this.fallback = const Ok('0009800895250')});

  /// The next answers, in order.
  final List<Result<String?>> results = [];

  /// The answer once [results] is empty.
  Result<String?> fallback;

  /// How many times the scanner was opened.
  int opened = 0;

  @override
  ResultFuture<String?> scanBarcode() async {
    opened++;
    return results.isEmpty ? fallback : results.removeAt(0);
  }
}

/// A [ProductLookup] over [products], by barcode (a missing one is "not
/// found"), that records each lookup. Set [failure] to fail every lookup,
/// or [held] to keep the next one open until the test completes it.
class FakeProductLookup implements ProductLookup {
  /// Creates the fake.
  FakeProductLookup({Map<String, FoodProduct>? products})
    : products = products ?? {};

  /// What's "in Open Food Facts".
  final Map<String, FoodProduct> products;

  /// When set, every lookup fails with it.
  ProductLookupFailure? failure;

  /// When set, the next lookup waits for it.
  Completer<Result<FoodProduct?>>? held;

  /// Every barcode looked up, in order.
  final List<String> lookedUp = [];

  @override
  ResultFuture<FoodProduct?> lookUp(String barcode) async {
    lookedUp.add(barcode);
    if (held case final hold?) {
      held = null;
      return await hold.future;
    }
    if (failure case final failure?) return Err(failure);
    return Ok(products[barcode]);
  }
}

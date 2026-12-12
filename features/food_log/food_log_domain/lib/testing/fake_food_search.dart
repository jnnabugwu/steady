import 'dart:async';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodSearch] answering from [results], by query (a query it doesn't
/// have finds nothing), that records each search. Set [failure] to fail
/// every search, or [held] to keep the next one open until the test
/// completes it.
class FakeFoodSearch implements FoodSearch {
  /// Creates the fake.
  FakeFoodSearch({Map<String, List<FoodSearchHit>>? results})
    : results = results ?? {};

  /// What each query finds.
  final Map<String, List<FoodSearchHit>> results;

  /// When set, every search fails with it.
  ProductLookupFailure? failure;

  /// When set, the next search waits for it.
  Completer<Result<List<FoodSearchHit>>>? held;

  /// Every search, in order: the query and the language.
  final List<(String, String?)> searched = [];

  @override
  ResultFuture<List<FoodSearchHit>> search(
    String query, {
    String? language,
  }) async {
    searched.add((query, language));
    if (held case final hold?) {
      held = null;
      return await hold.future;
    }
    if (failure case final failure?) return Err(failure);
    return Ok(results[query] ?? const []);
  }
}

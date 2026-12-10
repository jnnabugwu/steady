import 'dart:async';

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// An in-memory [FoodEstimateConsentRepository] that records every call,
/// for tests of the consent's Notifier, screens and routes. The file store's
/// own tests are in `food_log_data`.
class InMemoryFoodEstimateConsentRepository
    implements FoodEstimateConsentRepository {
  /// Creates the store, holding [agreed] if given.
  InMemoryFoodEstimateConsentRepository({this.agreed});

  /// The agreed version, as stored.
  int? agreed;

  /// The next write's failure (consumed by one write).
  Failure? failNext;

  /// The next read's failure (consumed by one read).
  Failure? failNextRead;

  /// Held by every write until completed, when set: lets a test look at the
  /// state while a write is in flight.
  Completer<void>? holdWrites;

  /// Every call, in order: `read`, `give <version>`, `withdraw`.
  final List<String> calls = [];

  @override
  ResultFuture<int?> readAgreedVersion() async {
    calls.add('read');
    if (failNextRead case final failure?) {
      failNextRead = null;
      return Err(failure);
    }
    return Ok(agreed);
  }

  @override
  ResultFuture<Unit> giveConsent(int version) async {
    calls.add('give $version');
    return await _write(() => agreed = version);
  }

  @override
  ResultFuture<Unit> withdrawConsent() async {
    calls.add('withdraw');
    return await _write(() => agreed = null);
  }

  Future<Result<Unit>> _write(void Function() apply) async {
    if (holdWrites case final hold?) await hold.future;
    if (failNext case final failure?) {
      failNext = null;
      return Err(failure);
    }
    apply();
    return const Ok(unit);
  }
}

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [PendingEstimateRepository] in memory, following the same contract
/// as `FilePendingEstimateRepository`
/// (`package:food_log_data/testing/pending_estimate_repository_contract.dart`).
/// Ids are UUIDs counting up (`00000000-0000-4000-8000-000000000001`, …),
/// so they're valid `requestId`s, unless `newId` is given; `clock` is
/// "now" for new meals and expiry.
class InMemoryPendingEstimateRepository implements PendingEstimateRepository {
  /// Creates an empty store.
  InMemoryPendingEstimateRepository({DateTime Function()? clock, this._newId})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final String Function()? _newId;
  var _ids = 0;

  /// Everything stored, expired meals included until the next call.
  List<PendingEstimate> stored = [];

  /// When set, every call fails with it.
  Failure? failure;

  /// When set, every write (`start`, `markReady`, `markReviewed`,
  /// `discard`) fails with it while reads still work, like a file that can
  /// be read but not replaced (a full disk).
  Failure? writeFailure;

  List<PendingEstimate> _live() =>
      stored = livePendingEstimates(stored, now: _clock());

  @override
  ResultFuture<List<PendingEstimate>> pending() async {
    if (failure case final failure?) return Err(failure);
    return Ok(List.unmodifiable(_live()));
  }

  @override
  ResultFuture<PendingEstimate> start({
    required FoodEstimateKind kind,
    required String locale,
    String? text,
  }) async {
    if (failure ?? writeFailure case final failure?) return Err(failure);
    final meal = PendingEstimate(
      id: _newId?.call() ?? _countingId(++_ids),
      createdAt: _clock().toUtc(),
      kind: kind,
      locale: locale,
      text: text,
      state: PendingEstimateState.estimating,
    );
    stored = livePendingEstimates([..._live(), meal], now: _clock());
    return Ok(meal);
  }

  @override
  ResultFuture<PendingEstimate> markReady(
    String id,
    FoodEstimate estimate,
  ) async => _move(id, PendingEstimateState.ready, estimate: estimate);

  @override
  ResultFuture<PendingEstimate> markReviewed(String id) async =>
      _move(id, PendingEstimateState.reviewed);

  @override
  ResultFuture<PendingEstimate> discard(String id) async =>
      _move(id, PendingEstimateState.discarded);

  Result<PendingEstimate> _move(
    String id,
    PendingEstimateState next, {
    FoodEstimate? estimate,
  }) {
    if (failure ?? writeFailure case final failure?) return Err(failure);
    switch (movePendingEstimate(_live(), id, next, estimate: estimate)) {
      case Ok(:final value):
        stored = value.kept;
        return Ok(value.moved);
      case Err(:final failure):
        return Err(failure);
    }
  }
}

/// The [n]th id an [InMemoryPendingEstimateRepository] makes: a valid
/// version 4 UUID, so it can be sent as an estimate's `requestId`.
String _countingId(int n) =>
    '00000000-0000-4000-8000-${n.toRadixString(16).padLeft(12, '0')}';

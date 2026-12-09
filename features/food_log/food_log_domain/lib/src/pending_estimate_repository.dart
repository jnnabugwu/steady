import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_estimate.dart';
import 'package:food_log_domain/src/food_estimate_request.dart';
import 'package:food_log_domain/src/pending_estimate.dart';

/// Meals whose estimates run in the background (#231), kept **on this
/// iPhone only** (`FilePendingEstimateRepository`,
/// `pending_estimates.json`; CLAUDE.md §7). Never synced: what someone ate
/// is health information (App Store 5.1.3(ii)).
///
/// Only meals that are `estimating` or `ready` and younger than
/// [pendingEstimateLifetime] are kept: [markReviewed] and [discard] remove
/// a meal, and every read or write first drops the expired ones.
///
/// Failures: `NotFoundFailure` for an id that isn't waiting (never was,
/// already reviewed or discarded, or expired), `ValidationFailure` for a
/// move its state doesn't allow ([PendingEstimateState.canMoveTo]),
/// [PendingEstimateStorageFailure] when the store can't be read or written.
/// A store that can't be read as Steady writes it reads as empty.
abstract class PendingEstimateRepository {
  /// The meals waiting, oldest first.
  ResultFuture<List<PendingEstimate>> pending();

  /// Adds a meal that's about to be sent for an estimate, `estimating`,
  /// with a new id and the current time (in UTC). Returns it.
  ResultFuture<PendingEstimate> start({
    required FoodEstimateKind kind,
    required String locale,
    String? text,
  });

  /// The meal [id]'s estimate came back: it's `ready`, with [estimate]
  /// (which may be `notFood`). Returns it.
  ResultFuture<PendingEstimate> markReady(String id, FoodEstimate estimate);

  /// The meal [id] was checked and saved to Apple Health: it leaves the
  /// store. Returns it, `reviewed`.
  ResultFuture<PendingEstimate> markReviewed(String id);

  /// The person cancelled the meal [id] or threw its estimate away: it
  /// leaves the store. Returns it, `discarded`.
  ResultFuture<PendingEstimate> discard(String id);
}

/// The pending-estimate store couldn't be found, read or written (a
/// file-system error). Nothing was changed; trying again may work.
final class PendingEstimateStorageFailure extends Failure {
  /// Creates the failure.
  const PendingEstimateStorageFailure(super.message, {super.cause});
}

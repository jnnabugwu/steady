import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_estimate.dart';
import 'package:food_log_domain/src/pending_estimate.dart';

/// The meals in [all] still waiting as of [now]: `estimating` or `ready`,
/// not expired, oldest first (by `createdAt`, then id). What every
/// `PendingEstimateRepository` keeps.
List<PendingEstimate> livePendingEstimates(
  Iterable<PendingEstimate> all, {
  required DateTime now,
}) =>
    [
      for (final meal in all)
        if (!meal.state.isTerminal && !meal.isExpiredAt(now)) meal,
    ]..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });

/// Moves the meal [id] in [live] (already [livePendingEstimates]) to
/// [next], with [estimate] for `ready`. Returns the meals to keep and the
/// moved meal: a terminal [next] leaves the list.
///
/// `NotFoundFailure` when [id] isn't waiting; `ValidationFailure` when its
/// state can't move to [next], or `ready` comes without an estimate.
Result<({List<PendingEstimate> kept, PendingEstimate moved})>
movePendingEstimate(
  List<PendingEstimate> live,
  String id,
  PendingEstimateState next, {
  FoodEstimate? estimate,
}) {
  final index = live.indexWhere((meal) => meal.id == id);
  if (index < 0) {
    return const Err(NotFoundFailure('That meal is no longer waiting'));
  }
  final current = live[index];
  if (!current.state.canMoveTo(next)) {
    return Err(
      ValidationFailure(
        'A ${current.state.name} meal can’t become ${next.name}',
      ),
    );
  }
  if (next == PendingEstimateState.ready && estimate == null) {
    return const Err(ValidationFailure('A ready meal needs its estimate'));
  }
  final moved = current.copyWith(
    state: next,
    estimate: estimate ?? current.estimate,
  );
  final kept = [...live];
  if (next.isTerminal) {
    kept.removeAt(index);
  } else {
    kept[index] = moved;
  }
  return Ok((kept: kept, moved: moved));
}

import 'package:equatable/equatable.dart';
import 'package:failures/failures.dart';

/// The longest a promise can be, in characters.
const weekPromiseMaxLength = 80;

/// The one promise made for a Friday to Thursday week (#398). The daily
/// check-in of that week answers it: kept is `logged`, partly is `partial`,
/// not today is `skipped`.
class WeekPromise extends Equatable {
  /// Creates the promise for the week starting [weekStart] (local midnight).
  const WeekPromise({required this.weekStart, required this.text});

  /// The week's first day, a Friday at local midnight.
  final DateTime weekStart;

  /// What was promised: trimmed, 1 to [weekPromiseMaxLength] characters.
  final String text;

  @override
  List<Object?> get props => [weekStart, text];
}

/// Where promises are kept: on this iPhone only.
abstract class PromiseRepository {
  /// The promise for the week starting [weekStart], or `null` for none.
  ResultFuture<WeekPromise?> promiseFor(DateTime weekStart);

  /// Every promise made, oldest week first (the data export).
  ResultFuture<List<WeekPromise>> promises();

  /// Saves [promise], replacing any for the same week.
  ResultFuture<Unit> save(WeekPromise promise);
}

/// The promise file couldn't be read or written.
class PromiseStorageFailure extends Failure {
  /// Creates a [PromiseStorageFailure].
  const PromiseStorageFailure(super.message, {super.cause});
}

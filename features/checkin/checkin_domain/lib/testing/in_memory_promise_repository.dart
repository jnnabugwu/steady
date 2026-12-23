import 'package:checkin_domain/checkin_domain.dart';
import 'package:failures/failures.dart';

/// A [PromiseRepository] in memory.
class InMemoryPromiseRepository implements PromiseRepository {
  /// Creates a store holding [promises].
  InMemoryPromiseRepository([Iterable<WeekPromise> promises = const []])
    : saved = {for (final p in promises) p.weekStart: p};

  /// The promises held, by week start.
  final Map<DateTime, WeekPromise> saved;

  /// When set, every call fails with it.
  Failure? failWith;

  @override
  ResultFuture<WeekPromise?> promiseFor(DateTime weekStart) async =>
      failWith != null ? Err(failWith!) : Ok(saved[weekStart]);

  @override
  ResultFuture<List<WeekPromise>> promises() async => failWith != null
      ? Err(failWith!)
      : Ok(
          saved.values.toList()
            ..sort((a, b) => a.weekStart.compareTo(b.weekStart)),
        );

  @override
  ResultFuture<Unit> save(WeekPromise promise) async {
    if (failWith != null) return Err(failWith!);
    saved[promise.weekStart] = promise;
    return const Ok(unit);
  }
}

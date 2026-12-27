import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';

/// An [UnlockedStickersStore] in memory.
class InMemoryUnlockedStickersStore implements UnlockedStickersStore {
  /// What's kept.
  UnlockedStickers kept = const UnlockedStickers();

  /// The failure of everything, while set.
  Failure? failure;

  @override
  ResultFuture<UnlockedStickers> read() async =>
      failure == null ? Ok(kept) : Err(failure!);

  @override
  ResultFuture<UnlockedStickers> update(
    UnlockedStickers Function(UnlockedStickers kept) change,
  ) async => failure == null ? Ok(kept = change(kept)) : Err(failure!);

  @override
  ResultFuture<Unit> clear() async {
    if (failure case final failure?) return Err(failure);
    kept = const UnlockedStickers();
    return const Ok(unit);
  }
}

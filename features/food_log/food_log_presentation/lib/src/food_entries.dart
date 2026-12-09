import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_format.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'food_entries.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The food Steady saved on [day]'s local calendar day, read back from
/// Apple Health, oldest first. Normalize [day] to midnight first
/// ([foodDay]), so one day is one provider. A Health error throws its
/// [Failure] into `AsyncError`.
///
/// Auto-dispose family: one per day shown, freed with the screen. Saving,
/// editing and deleting invalidate the whole family, so Today's card
/// follows at once.
@Riverpod(retry: _retryUnlessFailure)
Future<List<FoodEntry>> foodEntriesForDay(Ref ref, DateTime day) async {
  final result = await ref.watch(foodLogRepositoryProvider).entriesFor(day);
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

/// The items of one meal (the ones saved together), as Today's card groups
/// them.
typedef FoodMeal = ({String mealId, DateTime at, List<FoodEntry> items});

/// [entries] grouped by meal, in the order the meals were eaten (each
/// meal's time is its first item's): what Today's card lists.
List<FoodMeal> foodMealsOf(List<FoodEntry> entries) {
  final byMeal = <String, List<FoodEntry>>{};
  for (final entry in entries) {
    (byMeal[entry.mealId] ??= []).add(entry);
  }
  final meals = [
    for (final MapEntry(key: id, value: items) in byMeal.entries)
      (mealId: id, at: items.first.loggedAt, items: items),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return meals;
}

/// The entry [entryId], looked up among today's and yesterday's food (the
/// days an entry can still be changed in: [validateFoodTime]), or `null`
/// when it isn't there: deleted in the Health app, or older. A Health
/// error throws its [Failure] into `AsyncError`.
///
/// Auto-dispose family, keyed by the entry's id.
@Riverpod(retry: _retryUnlessFailure)
Future<FoodEntry?> foodEntry(Ref ref, String entryId) async {
  final now = ref.watch(foodLogClockProvider)();
  final today = foodDay(now);
  for (final day in [today, DateTime(today.year, today.month, today.day - 1)]) {
    final entries = await ref.watch(foodEntriesForDayProvider(day).future);
    for (final entry in entries) {
      if (entry.entryId == entryId) return entry;
    }
  }
  return null;
}

/// Changing or deleting one saved entry: `AsyncData(null)` until something
/// happens, `AsyncLoading` while Apple Health is written, `AsyncError` with
/// a typed [Failure] when it couldn't be (a [FoodLogWriteDeniedFailure]
/// when Steady may not write food).
///
/// Auto-dispose family, keyed by the entry's id: it belongs to the screen.
/// Each write holds a `KeepAliveLink` until it ends, so closing the screen
/// mid-write still refreshes Today.
@riverpod
class FoodEntryController extends _$FoodEntryController {
  @override
  FutureOr<void> build(String entryId) {}

  /// Domain event: FoodEntryEdited. Writes [entry] (same id) in place of
  /// the saved one: Apple Health gets the new values, then the old ones are
  /// removed. Returns whether it was saved.
  Future<bool> editFoodEntry(FoodEntry entry) => _write(
    (repository) async => switch (await repository.updateEntry(entry)) {
      Ok() => const Ok(unit),
      Err(:final failure) => Err(failure),
    },
  );

  /// Domain event: FoodEntryDeleted. Removes the entry's samples from Apple
  /// Health (only ever Steady's own). Returns whether it was removed.
  Future<bool> deleteFoodEntry() =>
      _write((repository) => repository.deleteEntries({entryId}));

  Future<bool> _write(
    ResultFuture<Unit> Function(FoodLogRepository repository) write,
  ) async {
    if (!ref.mounted || state.isLoading) return false;
    state = const AsyncLoading();
    final link = ref.keepAlive();
    try {
      final result = await write(ref.read(foodLogRepositoryProvider));
      if (!ref.mounted) return false;
      switch (result) {
        case Ok():
          ref.invalidate(foodEntriesForDayProvider);
          state = const AsyncData(null);
          return true;
        case Err(:final failure):
          // An edit that failed half way (new values saved, old ones not
          // removed) has still changed Health: read it again either way.
          ref.invalidate(foodEntriesForDayProvider);
          state = AsyncError(failure, StackTrace.current);
          return false;
      }
    } finally {
      link.close();
    }
  }
}

import 'package:analytics/analytics.dart';
import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_entries.dart';
import 'package:food_log_presentation/src/food_log_flow.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'saved_foods.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The saved foods (#237), A to Z: the + sheet, the saved foods screen and
/// Settings all read it. A change on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a saved food
/// never changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.
@Riverpod(retry: _retryUnlessFailure)
class SavedFoods extends _$SavedFoods {
  @override
  Future<List<SavedFood>> build() async =>
      switch (await ref.watch(savedFoodRepositoryProvider).savedFoods()) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };

  /// Domain event: SavedFoodEdited. Saves [food] (renamed, or its numbers
  /// changed) in place of the saved food with its id. Returns `null` once
  /// saved, else why it wasn't.
  Future<Failure?> editSavedFood(SavedFood food) => _write(
    (repository) async => switch (await repository.updateSavedFood(food)) {
      Ok() => const Ok(unit),
      Err(:final failure) => Err(failure),
    },
  );

  /// Domain event: SavedFoodDeleted. Returns `null` once deleted, else why
  /// it wasn't.
  Future<Failure?> deleteSavedFood(String id) =>
      _write((repository) => repository.deleteSavedFood(id));

  /// Domain event: SavedFoodsDeleted (Settings → Saved foods, "Delete saved
  /// foods"). Returns `null` once deleted, else why they weren't.
  Future<Failure?> deleteAllSavedFoods() =>
      _write((repository) => repository.deleteAllSavedFoods());

  Future<Failure?> _write(
    ResultFuture<Unit> Function(SavedFoodRepository repository) write,
  ) async {
    if (!ref.mounted) return null;
    final link = ref.keepAlive();
    try {
      final result = await write(ref.read(savedFoodRepositoryProvider));
      if (!ref.mounted) return null;
      switch (result) {
        case Ok():
          ref.invalidateSelf();
          return null;
        case Err(:final failure):
          return failure;
      }
    } finally {
      link.close();
    }
  }
}

/// The meals Steady wrote to Apple Health lately, merged by meal
/// (`ReadRecentMeals`, #369): read back from Health, never stored.
///
/// Auto-dispose, like [recentFoods]; invalidated with it.
@Riverpod(retry: _retryUnlessFailure)
Future<List<RecentMeal>> recentMeals(Ref ref) async {
  final result = await ReadRecentMeals(ref.watch(foodLogRepositoryProvider))(
    now: ref.watch(foodLogClockProvider)(),
  );
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

/// The foods Steady wrote to Apple Health lately, merged by name and amount
/// (`ReadRecentFoods`, #237): read back from Health, never stored. A
/// Health error throws its [Failure] into `AsyncError`.
///
/// Auto-dispose: read again whenever the + sheet opens. Saving, editing and
/// deleting food invalidates it with the day's entries.
@Riverpod(retry: _retryUnlessFailure)
Future<List<RecentFood>> recentFoods(Ref ref) async {
  final result = await ReadRecentFoods(ref.watch(foodLogRepositoryProvider))(
    now: ref.watch(foodLogClockProvider)(),
  );
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

/// What one tap logged (#237), for the undo banner: the [entries] Apple
/// Health now has, and the food's [name].
final class QuickLogged {
  /// Creates it.
  const QuickLogged({required this.name, required this.entries});

  /// The food's name, as the banner says it.
  final String name;

  /// What was saved to Health. Undo deletes these.
  final List<FoodEntry> entries;
}

/// Logging a saved or recent food in one tap, from the + sheet (#237), and
/// undoing it from the banner. `AsyncData(null)` until something happens,
/// `AsyncLoading` while Apple Health is written, `AsyncError` with a typed
/// [Failure] when it couldn't be.
///
/// **No second review:** the numbers were confirmed when the food was
/// first logged (or saved), so they're written straight away, multiplied
/// by the portion ([foodPortionOf]); "only confirmed numbers are written"
/// still holds. Free: nothing is estimated or sent anywhere but Health
/// (and the anonymous `food_logged` usage event, if sharing is on).
///
/// Auto-dispose: it belongs to the sheet and the banner. Each write holds a
/// `KeepAliveLink` until it ends, so the sheet closing mid-write still
/// refreshes Today.
@riverpod
class QuickLogController extends _$QuickLogController {
  @override
  FutureOr<void> build() {}

  /// Domain event: SavedFoodLogged. Saves [portion] of [food] to Apple
  /// Health now, after [askWrite] (the permission sheet, the first time).
  /// Returns what was logged, or `null` when it wasn't.
  Future<QuickLogged?> logSavedFood(
    SavedFood food,
    FoodPortion portion, {
    required FoodWriteAccessRequest askWrite,
  }) => _log(
    [foodPortionOf(food.toDraft(), portion)],
    FoodLogMethod.saved,
    askWrite,
    name: food.name,
  );

  /// Domain event: MealLogged. Saves [portion] of [meal], every item scaled
  /// by it, to Apple Health now as one meal, after [askWrite]. Each entry
  /// carries the meal's name and id (`SteadyMealName`,
  /// `SteadyMealTemplateId`), so the name stays on past entries when the
  /// meal is renamed or deleted. Returns what was logged, or `null` when it
  /// wasn't. A portion that makes an item more than Health takes (5,000
  /// calories) saves nothing and says why.
  Future<QuickLogged?> logMeal(
    Meal meal,
    FoodPortion portion, {
    required FoodWriteAccessRequest askWrite,
    MealLogFrom from = MealLogFrom.list,
  }) => _logMeal(
    () => _log(
      meal.draftsAt(portion),
      FoodLogMethod.saved,
      askWrite,
      name: meal.name,
      mealName: meal.name,
      mealTemplateId: meal.id,
    ),
    portion,
    from,
  );

  /// Domain event: RecentMealLogged. Saves [portion] of the meal [meal]
  /// as it was last logged, to Apple Health now, after [askWrite]: a
  /// one-off, for a meal whose definition is gone. Carries the same meal
  /// name and id, so it stays one recent meal.
  Future<QuickLogged?> logRecentMeal(
    RecentMeal meal,
    FoodPortion portion, {
    required FoodWriteAccessRequest askWrite,
    MealLogFrom from = MealLogFrom.list,
  }) => _logMeal(
    () => _log(
      [for (final item in meal.items) foodPortionOf(item, portion)],
      FoodLogMethod.recent,
      askWrite,
      name: meal.name,
      mealName: meal.name,
      mealTemplateId: meal.templateId,
    ),
    portion,
    from,
  );

  /// Runs [log], and once a meal is in Apple Health records `meal_logged`:
  /// the item count, a fixed portion label and where from. Never its name.
  Future<QuickLogged?> _logMeal(
    Future<QuickLogged?> Function() log,
    FoodPortion portion,
    MealLogFrom from,
  ) async {
    final logged = await log();
    if (logged != null && ref.mounted) {
      ref
          .read(analyticsProvider)
          .record(
            AnalyticsEvent.mealLogged(
              items: logged.entries.length,
              portion: MealPortionLabel.values.byName(portion.name),
              from: from,
            ),
          );
    }
    return logged;
  }

  /// Domain event: RecentFoodLogged. Saves [portion] of [food] to Apple
  /// Health now, after [askWrite]. Returns what was logged, or `null`.
  Future<QuickLogged?> logRecentFood(
    RecentFood food,
    FoodPortion portion, {
    required FoodWriteAccessRequest askWrite,
  }) => _log(
    [foodPortionOf(food.toDraft(), portion)],
    FoodLogMethod.recent,
    askWrite,
    name: food.name,
  );

  /// Domain event: QuickLogUndone. Removes what [logged] saved from Apple
  /// Health (only ever Steady's own samples). Returns whether it was
  /// removed.
  Future<bool> undoQuickLog(QuickLogged logged) async {
    if (!ref.mounted || state.isLoading) return false;
    state = const AsyncLoading();
    final link = ref.keepAlive();
    try {
      final result = await ref.read(foodLogRepositoryProvider).deleteEntries({
        for (final e in logged.entries) e.entryId,
      });
      if (!ref.mounted) return false;
      _refresh();
      switch (result) {
        case Ok():
          state = const AsyncData(null);
          return true;
        case Err(:final failure):
          state = AsyncError(failure, StackTrace.current);
          return false;
      }
    } finally {
      link.close();
    }
  }

  Future<QuickLogged?> _log(
    List<FoodItemDraft> drafts,
    FoodLogMethod method,
    FoodWriteAccessRequest askWrite, {
    required String name,
    String? mealName,
    String? mealTemplateId,
  }) async {
    if (!ref.mounted || state.isLoading) return null;
    final eatenAt = ref.read(foodLogClockProvider)();
    if (validateFoodMeal(drafts, eatenAt: eatenAt, now: eatenAt)
        case final invalid?) {
      state = AsyncError(invalid, StackTrace.current);
      return null;
    }
    state = const AsyncLoading();
    final link = ref.keepAlive();
    try {
      final access = await askWrite();
      if (!ref.mounted) return null;
      final refused = switch (access) {
        Err(:final failure) => failure,
        Ok(value: FoodWriteAccess.denied) => const FoodLogWriteDeniedFailure(),
        Ok(value: FoodWriteAccess.unavailable) =>
          const FoodLogHealthUnavailableFailure(),
        Ok() => null,
      };
      if (refused != null) {
        state = AsyncError(refused, StackTrace.current);
        return null;
      }
      final saved = await ref
          .read(foodLogRepositoryProvider)
          .saveMeal(
            drafts,
            eatenAt: eatenAt,
            mealName: mealName,
            mealTemplateId: mealTemplateId,
          );
      if (!ref.mounted) return null;
      switch (saved) {
        case Ok(:final value):
          _refresh();
          ref
              .read(analyticsProvider)
              .record(
                AnalyticsEvent.foodLogged(
                  method: method,
                  items: value.length,
                  edited: false,
                ),
              );
          state = const AsyncData(null);
          return QuickLogged(name: name, entries: value);
        case Err(:final failure):
          state = AsyncError(failure, StackTrace.current);
          return null;
      }
    } finally {
      link.close();
    }
  }

  void _refresh() => ref
    ..invalidate(foodEntriesForDayProvider)
    ..invalidate(recentFoodsProvider)
    ..invalidate(recentMealsProvider);
}

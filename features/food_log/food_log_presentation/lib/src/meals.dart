import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'meals.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// The meals the person saved (My meals, #367), A to Z: the Create a meal
/// screen and, later, the + sheet and the Log food screen read it. A change
/// on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a meal never
/// changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.
@Riverpod(retry: _retryUnlessFailure)
class Meals extends _$Meals {
  @override
  Future<List<Meal>> build() async =>
      switch (await ref.watch(mealRepositoryProvider).meals()) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };

  /// Domain event: MealSaved. Saves a new meal named [name] with [items]
  /// (when [id] is `null`), or replaces the meal [id]. Returns the saved
  /// meal, or the [Failure] that stopped it.
  Future<Result<Meal>> saveMeal({
    required String name,
    required List<FoodItemDraft> items,
    String? id,
  }) async {
    final repository = ref.read(mealRepositoryProvider);
    final link = ref.keepAlive();
    try {
      final result = id == null
          ? await repository.addMeal(name: name, items: items)
          : await _update(repository, id, name, items);
      if (ref.mounted && result is Ok<Meal>) ref.invalidateSelf();
      return result;
    } finally {
      link.close();
    }
  }

  Future<Result<Meal>> _update(
    MealRepository repository,
    String id,
    String name,
    List<FoodItemDraft> items,
  ) =>
      // The store keeps the meal's own id and `savedAt`, and says when the id
      // isn't saved.
      repository.updateMeal(
        Meal(id: id, name: name, items: items, savedAt: DateTime.now().toUtc()),
      );

  /// Domain event: MealDeleted. Returns `null` once deleted, else why it
  /// wasn't. Never touches what's in Apple Health.
  Future<Failure?> deleteMeal(String id) async {
    final link = ref.keepAlive();
    try {
      final result = await ref.read(mealRepositoryProvider).deleteMeal(id);
      if (ref.mounted && result is Ok<Unit>) ref.invalidateSelf();
      return switch (result) {
        Ok() => null,
        Err(:final failure) => failure,
      };
    } finally {
      link.close();
    }
  }

  /// Domain event: MealsDeleted (Settings, "Delete saved foods and meals").
  /// Returns `null` once deleted, else why they weren't. Never touches Apple
  /// Health.
  Future<Failure?> deleteAllMeals() async {
    final link = ref.keepAlive();
    try {
      final result = await ref.read(mealRepositoryProvider).deleteAllMeals();
      if (ref.mounted && result is Ok<Unit>) ref.invalidateSelf();
      return switch (result) {
        Ok() => null,
        Err(:final failure) => failure,
      };
    } finally {
      link.close();
    }
  }
}

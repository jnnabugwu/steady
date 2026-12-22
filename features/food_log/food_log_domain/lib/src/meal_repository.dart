import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_entry.dart';
import 'package:food_log_domain/src/meal.dart';

/// The meals the person saved to log again in one tap (My meals, #367),
/// kept on this iPhone only (`FileMealRepository`, `meals.json`, next to
/// `saved_foods.json`; CLAUDE.md §7). Never SwiftData or CloudKit, never
/// synced: a list of what someone eats is health information (App Store
/// 5.1.3(ii)). Like any local file it's in the person's own device backup.
///
/// Contents that aren't the shape Steady writes (not JSON, or another
/// version) read as no meals, and the next write replaces them.
///
/// Nothing here touches Apple Health: changing or deleting a meal never
/// changes the entries already logged from it.
///
/// Failures: `ValidationFailure` for values [validateMeal] refuses, or a
/// name another meal already has ([mealNameTaken]); `NotFoundFailure` for
/// an id that isn't saved; [MealStorageFailure] for a file-system error.
abstract class MealRepository {
  /// Every meal, by name (A to Z, ignoring case).
  ResultFuture<List<Meal>> meals();

  /// Saves a new meal with a new id and the current time. A name another
  /// meal has is refused ([mealNameTaken]): unlike a saved food, a meal is
  /// never replaced by saving one with the same name. Returns what's saved.
  ResultFuture<Meal> addMeal({
    required String name,
    required List<FoodItemDraft> items,
  });

  /// Replaces the meal with [meal]'s id by [meal] (an edit or a rename),
  /// keeping its id and `savedAt`. Returns what's saved.
  ResultFuture<Meal> updateMeal(Meal meal);

  /// Deletes the meal [id]. An id that isn't saved is ignored.
  ResultFuture<Unit> deleteMeal(String id);

  /// Deletes every meal (Settings).
  ResultFuture<Unit> deleteAllMeals();
}

/// The meal store couldn't be found, read or written (a file-system
/// error). Nothing was changed; trying again may work.
final class MealStorageFailure extends Failure {
  /// Creates the failure.
  const MealStorageFailure(super.message, {super.cause});
}

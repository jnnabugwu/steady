import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_entry.dart';
import 'package:food_log_domain/src/saved_food.dart';

/// The foods the person saved to log again in one tap (#237), kept on this
/// iPhone only (`FileSavedFoodRepository`, `saved_foods.json`, next to
/// `onboarding.json`; CLAUDE.md §7). Never SwiftData or CloudKit, never
/// synced: a list of what someone eats is health information (App Store
/// 5.1.3(ii)). Like any local file it's in the person's own device backup.
///
/// Contents that aren't the shape Steady writes (not JSON, or another
/// version) read as no saved foods, and the next write replaces them.
///
/// Nothing here touches Apple Health: changing or deleting a saved food
/// never changes the entries already logged from it.
///
/// Failures: `ValidationFailure` for values [validateSavedFood] refuses, or
/// a name another saved food already has; `NotFoundFailure` for an id
/// that isn't saved; [SavedFoodStorageFailure] for a file-system error.
abstract class SavedFoodRepository {
  /// Every saved food, by name (A to Z, ignoring case).
  ResultFuture<List<SavedFood>> savedFoods();

  /// Saves [food] (its `name` is required) with a new id and the current
  /// time. Saving a name that's already saved ([savedFoodNameKey]) replaces
  /// that food's values instead, keeping its id: the Save switch on a food
  /// already saved updates it. Returns what's saved.
  ResultFuture<SavedFood> addSavedFood(FoodItemDraft food);

  /// Replaces the saved food with [food]'s id by [food] (an edit or a
  /// rename), keeping its id and `savedAt`. Returns what's saved.
  ResultFuture<SavedFood> updateSavedFood(SavedFood food);

  /// Deletes the saved food [id]. An id that isn't saved is ignored.
  ResultFuture<Unit> deleteSavedFood(String id);

  /// Deletes every saved food (Settings → Saved foods).
  ResultFuture<Unit> deleteAllSavedFoods();
}

/// The saved-food store couldn't be found, read or written (a file-system
/// error). Nothing was changed; trying again may work.
final class SavedFoodStorageFailure extends Failure {
  /// Creates the failure.
  const SavedFoodStorageFailure(super.message, {super.cause});
}

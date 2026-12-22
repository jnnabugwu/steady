import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_entry.dart';

/// The food log, which is Apple Health (`HealthFoodLogRepository` in
/// `food_log_data`). iPhone only.
///
/// Nothing is written without an explicit [saveMeal], [updateEntry] or
/// [deleteEntries]: asking for permission and reading never write, and an
/// estimate is never saved on its own (App Store 5.1.3(ii)). Steady keeps
/// no copy of an entry anywhere but Health.
///
/// Failures: a `ValidationFailure` for numbers or a time Health must not be
/// given ([validateFoodMeal]), otherwise a `FoodLogFailure`.
abstract class FoodLogRepository {
  /// Whether Steady may write food to Health. Never shows the permission
  /// sheet.
  ResultFuture<FoodWriteAccess> writeAccess();

  /// Shows the permission sheet asking to write (and read) calories,
  /// protein, carbohydrates and fat, all four together, if it hasn't asked
  /// yet; otherwise returns at once. Called from the first save, never at
  /// launch. `Ok` means the sheet was answered: read [writeAccess] for what
  /// the person chose.
  ResultFuture<Unit> requestWriteAccess();

  /// Saves [items] to Health as one meal eaten at [eatenAt]: each item gets
  /// its own entry id, and all of them one meal id, both made here. Returns
  /// the saved entries, in [items]' order. All or nothing: one invalid item
  /// ([validateFoodMeal]) saves none.
  ///
  /// A food logged from a saved meal passes [mealName] (the name now, a
  /// copy) and [mealTemplateId] (the meal's id): every entry carries them
  /// (`SteadyMealName`, `SteadyMealTemplateId`) and they stay in Health.
  /// Both are checked ([validateMealLabel]).
  ResultFuture<List<FoodEntry>> saveMeal(
    List<FoodItemDraft> items, {
    required DateTime eatenAt,
    String? mealName,
    String? mealTemplateId,
  });

  /// Replaces the saved entry with [entry]'s id by [entry] (an edit: its
  /// meal id and time can change too). An edit writes the new values first
  /// and then removes the old ones, so it can leave a duplicate but never
  /// lose the entry. Returns [entry].
  ResultFuture<FoodEntry> updateEntry(FoodEntry entry);

  /// Removes the entries with these ids from Health. Ids with nothing in
  /// Health are ignored, and nothing another app wrote is ever touched.
  ResultFuture<Unit> deleteEntries(Set<String> entryIds);

  /// The entries Steady saved on [day]'s local calendar day, read back from
  /// Health, oldest first. An entry the person deleted in the Health app is
  /// gone here too.
  ResultFuture<List<FoodEntry>> entriesFor(DateTime day);

  /// The entries Steady saved from [firstDay]'s local calendar day to
  /// [lastDay]'s, inclusive, read back from Health in one read, oldest
  /// first: what recent foods are made from (#237). A `ValidationFailure`
  /// when [firstDay]'s day is after [lastDay]'s.
  ResultFuture<List<FoodEntry>> entriesBetween(
    DateTime firstDay,
    DateTime lastDay,
  );

  /// Whether Steady has saved any food that's still in Health, on any day.
  /// Entries the person deleted (here or in the Health app) don't count.
  /// `false` before food was ever saved, without asking for anything.
  ResultFuture<bool> hasLoggedFood();
}

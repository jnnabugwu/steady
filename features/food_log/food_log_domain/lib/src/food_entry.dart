import 'package:failures/failures.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'food_entry.freezed.dart';

/// The fewest calories one food item may be saved with. Apple Health's
/// rule as Steady applies it (`health_sync_domain`'s `minFoodEntryKcal`).
const int foodItemMinKcal = 1;

/// The most calories one food item may be saved with (`maxFoodEntryKcal`).
const int foodItemMaxKcal = 5000;

/// The most grams of protein, carbohydrates or fat one food item may be
/// saved with (`maxFoodEntryGrams`).
const double foodItemMaxGrams = 1000;

/// One food item as the person saved it: what's in Apple Health, read back.
///
/// Health is the food log: Steady keeps no copy of an entry anywhere else
/// (not `DailyMetric`, not CloudKit, not a file; App Store 5.1.3(ii)).
@freezed
abstract class FoodEntry with _$FoodEntry {
  /// Creates an entry.
  const factory FoodEntry({
    /// This item's id, on every Health sample written for it. Saving an
    /// entry with the same id replaces it (an edit).
    required String entryId,

    /// Shared by the items saved together.
    required String mealId,

    /// Calories, [foodItemMinKcal] to [foodItemMaxKcal].
    required int kcal,

    /// When it was eaten: the time on the review screen.
    required DateTime loggedAt,

    /// The item's name, or `null` for one added by hand without one.
    String? name,

    /// How much ("12 oz"), or `null`.
    String? amount,

    /// Protein in grams, 0 to [foodItemMaxGrams], or `null` for none given.
    double? proteinGrams,

    /// Carbohydrates in grams, like [proteinGrams].
    double? carbsGrams,

    /// Fat in grams, like [proteinGrams].
    double? fatGrams,

    /// Whether the numbers came from an estimate the person confirmed,
    /// rather than typed by hand.
    @Default(false) bool estimated,

    /// The name of the saved meal this item was logged from, as it was
    /// then: a copy, so renaming or deleting the meal later never changes
    /// it. `null` for food that isn't from a meal and for entries from
    /// before meals.
    String? mealName,

    /// The saved meal's id, so recents can tell which meal an entry came
    /// from. `null` like [mealName].
    String? mealTemplateId,
  }) = _FoodEntry;
}

/// One food item to save: a row on the review screen, or one added by hand.
/// `FoodLogRepository.saveMeal` gives it its ids.
@freezed
abstract class FoodItemDraft with _$FoodItemDraft {
  /// Creates a draft.
  const factory FoodItemDraft({
    /// Calories, [foodItemMinKcal] to [foodItemMaxKcal].
    required int kcal,

    /// The item's name, or `null` (adding by hand needs only calories).
    String? name,

    /// How much, or `null`.
    String? amount,

    /// Protein in grams, 0 to [foodItemMaxGrams], or `null`.
    double? proteinGrams,

    /// Carbohydrates in grams, or `null`.
    double? carbsGrams,

    /// Fat in grams, or `null`.
    double? fatGrams,

    /// Whether the numbers came from an estimate (the person still
    /// confirmed them on the review screen).
    @Default(false) bool estimated,
  }) = _FoodItemDraft;
}

/// Why [items], eaten at [eatenAt], can't be saved as of [now], or `null`
/// when they can. The same rules Apple Health's write applies
/// (`validateHealthFoodEntries`, App Store 5.1.3(ii): never write
/// inaccurate data), so a screen can check before saving:
///
/// - at least one item;
/// - calories from [foodItemMinKcal] to [foodItemMaxKcal];
/// - each macro given finite and from 0 to [foodItemMaxGrams];
/// - [eatenAt] no earlier than the start of yesterday (local midnight
///   before [now]'s day) and no later than [now].
///
/// One bad item rejects them all, so a meal is never half-saved.
ValidationFailure? validateFoodMeal(
  List<FoodItemDraft> items, {
  required DateTime eatenAt,
  required DateTime now,
}) {
  if (items.isEmpty) return const ValidationFailure('No food to save');
  for (final item in items) {
    if (validateFoodItem(
          kcal: item.kcal,
          proteinGrams: item.proteinGrams,
          carbsGrams: item.carbsGrams,
          fatGrams: item.fatGrams,
        )
        case final invalid?) {
      return invalid;
    }
  }
  return validateFoodTime(eatenAt, now: now);
}

/// Why [entry] can't be saved again (an edit) as of [now], or `null`:
/// non-blank ids, plus [validateFoodMeal]'s rules for one item.
ValidationFailure? validateFoodEntry(FoodEntry entry, {required DateTime now}) {
  if (entry.entryId.trim().isEmpty || entry.mealId.trim().isEmpty) {
    return const ValidationFailure('Every food entry needs an id and a meal');
  }
  return validateFoodItem(
        kcal: entry.kcal,
        proteinGrams: entry.proteinGrams,
        carbsGrams: entry.carbsGrams,
        fatGrams: entry.fatGrams,
      ) ??
      validateFoodTime(entry.loggedAt, now: now);
}

/// The most characters a meal's name or template id may have on an entry
/// (health_sync_domain's `maxFoodEntryMealTextChars`).
const int mealLabelMaxChars = 60;

/// Why a meal's [name] and [templateId], written on every entry logged from
/// it, can't be saved, or `null`: each, when given, is not blank once
/// trimmed and at most [mealLabelMaxChars] code points.
ValidationFailure? validateMealLabel(String? name, String? templateId) {
  for (final text in [name, templateId]) {
    if (text != null &&
        (text.trim().isEmpty || text.trim().runes.length > mealLabelMaxChars)) {
      return const ValidationFailure(
        'A meal’s name and id must be 1 to 60 characters',
      );
    }
  }
  return null;
}

/// Why an item's numbers can't be saved, or `null` when they can
/// ([validateFoodMeal]'s per-item rules).
ValidationFailure? validateFoodItem({
  required int kcal,
  double? proteinGrams,
  double? carbsGrams,
  double? fatGrams,
}) {
  if (kcal < foodItemMinKcal || kcal > foodItemMaxKcal) {
    return const ValidationFailure('Calories must be from 1 to 5,000 per item');
  }
  for (final grams in [proteinGrams, carbsGrams, fatGrams]) {
    if (grams != null &&
        (!grams.isFinite || grams < 0 || grams > foodItemMaxGrams)) {
      return const ValidationFailure(
        'Protein, carbs and fat must be from 0 to 1,000 g per item',
      );
    }
  }
  return null;
}

/// Why food eaten at [at] can't be saved as of [now], or `null`: it has to
/// be from yesterday or today (local), and not later than [now].
ValidationFailure? validateFoodTime(DateTime at, {required DateTime now}) {
  final local = now.toLocal();
  final earliest = DateTime(local.year, local.month, local.day - 1);
  final eaten = at.toLocal();
  if (eaten.isBefore(earliest) || eaten.isAfter(local)) {
    return const ValidationFailure(
      'Food must be from yesterday or today, and not later than now',
    );
  }
  return null;
}

/// Whether Steady may write food to Apple Health.
enum FoodWriteAccess {
  /// Health isn't available on this device.
  unavailable,

  /// The permission sheet hasn't asked yet: the first save asks
  /// (`FoodLogRepository.requestWriteAccess`).
  notAsked,

  /// The person let Steady write food.
  allowed,

  /// Writing isn't allowed. Usually the person turned it off, and only
  /// Settings → Health → Data Access & Devices → Steady turns it back on;
  /// asking again shows nothing. But iOS 27 can answer this before the
  /// sheet was ever shown, so a save asks
  /// (`FoodLogRepository.requestWriteAccess`) for anything but [allowed].
  denied,
}

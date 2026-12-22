import 'package:failures/failures.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'health_food_entry.freezed.dart';

/// The fewest kilocalories one food entry may have.
const int minFoodEntryKcal = 1;

/// The most kilocalories one food entry may have.
const int maxFoodEntryKcal = 5000;

/// The most characters a meal's name or template id may have in Health
/// (`SteadyMealName`, `SteadyMealTemplateId`), counted in code points.
const int maxFoodEntryMealTextChars = 60;

/// The most grams of protein, carbohydrates or fat one food entry may have.
const double maxFoodEntryGrams = 1000;

/// One food item Steady writes to Apple Health, or read back from it: a
/// `dietaryEnergyConsumed` sample, plus a `dietaryProtein`,
/// `dietaryCarbohydrates` and `dietaryFatTotal` sample for each macro it
/// has, all at [at] and all carrying [entryId] (#199).
///
/// Health is the food log: Steady keeps no copy of an entry anywhere else
/// (not `DailyMetric`, not CloudKit, not a file; App Store 5.1.3(ii)).
/// Every entry is a value the person typed, or saw, could change and saved
/// on the review screen; an estimate is never written on its own.
@freezed
abstract class HealthFoodEntry with _$HealthFoodEntry {
  /// Creates an entry.
  const factory HealthFoodEntry({
    /// One per item, written as the `SteadyEntryId` metadata key on every
    /// sample of the entry. Saving an entry whose id is already in Health
    /// replaces it (an edit).
    required String entryId,

    /// Shared by the items saved together (`SteadyMealId`).
    required String mealId,

    /// Calories, [minFoodEntryKcal] to [maxFoodEntryKcal].
    required int kcal,

    /// When it was eaten: the time on the review screen. From the start of
    /// yesterday (local midnight) to now.
    required DateTime at,

    /// The item's name (`HKMetadataKeyFoodType`), or `null` for an entry
    /// added by hand without one.
    String? name,

    /// How much, as the person or the estimate put it ("12 oz";
    /// `SteadyAmount`), or `null`.
    String? amount,

    /// Protein in grams, 0 to [maxFoodEntryGrams], or `null` for none
    /// given (no protein sample is written).
    double? proteinGrams,

    /// Carbohydrates in grams, 0 to [maxFoodEntryGrams], or `null`.
    double? carbsGrams,

    /// Fat in grams, 0 to [maxFoodEntryGrams], or `null`.
    double? fatGrams,

    /// Whether the numbers came from an estimate the person confirmed
    /// (`SteadyEstimated`), rather than typed by hand.
    @Default(false) bool estimated,

    /// The name of the saved meal this item was logged from, as it was
    /// then (`SteadyMealName`): a copy, so renaming or deleting the meal
    /// later never changes it. `null` for any food that isn't from a meal,
    /// and for every entry written before this existed.
    String? mealName,

    /// The saved meal's id (`SteadyMealTemplateId`), so recents can tell
    /// which meal an entry came from. `null` like [mealName].
    String? mealTemplateId,
  }) = _HealthFoodEntry;
}

/// Why [entries] can't be written to Health as of [now], or `null` when
/// they can (App Store 5.1.3(ii): never write inaccurate data). Checks,
/// before anything is written:
///
/// - at least one entry, and no two with the same `entryId`;
/// - a non-blank `entryId` and `mealId`;
/// - `kcal` from [minFoodEntryKcal] to [maxFoodEntryKcal];
/// - each macro given is finite and from 0 to [maxFoodEntryGrams];
/// - a `mealName` or `mealTemplateId`, when given, not blank once trimmed
///   and at most [maxFoodEntryMealTextChars] code points;
/// - `at` no earlier than the start of yesterday (local midnight before
///   [now]'s day) and no later than [now].
///
/// One bad entry rejects them all, so a meal is never half-saved.
ValidationFailure? validateHealthFoodEntries(
  List<HealthFoodEntry> entries, {
  required DateTime now,
}) {
  if (entries.isEmpty) return const ValidationFailure('No food to save');
  final local = now.toLocal();
  final earliest = DateTime(local.year, local.month, local.day - 1);
  final ids = <String>{};
  for (final entry in entries) {
    if (entry.entryId.trim().isEmpty || entry.mealId.trim().isEmpty) {
      return const ValidationFailure('Every food entry needs an id and a meal');
    }
    if (!ids.add(entry.entryId)) {
      return const ValidationFailure('Two food entries have the same id');
    }
    if (entry.kcal < minFoodEntryKcal || entry.kcal > maxFoodEntryKcal) {
      return const ValidationFailure(
        'Calories must be from 1 to 5,000 per item',
      );
    }
    for (final grams in [
      entry.proteinGrams,
      entry.carbsGrams,
      entry.fatGrams,
    ]) {
      if (grams != null &&
          (!grams.isFinite || grams < 0 || grams > maxFoodEntryGrams)) {
        return const ValidationFailure(
          'Protein, carbs and fat must be from 0 to 1,000 g per item',
        );
      }
    }
    for (final text in [entry.mealName, entry.mealTemplateId]) {
      if (text != null &&
          (text.trim().isEmpty ||
              text.trim().runes.length > maxFoodEntryMealTextChars)) {
        return const ValidationFailure(
          'A meal’s name and id must be 1 to 60 characters',
        );
      }
    }
    final at = entry.at.toLocal();
    if (at.isBefore(earliest) || at.isAfter(local)) {
      return const ValidationFailure(
        'A food entry must be from yesterday or today, and not later than now',
      );
    }
  }
  return null;
}

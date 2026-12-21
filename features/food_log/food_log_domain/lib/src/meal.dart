import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_entry.dart';
import 'package:food_log_domain/src/food_portion.dart';
import 'package:food_log_domain/src/saved_food.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'meal.freezed.dart';

/// The most characters a meal's name may have, in code points (the same as
/// a saved food's, and what `SteadyMealName` allows in Health).
const int mealMaxNameChars = 60;

/// The most items one meal may have.
const int mealMaxItems = 20;

/// A meal the person saved to log again in one tap (My meals, #367): a name
/// and a list of foods. Kept in `meals.json` on this iPhone only
/// (`MealRepository`), never a photo.
///
/// Totals are always worked out from the items, never typed. Logging it
/// writes each item to Apple Health (`FoodLogRepository.saveMeal`, with the
/// meal's name and id as metadata); editing or deleting it never changes
/// what's already there. Health is the food log: Steady keeps only this
/// definition, never a record of what was eaten.
@freezed
abstract class Meal with _$Meal {
  /// Creates a meal.
  const factory Meal({
    /// Made by the repository; never shown. Written to Health as
    /// `SteadyMealTemplateId` on every entry logged from it.
    required String id,

    /// The name the person gave it. Never blank, at most
    /// [mealMaxNameChars], and no two meals share one ([mealNameKey]).
    required String name,

    /// The foods in it, in the order the person put them: one to
    /// [mealMaxItems]. Each has a name and calories ([validateMeal]).
    required List<FoodItemDraft> items,

    /// When it was first saved, in UTC.
    required DateTime savedAt,
  }) = _Meal;

  const Meal._();

  /// All the items added up, as one food: calories and each macro (a macro
  /// no item has stays `null`), `estimated` if any item was ("about").
  FoodItemDraft get total => combinedFoodDraft(items, name: name);

  /// Whether any item's numbers came from an estimate, so the meal's total
  /// reads "about".
  bool get estimated => items.any((item) => item.estimated);

  /// The items to log at [portion]: every item scaled by it
  /// ([foodPortionOf]).
  List<FoodItemDraft> draftsAt(FoodPortion portion) => [
    for (final item in items) foodPortionOf(item, portion),
  ];
}

/// Why a meal named [name] with [items] can't be kept, or `null`: a name
/// that isn't blank and fits [mealMaxNameChars], one to [mealMaxItems]
/// items, and each item a saved food could be (a name, an amount that fits,
/// numbers Health takes: [validateSavedFood]), since logging writes them
/// there.
ValidationFailure? validateMeal({
  required String? name,
  required List<FoodItemDraft> items,
}) {
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty) return const ValidationFailure('A meal needs a name');
  if (trimmed.runes.length > mealMaxNameChars) {
    return const ValidationFailure('A meal’s name is at most 60 characters');
  }
  if (items.isEmpty) {
    return const ValidationFailure('A meal needs at least one food');
  }
  if (items.length > mealMaxItems) {
    return const ValidationFailure('A meal has at most 20 foods');
  }
  for (final item in items) {
    if (validateSavedFood(
          name: item.name,
          amount: item.amount,
          kcal: item.kcal,
          proteinGrams: item.proteinGrams,
          carbsGrams: item.carbsGrams,
          fatGrams: item.fatGrams,
        )
        case final bad?) {
      return bad;
    }
  }
  return null;
}

/// What saving or renaming a meal to another meal's name answers.
const mealNameTaken = ValidationFailure('Another meal already has that name');

/// [meals] in the order they're listed: by name, A to Z, ignoring case; then
/// by when they were saved.
List<Meal> sortMeals(Iterable<Meal> meals) => [...meals]
  ..sort((a, b) {
    final byName = mealNameKey(a.name).compareTo(mealNameKey(b.name));
    return byName != 0 ? byName : a.savedAt.compareTo(b.savedAt);
  });

/// A meal's name as compared for sameness: trimmed, lower case, with runs
/// of spaces as one ([savedFoodNameKey]).
String mealNameKey(String name) => savedFoodNameKey(name);

/// [items] with names and amounts trimmed and a blank amount left out: how
/// a meal's items are kept.
List<FoodItemDraft> tidyMealItems(List<FoodItemDraft> items) => [
  for (final item in items)
    item.copyWith(
      name: item.name?.trim(),
      amount: switch (item.amount?.trim()) {
        null || '' => null,
        final amount => amount,
      },
    ),
];

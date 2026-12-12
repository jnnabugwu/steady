import 'package:food_log_domain/src/food_entry.dart';

/// How much of a saved or recent food to log in one tap (#237): the amount
/// picker's ½, 1, 1½ and 2.
enum FoodPortion {
  /// Half of it.
  half(0.5, '½'),

  /// As saved.
  one(1, '1'),

  /// One and a half.
  oneAndHalf(1.5, '1½'),

  /// Twice as much.
  two(2, '2');

  FoodPortion(this.factor, this.label);

  /// What every number is multiplied by.
  final double factor;

  /// The picker's label.
  final String label;
}

/// [food] multiplied by [portion], to save to Apple Health: calories
/// rounded to a whole number (at least 1), each macro to one decimal. The
/// amount says how much: unchanged for [FoodPortion.one], else "2 × 1 cup",
/// or "2 servings" when there was none. The result is still checked like
/// any save ([validateFoodMeal]): two portions of 3,000 calories aren't one
/// item Health takes.
FoodItemDraft foodPortionOf(FoodItemDraft food, FoodPortion portion) {
  if (portion == FoodPortion.one) return food;
  final factor = portion.factor;
  double? grams(double? value) =>
      value == null ? null : (value * factor * 10).round() / 10;
  final amount = food.amount?.trim();
  final kcal = (food.kcal * factor).round();
  return food.copyWith(
    kcal: kcal < foodItemMinKcal ? foodItemMinKcal : kcal,
    proteinGrams: grams(food.proteinGrams),
    carbsGrams: grams(food.carbsGrams),
    fatGrams: grams(food.fatGrams),
    amount: amount == null || amount.isEmpty
        ? '${portion.label} ${portion.factor > 1 ? 'servings' : 'serving'}'
        : '${portion.label} × $amount',
  );
}

import 'package:food_log_domain/src/food_entry.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'nutrition_label.freezed.dart';

/// What was read from a Nutrition Facts panel (#239), per serving, on the
/// iPhone. Every value is `null` where the panel couldn't be read: the
/// person fills it in. Nothing is ever guessed.
@freezed
abstract class NutritionLabel with _$NutritionLabel {
  /// Creates a reading.
  const factory NutritionLabel({
    /// Calories per serving, or `null` if it couldn't be read.
    int? kcal,

    /// Protein per serving, in grams, or `null`.
    double? proteinGrams,

    /// Total carbohydrate per serving, in grams, or `null`.
    double? carbsGrams,

    /// Total fat per serving, in grams, or `null`.
    double? fatGrams,

    /// The serving size as printed ("2/3 cup (55g)"), or `null`.
    String? servingSize,

    /// Servings per container, or `null`.
    double? servingsPerContainer,
  }) = _NutritionLabel;

  const NutritionLabel._();

  /// Whether nothing at all was read: the photo had no Nutrition Facts
  /// panel Steady could find.
  bool get isEmpty =>
      kcal == null &&
      proteinGrams == null &&
      carbsGrams == null &&
      fatGrams == null &&
      servingSize == null &&
      servingsPerContainer == null;

  /// The fields left empty, in the panel's order, for the screen to name.
  List<NutritionLabelField> get unread => [
    if (kcal == null) NutritionLabelField.calories,
    if (fatGrams == null) NutritionLabelField.fat,
    if (carbsGrams == null) NutritionLabelField.carbs,
    if (proteinGrams == null) NutritionLabelField.protein,
  ];
}

/// A number on the panel that [NutritionLabel] carries.
enum NutritionLabelField {
  /// Calories.
  calories,

  /// Total fat.
  fat,

  /// Total carbohydrate.
  carbs,

  /// Protein.
  protein,
}

/// The fewest servings the servings picker offers.
const double minFoodServings = 0.25;

/// The most servings the servings picker offers.
const double maxFoodServings = 50;

/// [perServing] times [servings]: what's saved when the person ate that many
/// servings of a food whose one serving is [perServing] (from a label, or a
/// product's serving). Calories round to a whole number and grams to a tenth.
/// [servingSize] ("2/3 cup (55g)") goes into the amount, e.g.
/// "1½ × 2/3 cup (55g)", or "1½ servings" without it.
///
/// A value that's `null` per serving stays `null`: it was never read.
FoodItemDraft foodForServings(
  FoodItemDraft perServing, {
  required double servings,
  String? servingSize,
}) {
  double? times(double? grams) =>
      grams == null ? null : (grams * servings * 10).round() / 10;
  final size = servingSize?.trim();
  final count = formatServings(servings);
  return perServing.copyWith(
    kcal: (perServing.kcal * servings).round(),
    proteinGrams: times(perServing.proteinGrams),
    carbsGrams: times(perServing.carbsGrams),
    fatGrams: times(perServing.fatGrams),
    amount: size == null || size.isEmpty
        ? '$count ${servings == 1 ? 'serving' : 'servings'}'
        : '$count × $size',
    estimated: false,
  );
}

/// [servings] as people write it: "1", "1½", "¼", "2¾", or "1.3" for
/// anything that isn't a quarter.
String formatServings(double servings) {
  final whole = servings.floor();
  final quarters = ((servings - whole) * 4).round();
  if ((servings - whole - quarters / 4).abs() > 0.001) {
    return servings.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');
  }
  if (quarters == 4) return '${whole + 1}';
  const fractions = ['', '¼', '½', '¾'];
  if (whole == 0 && quarters > 0) return fractions[quarters];
  return '$whole${fractions[quarters]}';
}

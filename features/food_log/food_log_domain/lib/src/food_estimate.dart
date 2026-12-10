import 'package:food_log_domain/src/food_entry.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'food_estimate.freezed.dart';

/// How sure the estimate is about an item. Every level is shown as "about";
/// a [low] one also says "rough guess", in muted text, never a warning
/// colour (docs/technical_decisions.md, "Voice food logging writes to Apple
/// Health, and is paid", item 10).
enum EstimateConfidence {
  /// The item and its amount were clear.
  high,

  /// A typical portion or recipe was assumed.
  medium,

  /// A guess.
  low,
}

/// One food or drink in a [FoodEstimate]: what the review screen shows, and
/// what the person can change before anything reaches Apple Health.
///
/// Every number is a whole one, never negative (`food_log_data` rounds the
/// proxy's decimals and drops what's out of range). An estimate is never
/// written to Health on its own: only a [FoodItemDraft] the person saved on
/// the review screen is ([toDraft]).
@freezed
abstract class EstimatedItem with _$EstimatedItem {
  /// Creates an item.
  const factory EstimatedItem({
    /// The food, in a few words ("Scrambled eggs"). Never blank.
    required String name,

    /// Calories, 0 to 5,000. Zero is possible (black coffee, water); it's
    /// shown, but Health takes at least 1 per entry, so the review screen
    /// leaves it out of the save ("No calories, so it isn't saved.")
    /// unless the person types a number. Never rounded up.
    required int kcal,

    /// How sure the estimate is.
    required EstimateConfidence confidence,

    /// How much, in everyday measures ("2 large"), or `null` when the
    /// estimate gave none.
    String? amount,

    /// Protein in grams, 0 to 1,000, or `null` when the estimate gave none
    /// (or gave one out of range, which is dropped rather than guessed).
    int? proteinGrams,

    /// Carbohydrates in grams, like [proteinGrams].
    int? carbsGrams,

    /// Fat in grams, like [proteinGrams].
    int? fatGrams,
  }) = _EstimatedItem;

  const EstimatedItem._();

  /// This item as it would be saved, marked as an estimate, for the review
  /// screen to start from. Nothing is saved until the person confirms it.
  FoodItemDraft toDraft() => FoodItemDraft(
    name: name,
    amount: amount,
    kcal: kcal,
    proteinGrams: proteinGrams?.toDouble(),
    carbsGrams: carbsGrams?.toDouble(),
    fatGrams: fatGrams?.toDouble(),
    estimated: true,
  );
}

/// What the estimate service made of a meal: its [items], or [notFood].
///
/// [notFood] is a valid answer, not a failure: the photo or the words had
/// nothing to log (a question, a request for advice, a photo with no food).
/// The screen says "No food in that one." It comes with no items.
@freezed
abstract class FoodEstimate with _$FoodEstimate {
  /// Creates an estimate.
  const factory FoodEstimate({
    /// One per food or drink, in the order the estimate gave them. Empty
    /// when [notFood].
    required List<EstimatedItem> items,

    /// Whether there was nothing to log.
    @Default(false) bool notFood,
  }) = _FoodEstimate;

  const FoodEstimate._();

  /// The answer for nothing to log.
  static const FoodEstimate nothingToLog = FoodEstimate(
    items: [],
    notFood: true,
  );

  /// The meal's calories, summed over [items]: the review screen's total.
  /// Never compared against anything (no target, no "left").
  int get totalKcal => items.fold(0, (sum, item) => sum + item.kcal);
}

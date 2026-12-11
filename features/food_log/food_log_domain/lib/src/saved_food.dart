import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_entry.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'saved_food.freezed.dart';

/// The most characters a saved food's name, or its amount, may have,
/// counted in Unicode code points (Dart runes), like Steady's other text
/// limits.
const int savedFoodMaxTextChars = 60;

/// [text] trimmed and cut to at most [savedFoodMaxTextChars] code points,
/// never splitting one: what a suggested name can be pre-filled with.
String capSavedFoodText(String text) {
  final trimmed = text.trim();
  final runes = trimmed.runes;
  if (runes.length <= savedFoodMaxTextChars) return trimmed;
  return String.fromCharCodes(runes.take(savedFoodMaxTextChars)).trimRight();
}

/// Whether [amount] fits a saved food: absent, or at most
/// [savedFoodMaxTextChars] code points once trimmed.
bool savedFoodAmountFits(String? amount) =>
    (amount?.trim().runes.length ?? 0) <= savedFoodMaxTextChars;

/// A food the person saved to log again in one tap (#237): the Save switch
/// on the review screen, whatever the numbers came from (an estimate, a
/// barcode, a label, by hand). Kept in `saved_foods.json` on this iPhone
/// only (`SavedFoodRepository`), never a photo.
///
/// Logging it writes a new entry to Apple Health; editing or deleting it
/// never changes what's already there.
@freezed
abstract class SavedFood with _$SavedFood {
  /// Creates a saved food.
  const factory SavedFood({
    /// Made by the repository; never shown.
    required String id,

    /// The name the person gave it. Never blank, at most
    /// [savedFoodMaxTextChars], and no two saved foods share one
    /// ([savedFoodNameKey]).
    required String name,

    /// Calories for one portion, [foodItemMinKcal] to [foodItemMaxKcal].
    required int kcal,

    /// When it was first saved, in UTC.
    required DateTime savedAt,

    /// How much one portion is ("1 bowl"), or `null`.
    String? amount,

    /// Protein in grams, 0 to [foodItemMaxGrams], or `null` for none given.
    double? proteinGrams,

    /// Carbohydrates in grams, like [proteinGrams].
    double? carbsGrams,

    /// Fat in grams, like [proteinGrams].
    double? fatGrams,

    /// Whether the numbers came from an estimate the person confirmed: the
    /// entries it logs say so too, as the first one did.
    @Default(false) bool estimated,
  }) = _SavedFood;

  const SavedFood._();

  /// One portion of it, as a draft to save to Health.
  FoodItemDraft toDraft() => FoodItemDraft(
    name: name,
    amount: amount,
    kcal: kcal,
    proteinGrams: proteinGrams,
    carbsGrams: carbsGrams,
    fatGrams: fatGrams,
    estimated: estimated,
  );
}

/// Why a saved food with these values can't be kept, or `null` when it
/// can: a name that isn't blank, a name and amount of at most
/// [savedFoodMaxTextChars], and numbers Apple Health would take for one
/// item ([validateFoodItem]), since logging it writes them there.
ValidationFailure? validateSavedFood({
  required String? name,
  required int kcal,
  String? amount,
  double? proteinGrams,
  double? carbsGrams,
  double? fatGrams,
}) {
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty) {
    return const ValidationFailure('A saved food needs a name');
  }
  if (trimmed.runes.length > savedFoodMaxTextChars ||
      !savedFoodAmountFits(amount)) {
    return const ValidationFailure(
      'A saved food’s name and amount are at most 60 characters',
    );
  }
  return validateFoodItem(
    kcal: kcal,
    proteinGrams: proteinGrams,
    carbsGrams: carbsGrams,
    fatGrams: fatGrams,
  );
}

/// What renaming a saved food to another saved food's name answers.
const savedFoodNameTaken = ValidationFailure(
  'Another saved food already has that name',
);

/// [foods] in the order they're listed: by name, A to Z, ignoring case;
/// then by when they were saved.
List<SavedFood> sortSavedFoods(Iterable<SavedFood> foods) =>
    [...foods]..sort((a, b) {
      final byName = savedFoodNameKey(a.name)
          .compareTo(savedFoodNameKey(b.name));
      return byName != 0 ? byName : a.savedAt.compareTo(b.savedAt);
    });

/// A saved food's name as compared for sameness: trimmed, lower case, with
/// runs of spaces as one. "Oatmeal " and "oatmeal" are the same food.
String savedFoodNameKey(String name) =>
    name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// [items], saved together on the review screen, as one food to save
/// (`SavedFoodRepository.addSavedFood`) named [name]: calories and each
/// macro added up (a macro no item has stays `null`), the amount kept only
/// for a single item, and `estimated` if any item was.
FoodItemDraft combinedFoodDraft(List<FoodItemDraft> items, {String? name}) {
  double? sum(double? Function(FoodItemDraft item) grams) {
    double? total;
    for (final item in items) {
      if (grams(item) case final value?) total = (total ?? 0) + value;
    }
    return total;
  }

  return FoodItemDraft(
    name: name,
    amount: items.length == 1 ? items.single.amount : null,
    kcal: items.fold(0, (total, item) => total + item.kcal),
    proteinGrams: sum((item) => item.proteinGrams),
    carbsGrams: sum((item) => item.carbsGrams),
    fatGrams: sum((item) => item.fatGrams),
    estimated: items.any((item) => item.estimated),
  );
}

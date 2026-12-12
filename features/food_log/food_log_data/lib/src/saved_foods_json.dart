import 'package:food_log_domain/food_log_domain.dart';

/// The `saved_foods.json` format's version. A file with another version
/// reads as no saved foods (and the next write replaces it).
const int savedFoodsFileVersion = 1;

/// [foods] as the file's JSON:
///
/// ```json
/// {"version": 1, "foods": [{
///   "id": "…", "name": "Oatmeal", "amount": "1 cup"?, "kcal": 150,
///   "proteinG": 5?, "carbsG": 27?, "fatG": 3?, "estimated": false,
///   "savedAt": "2026-12-09T18:30:00.000Z"
/// }]}
/// ```
///
/// `savedAt` is UTC. Never a photo, and nothing from Apple Health.
Map<String, Object?> encodeSavedFoodsFile(List<SavedFood> foods) => {
  'version': savedFoodsFileVersion,
  'foods': [
    for (final food in foods)
      {
        'id': food.id,
        'name': food.name,
        if (food.amount != null) 'amount': food.amount,
        'kcal': food.kcal,
        if (food.proteinGrams != null) 'proteinG': food.proteinGrams,
        if (food.carbsGrams != null) 'carbsG': food.carbsGrams,
        if (food.fatGrams != null) 'fatG': food.fatGrams,
        'estimated': food.estimated,
        'savedAt': food.savedAt.toUtc().toIso8601String(),
      },
  ],
};

/// The saved foods in [json], the file's decoded contents. Throws a
/// [FormatException] for anything that isn't the shape
/// [encodeSavedFoodsFile] writes (another version, or values a saved food
/// can't have, included): the caller reads that as no saved foods.
List<SavedFood> decodeSavedFoodsFile(Object? json) {
  if (json case {
    'version': savedFoodsFileVersion,
    'foods': final List<Object?> foods,
  }) {
    return [for (final food in foods) _decodeFood(food)];
  }
  throw const FormatException('Not a saved foods file');
}

SavedFood _decodeFood(Object? json) {
  if (json case {
    'id': final String id,
    'name': final String name,
    'kcal': final int kcal,
    'estimated': final bool estimated,
    'savedAt': final String savedAt,
  }) {
    final map = json as Map<String, Object?>;
    final amount = map['amount'];
    if (amount != null && amount is! String) {
      throw const FormatException('A saved food’s amount must be a string');
    }
    double? grams(String key) => switch (map[key]) {
      null => null,
      final num value => value.toDouble(),
      _ => throw FormatException('A saved food’s $key must be a number'),
    };
    final food = SavedFood(
      id: id,
      name: name,
      amount: amount as String?,
      kcal: kcal,
      proteinGrams: grams('proteinG'),
      carbsGrams: grams('carbsG'),
      fatGrams: grams('fatG'),
      estimated: estimated,
      savedAt: DateTime.parse(savedAt).toUtc(),
    );
    if (id.trim().isEmpty ||
        validateSavedFood(
              name: food.name,
              amount: food.amount,
              kcal: food.kcal,
              proteinGrams: food.proteinGrams,
              carbsGrams: food.carbsGrams,
              fatGrams: food.fatGrams,
            ) !=
            null) {
      throw const FormatException('Not a saved food Steady would keep');
    }
    return food;
  }
  throw const FormatException('Not a saved food');
}

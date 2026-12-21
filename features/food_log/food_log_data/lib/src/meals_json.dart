import 'package:food_log_domain/food_log_domain.dart';

/// The `meals.json` format's version. A file with another version reads as
/// no meals (and the next write replaces it).
const int mealsFileVersion = 1;

/// [meals] as the file's JSON:
///
/// ```json
/// {"version": 1, "meals": [{
///   "id": "…", "name": "Post-gym bowl",
///   "savedAt": "2026-12-20T18:30:00.000Z",
///   "items": [{
///     "name": "Rice", "amount": "1 cup"?, "kcal": 200,
///     "proteinG": 4?, "carbsG": 45?, "fatG": 0.5?, "estimated": false
///   }]
/// }]}
/// ```
///
/// `savedAt` is UTC. Never a photo, and nothing from Apple Health.
Map<String, Object?> encodeMealsFile(List<Meal> meals) => {
  'version': mealsFileVersion,
  'meals': [
    for (final meal in meals)
      {
        'id': meal.id,
        'name': meal.name,
        'savedAt': meal.savedAt.toUtc().toIso8601String(),
        'items': [
          for (final item in meal.items)
            {
              'name': item.name,
              if (item.amount != null) 'amount': item.amount,
              'kcal': item.kcal,
              if (item.proteinGrams != null) 'proteinG': item.proteinGrams,
              if (item.carbsGrams != null) 'carbsG': item.carbsGrams,
              if (item.fatGrams != null) 'fatG': item.fatGrams,
              'estimated': item.estimated,
            },
        ],
      },
  ],
};

/// The meals in [json], the file's decoded contents. Throws a
/// [FormatException] for anything that isn't the shape [encodeMealsFile]
/// writes (another version, or values a meal can't have, included): the
/// caller reads that as no meals.
List<Meal> decodeMealsFile(Object? json) {
  if (json case {
    'version': mealsFileVersion,
    'meals': final List<Object?> meals,
  }) {
    return [for (final meal in meals) _decodeMeal(meal)];
  }
  throw const FormatException('Not a meals file');
}

Meal _decodeMeal(Object? json) {
  if (json case {
    'id': final String id,
    'name': final String name,
    'savedAt': final String savedAt,
    'items': final List<Object?> items,
  }) {
    final meal = Meal(
      id: id,
      name: name,
      items: [for (final item in items) _decodeItem(item)],
      savedAt: DateTime.parse(savedAt).toUtc(),
    );
    if (id.trim().isEmpty ||
        validateMeal(name: meal.name, items: meal.items) != null) {
      throw const FormatException('Not a meal Steady would keep');
    }
    return meal;
  }
  throw const FormatException('Not a meal');
}

FoodItemDraft _decodeItem(Object? json) {
  if (json case {
    'name': final String name,
    'kcal': final int kcal,
    'estimated': final bool estimated,
  }) {
    final map = json as Map<String, Object?>;
    final amount = map['amount'];
    if (amount != null && amount is! String) {
      throw const FormatException('A meal item’s amount must be a string');
    }
    double? grams(String key) => switch (map[key]) {
      null => null,
      final num value => value.toDouble(),
      _ => throw FormatException('A meal item’s $key must be a number'),
    };
    return FoodItemDraft(
      name: name,
      amount: amount as String?,
      kcal: kcal,
      proteinGrams: grams('proteinG'),
      carbsGrams: grams('carbsG'),
      fatGrams: grams('fatG'),
      estimated: estimated,
    );
  }
  throw const FormatException('Not a meal item');
}

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [SavedFoodRepository] in memory: [foods] is what's "in
/// `saved_foods.json`".
///
/// Follows the same contract as `FileSavedFoodRepository`
/// (`package:food_log_data/testing/saved_food_repository_contract.dart`):
/// [validateSavedFood]'s rules, one food per name, A to Z, and ids
/// `saved-1`, `saved-2`, … unless `newId` is given.
class InMemorySavedFoodRepository implements SavedFoodRepository {
  /// Creates the store, holding [initial]. [clock] is "now" for `savedAt`.
  InMemorySavedFoodRepository({
    List<SavedFood> initial = const [],
    DateTime Function()? clock,
    this._newId,
  }) : _clock = clock ?? DateTime.now {
    for (final food in initial) {
      foods[food.id] = food;
    }
  }

  final DateTime Function() _clock;
  final String Function()? _newId;
  var _ids = 0;

  /// When set, every call fails with it.
  Failure? failure;

  /// What's saved, by id.
  final Map<String, SavedFood> foods = {};

  @override
  ResultFuture<List<SavedFood>> savedFoods() async {
    if (failure case final failure?) return Err(failure);
    return Ok(sortSavedFoods(foods.values));
  }

  @override
  ResultFuture<SavedFood> addSavedFood(FoodItemDraft food) async {
    if (failure case final failure?) return Err(failure);
    if (_invalid(food.name, food.amount, food.kcal, food) case final bad?) {
      return Err(bad);
    }
    final name = food.name!.trim();
    final existing = foods.values
        .where((f) => savedFoodNameKey(f.name) == savedFoodNameKey(name))
        .firstOrNull;
    final saved = SavedFood(
      id: existing?.id ?? _newId?.call() ?? 'saved-${++_ids}',
      name: name,
      amount: _text(food.amount),
      kcal: food.kcal,
      proteinGrams: food.proteinGrams,
      carbsGrams: food.carbsGrams,
      fatGrams: food.fatGrams,
      estimated: food.estimated,
      savedAt: existing?.savedAt ?? _clock().toUtc(),
    );
    foods[saved.id] = saved;
    return Ok(saved);
  }

  @override
  ResultFuture<SavedFood> updateSavedFood(SavedFood food) async {
    if (failure case final failure?) return Err(failure);
    final current = foods[food.id];
    if (current == null) {
      return const Err(NotFoundFailure('That food isn’t saved'));
    }
    if (_invalid(food.name, food.amount, food.kcal, food.toDraft())
        case final bad?) {
      return Err(bad);
    }
    final key = savedFoodNameKey(food.name);
    if (foods.values.any(
      (f) => f.id != food.id && savedFoodNameKey(f.name) == key,
    )) {
      return const Err(savedFoodNameTaken);
    }
    final saved = food.copyWith(
      name: food.name.trim(),
      amount: _text(food.amount),
      savedAt: current.savedAt,
    );
    foods[saved.id] = saved;
    return Ok(saved);
  }

  @override
  ResultFuture<Unit> deleteSavedFood(String id) async {
    if (failure case final failure?) return Err(failure);
    foods.remove(id);
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> deleteAllSavedFoods() async {
    if (failure case final failure?) return Err(failure);
    foods.clear();
    return const Ok(unit);
  }

  static ValidationFailure? _invalid(
    String? name,
    String? amount,
    int kcal,
    FoodItemDraft food,
  ) => validateSavedFood(
    name: name,
    amount: amount,
    kcal: kcal,
    proteinGrams: food.proteinGrams,
    carbsGrams: food.carbsGrams,
    fatGrams: food.fatGrams,
  );

  static String? _text(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

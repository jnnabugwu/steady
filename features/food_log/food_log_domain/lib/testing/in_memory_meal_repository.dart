import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [MealRepository] in memory: [meals] is what's "in `meals.json`".
///
/// Follows the same contract as `FileMealRepository`
/// (`package:food_log_data/testing/meal_repository_contract.dart`):
/// [validateMeal]'s rules, one meal per name, A to Z, and ids `meal-1`,
/// `meal-2`, … unless `newId` is given.
class InMemoryMealRepository implements MealRepository {
  /// Creates the store, holding [initial]. [clock] is "now" for `savedAt`.
  InMemoryMealRepository({
    List<Meal> initial = const [],
    DateTime Function()? clock,
    this._newId,
  }) : _clock = clock ?? DateTime.now {
    for (final meal in initial) {
      store[meal.id] = meal;
    }
  }

  final DateTime Function() _clock;
  final String Function()? _newId;
  var _ids = 0;

  /// When set, every call fails with it.
  Failure? failure;

  /// What's saved, by id.
  final Map<String, Meal> store = {};

  @override
  ResultFuture<List<Meal>> meals() async {
    if (failure case final failure?) return Err(failure);
    return Ok(sortMeals(store.values));
  }

  @override
  ResultFuture<Meal> addMeal({
    required String name,
    required List<FoodItemDraft> items,
  }) async {
    if (failure case final failure?) return Err(failure);
    if (validateMeal(name: name, items: items) case final bad?) {
      return Err(bad);
    }
    final key = mealNameKey(name);
    if (store.values.any((m) => mealNameKey(m.name) == key)) {
      return const Err(mealNameTaken);
    }
    final saved = Meal(
      id: _newId?.call() ?? 'meal-${++_ids}',
      name: name.trim(),
      items: tidyMealItems(items),
      savedAt: _clock().toUtc(),
    );
    store[saved.id] = saved;
    return Ok(saved);
  }

  @override
  ResultFuture<Meal> updateMeal(Meal meal) async {
    if (failure case final failure?) return Err(failure);
    final current = store[meal.id];
    if (current == null) {
      return const Err(NotFoundFailure('That meal isn’t saved'));
    }
    if (validateMeal(name: meal.name, items: meal.items) case final bad?) {
      return Err(bad);
    }
    final key = mealNameKey(meal.name);
    if (store.values.any(
      (m) => m.id != meal.id && mealNameKey(m.name) == key,
    )) {
      return const Err(mealNameTaken);
    }
    final saved = meal.copyWith(
      name: meal.name.trim(),
      items: tidyMealItems(meal.items),
      savedAt: current.savedAt,
    );
    store[saved.id] = saved;
    return Ok(saved);
  }

  @override
  ResultFuture<Unit> deleteMeal(String id) async {
    if (failure case final failure?) return Err(failure);
    store.remove(id);
    return const Ok(unit);
  }

  @override
  ResultFuture<Unit> deleteAllMeals() async {
    if (failure case final failure?) return Err(failure);
    store.clear();
    return const Ok(unit);
  }
}

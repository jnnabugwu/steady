import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_entry.dart';
import 'package:food_log_domain/src/food_log_repository.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'recent_foods.freezed.dart';

/// How many days back recent foods look: today and the 29 before it.
const int recentFoodsDays = 30;

/// The most recent foods the + sheet offers.
const int recentFoodsLimit = 8;

/// A food Steady wrote to Apple Health lately, to log again in one tap
/// (#237). Read back from Health ([ReadRecentFoods]), never stored: what
/// it holds is the latest entry of that name and amount.
@freezed
abstract class RecentFood with _$RecentFood {
  /// Creates a recent food.
  const factory RecentFood({
    /// The entry's name. Entries without one (added by hand with only
    /// calories) aren't recent foods: there'd be nothing to tell them apart.
    required String name,

    /// The latest entry's calories.
    required int kcal,

    /// When it was last eaten.
    required DateTime lastLoggedAt,

    /// The entry's amount, or `null`.
    String? amount,

    /// The latest entry's protein in grams, or `null`.
    double? proteinGrams,

    /// The latest entry's carbohydrates in grams, or `null`.
    double? carbsGrams,

    /// The latest entry's fat in grams, or `null`.
    double? fatGrams,

    /// Whether the latest entry's numbers came from an estimate.
    @Default(false) bool estimated,
  }) = _RecentFood;

  const RecentFood._();

  /// [foodMatchKey] of its name and amount.
  String get key => foodMatchKey(name, amount);

  /// One portion of it, as a draft to save to Health again.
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

/// A food's name and amount as compared for sameness: trimmed, lower case,
/// runs of spaces as one. "Oatmeal, 1 cup" and "oatmeal , 1  cup" match;
/// "Oatmeal, 2 × 1 cup" doesn't.
String foodMatchKey(String name, String? amount) {
  String norm(String? text) =>
      (text ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  return '${norm(name)}\u0000${norm(amount)}';
}

/// [entries] merged into recent foods, newest first: one per name and
/// amount ([foodMatchKey]), with the latest entry's numbers, leaving out
/// entries with no name. At most [limit].
List<RecentFood> recentFoodsOf(
  List<FoodEntry> entries, {
  int limit = recentFoodsLimit,
}) {
  final newestFirst = [...entries]
    ..sort((a, b) {
      final byTime = b.loggedAt.compareTo(a.loggedAt);
      return byTime != 0 ? byTime : b.entryId.compareTo(a.entryId);
    });
  final seen = <String>{};
  final recent = <RecentFood>[];
  for (final entry in newestFirst) {
    // A food logged as part of a saved meal shows as one recent meal
    // ([recentMealsOf]), never as its own ingredient.
    if (entry.mealTemplateId != null) continue;
    final name = entry.name?.trim();
    if (name == null || name.isEmpty) continue;
    if (!seen.add(foodMatchKey(name, entry.amount))) continue;
    recent.add(
      RecentFood(
        name: name,
        amount: entry.amount?.trim().isEmpty ?? true
            ? null
            : entry.amount!.trim(),
        kcal: entry.kcal,
        lastLoggedAt: entry.loggedAt,
        proteinGrams: entry.proteinGrams,
        carbsGrams: entry.carbsGrams,
        fatGrams: entry.fatGrams,
        estimated: entry.estimated,
      ),
    );
    if (recent.length == limit) break;
  }
  return recent;
}

/// A saved meal Steady wrote to Apple Health lately, to log again in one
/// tap (My meals, #369). Read back from Health, never stored: the entries
/// that share a `SteadyMealTemplateId`, as the latest logging left them.
/// It still shows when the meal's definition was deleted, from its name and
/// items, and logs those items again as a one-off.
@freezed
abstract class RecentMeal with _$RecentMeal {
  /// Creates a recent meal.
  const factory RecentMeal({
    /// The meal's id when it was logged (`Meal.id`, `SteadyMealTemplateId`).
    required String templateId,

    /// The meal's name when it was logged: a copy.
    required String name,

    /// When it was last eaten.
    required DateTime lastLoggedAt,

    /// The items of the latest logging, in the order they were saved.
    required List<FoodItemDraft> items,
  }) = _RecentMeal;

  const RecentMeal._();

  /// The items' calories added up.
  int get kcal => items.fold(0, (sum, item) => sum + item.kcal);
}

/// [entries] merged into recent meals, newest first: one per
/// `mealTemplateId`, from the latest logging's entries (the ones sharing its
/// `mealId`). Entries from no meal are left out. At most [limit].
List<RecentMeal> recentMealsOf(
  List<FoodEntry> entries, {
  int limit = recentFoodsLimit,
}) {
  final newestFirst = [...entries.where((e) => e.mealTemplateId != null)]
    ..sort((a, b) {
      final byTime = b.loggedAt.compareTo(a.loggedAt);
      return byTime != 0 ? byTime : b.entryId.compareTo(a.entryId);
    });
  final latestMealId = <String, String>{};
  for (final entry in newestFirst) {
    latestMealId.putIfAbsent(entry.mealTemplateId!, () => entry.mealId);
  }
  final recent = <RecentMeal>[];
  for (final template in latestMealId.keys) {
    // In the order the repository gave them (the order they were saved).
    final logging = [
      for (final e in entries)
        if (e.mealTemplateId == template && e.mealId == latestMealId[template])
          e,
    ];
    final first = logging.first;
    recent.add(
      RecentMeal(
        templateId: template,
        name: (first.mealName?.trim().isNotEmpty ?? false)
            ? first.mealName!.trim()
            : (first.name ?? ''),
        lastLoggedAt: [for (final e in logging) e.loggedAt].reduce(
          (a, b) => a.isAfter(b) ? a : b,
        ),
        items: [
          for (final e in logging)
            FoodItemDraft(
              name: e.name,
              amount: e.amount,
              kcal: e.kcal,
              proteinGrams: e.proteinGrams,
              carbsGrams: e.carbsGrams,
              fatGrams: e.fatGrams,
              estimated: e.estimated,
            ),
        ],
      ),
    );
  }
  recent.sort((a, b) => b.lastLoggedAt.compareTo(a.lastLoggedAt));
  return recent.length > limit ? recent.sublist(0, limit) : recent;
}

/// The recents reader (#237): the foods Steady wrote to Apple Health over
/// the last [recentFoodsDays] days, read back from Health (Steady's own
/// samples, by their metadata; [FoodLogRepository.entriesBetween]) and
/// merged by name and amount ([recentFoodsOf]). Stores nothing.
class ReadRecentFoods {
  /// Creates the reader over a food log.
  const ReadRecentFoods(this._log);

  final FoodLogRepository _log;

  /// The recent foods as of [now], newest first.
  ResultFuture<List<RecentFood>> call({required DateTime now}) async {
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    final first = DateTime(
      today.year,
      today.month,
      today.day - (recentFoodsDays - 1),
    );
    return switch (await _log.entriesBetween(first, today)) {
      Ok(:final value) => Ok(recentFoodsOf(value)),
      Err(:final failure) => Err(failure),
    };
  }
}

/// The recent meals reader (#369): like [ReadRecentFoods], over the same
/// window, merged by meal ([recentMealsOf]). Stores nothing.
class ReadRecentMeals {
  /// Creates the reader over a food log.
  const ReadRecentMeals(this._log);

  final FoodLogRepository _log;

  /// The recent meals as of [now], newest first.
  ResultFuture<List<RecentMeal>> call({required DateTime now}) async {
    final local = now.toLocal();
    final today = DateTime(local.year, local.month, local.day);
    final first = DateTime(
      today.year,
      today.month,
      today.day - (recentFoodsDays - 1),
    );
    return switch (await _log.entriesBetween(first, today)) {
      Ok(:final value) => Ok(recentMealsOf(value)),
      Err(:final failure) => Err(failure),
    };
  }
}

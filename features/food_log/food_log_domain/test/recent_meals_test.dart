import 'package:food_log_domain/food_log_domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  FoodEntry entry(
    String id,
    String mealId,
    String name,
    int kcal,
    DateTime at, {
    String? template,
    String? mealName,
  }) => FoodEntry(
    entryId: id,
    mealId: mealId,
    kcal: kcal,
    loggedAt: at,
    name: name,
    mealName: mealName,
    mealTemplateId: template,
  );

  final mon = DateTime(2026, 12, 14, 8);
  final tue = DateTime(2026, 12, 15, 8);

  test('meal entries are one recent meal, newest logging, items in order', () {
    final entries = [
      entry('1', 'm1', 'Rice', 200, mon, template: 't', mealName: 'Bowl'),
      entry('2', 'm1', 'Chicken', 300, mon, template: 't', mealName: 'Bowl'),
      entry('9', 'm2', 'Rice', 100, tue, template: 't', mealName: 'Bowl'),
      entry('8', 'm2', 'Chicken', 150, tue, template: 't', mealName: 'Bowl'),
    ];
    final meals = recentMealsOf(entries);
    expect(meals, hasLength(1));
    expect(meals.single.name, 'Bowl');
    expect(meals.single.lastLoggedAt, tue);
    expect([for (final i in meals.single.items) i.name], ['Rice', 'Chicken']);
    expect(meals.single.kcal, 250);
  });

  test("a meal's items never fill the recent foods", () {
    final entries = [
      entry('1', 'm1', 'Rice', 200, mon, template: 't', mealName: 'Bowl'),
      entry('2', 'm3', 'Banana', 105, tue),
    ];
    expect([for (final f in recentFoodsOf(entries)) f.name], ['Banana']);
    expect(recentMealsOf([entries.last]), isEmpty);
  });

  test('newest meal first, and at most the limit', () {
    final entries = [
      entry('1', 'a', 'X', 100, mon, template: 't1', mealName: 'One'),
      entry('2', 'b', 'Y', 100, tue, template: 't2', mealName: 'Two'),
    ];
    expect([for (final m in recentMealsOf(entries)) m.name], ['Two', 'One']);
    expect(recentMealsOf(entries, limit: 1), hasLength(1));
  });
}

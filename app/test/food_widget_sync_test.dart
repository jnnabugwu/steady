import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:health_sync_domain/health_sync_domain.dart';
import 'package:steady/food_widget_sync.dart';

void main() {
  final day = DateTime(2026, 3, 7, 15, 30);

  test('nothing for the day is null, so the widget is cleared', () {
    expect(foodWidgetTotalsFor(day, null, meals: 0), isNull);
    expect(
      foodWidgetTotalsFor(
        day,
        HealthDayTotals(date: DateTime(2026, 3, 7)),
        meals: 0,
      ),
      isNull,
    );
  });

  test("adds Steady's food to other apps' and every source's macros", () {
    final totals = foodWidgetTotalsFor(
      day,
      HealthDayTotals(
        date: DateTime(2026, 3, 7),
        caloriesEatenOther: 800,
        caloriesEatenSteady: 440,
        proteinGramsOther: 40,
        proteinGramsSteady: 22,
        carbsGramsSteady: 148,
      ),
      meals: 2,
    );
    expect(
      totals,
      FoodWidgetTotals(
        day: DateTime(2026, 3, 7),
        kcal: 1240,
        meals: 2,
        proteinGrams: 62,
        carbsGrams: 148,
      ),
    );
  });

  test('a meal with no calories read yet still shows the meal', () {
    final totals = foodWidgetTotalsFor(day, null, meals: 1);
    expect(totals?.kcal, 0);
    expect(totals?.meals, 1);
  });

  test('the day is local midnight, whatever time it was asked at', () {
    final totals = foodWidgetTotalsFor(
      day,
      HealthDayTotals(date: DateTime(2026, 3, 7), caloriesEatenOther: 100),
      meals: 0,
    );
    expect(totals?.day, DateTime(2026, 3, 7));
  });
}

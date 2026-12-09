import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

void main() {
  group('HealthDayTotals.isEmpty', () {
    test('is true only when every value is null', () {
      final day = DateTime(2026, 10, 23);
      expect(HealthDayTotals(date: day).isEmpty, isTrue);
      expect(HealthDayTotals(date: day, steps: 0).isEmpty, isFalse);
      expect(
        HealthDayTotals(date: day, caloriesBurnedActive: 1).isEmpty,
        isFalse,
      );
      expect(
        HealthDayTotals(date: day, caloriesBurnedBasal: 1).isEmpty,
        isFalse,
      );
      expect(HealthDayTotals(date: day, weightKg: 80).isEmpty, isFalse);
      expect(
        HealthDayTotals(date: day, caloriesEatenOther: 0).isEmpty,
        isFalse,
      );
      expect(
        HealthDayTotals(date: day, caloriesEatenSteady: 190).isEmpty,
        isFalse,
      );
      expect(HealthDayTotals(date: day, proteinGramsOther: 3).isEmpty, isFalse);
      expect(HealthDayTotals(date: day, fatGramsSteady: 0).isEmpty, isFalse);
    });
  });

  group('HealthDayTotals.hasActivity', () {
    test('is steps or energy, not weight', () {
      final day = DateTime(2026, 10, 23);
      expect(HealthDayTotals(date: day, weightKg: 80).hasActivity, isFalse);
      expect(HealthDayTotals(date: day, steps: 0).hasActivity, isTrue);
      expect(
        HealthDayTotals(date: day, caloriesBurnedBasal: 1).hasActivity,
        isTrue,
      );
      expect(
        HealthDayTotals(date: day, caloriesEatenOther: 1800).hasActivity,
        isFalse,
      );
    });
  });

  group('HealthDayTotals.hasMetricValue', () {
    test('is steps, energy or calories eaten, not weight', () {
      final day = DateTime(2026, 10, 23);
      expect(HealthDayTotals(date: day, weightKg: 80).hasMetricValue, isFalse);
      expect(HealthDayTotals(date: day, steps: 0).hasMetricValue, isTrue);
      expect(
        HealthDayTotals(date: day, caloriesEatenOther: 1800).hasMetricValue,
        isTrue,
      );
    });
  });

  group('HealthDayTotals.caloriesEatenWith (#199)', () {
    final day = DateTime(2026, 11, 26);

    test('Cal AI writes to Health, plus a snack in Steady: their sum', () {
      final totals = HealthDayTotals(
        date: day,
        caloriesEatenOther: 1800,
        caloriesEatenSteady: 200,
      );
      expect(totals.caloriesEatenWith(), 2000);
      // An import of the same day never adds to what Cal AI wrote to Health.
      expect(totals.caloriesEatenWith(imported: 1750), 2000);
    });

    test('a Cal AI PDF import, plus a snack in Steady: their sum', () {
      final totals = HealthDayTotals(date: day, caloriesEatenSteady: 200);
      // The old rule (#138) showed 200 here: the snack hid the import.
      expect(totals.caloriesEatenWith(imported: 1800), 2000);
    });

    test("just starting: three meals in Steady are the day's total", () {
      final totals = HealthDayTotals(date: day, caloriesEatenSteady: 1430);
      expect(totals.caloriesEatenWith(), 1430);
    });

    test("other apps' Health total wins over an import, as before", () {
      final totals = HealthDayTotals(date: day, caloriesEatenOther: 1650);
      expect(totals.caloriesEatenWith(imported: 1800), 1650);
    });

    test('nothing anywhere is null, not 0', () {
      expect(HealthDayTotals(date: day).caloriesEatenWith(), isNull);
      expect(HealthDayTotals(date: day).caloriesEatenWith(imported: 0), 0);
    });
  });

  group('HealthDayTotals source totals', () {
    final day = DateTime(2026, 11, 26);

    test("sum Steady's and other apps', null when neither has a value", () {
      final totals = HealthDayTotals(
        date: day,
        caloriesEatenOther: 1800,
        caloriesEatenSteady: 200,
        proteinGramsOther: 60,
        proteinGramsSteady: 12.5,
        carbsGramsSteady: 30,
      );
      expect(totals.caloriesEatenInHealth, 2000);
      expect(totals.proteinGrams, 72.5);
      expect(totals.carbsGrams, 30);
      expect(totals.fatGrams, isNull);
      expect(HealthDayTotals(date: day).caloriesEatenInHealth, isNull);
    });
  });
}

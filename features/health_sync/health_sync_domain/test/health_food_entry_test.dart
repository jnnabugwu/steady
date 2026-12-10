import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health_sync_domain/health_sync_domain.dart';

void main() {
  final now = DateTime(2026, 11, 26, 8, 30);

  HealthFoodEntry entry({
    String entryId = 'e1',
    String mealId = 'm1',
    int kcal = 190,
    DateTime? at,
    double? proteinGrams,
    double? carbsGrams,
    double? fatGrams,
  }) => HealthFoodEntry(
    entryId: entryId,
    mealId: mealId,
    kcal: kcal,
    at: at ?? DateTime(2026, 11, 26, 8, 10),
    name: 'Latte',
    amount: '12 oz',
    proteinGrams: proteinGrams,
    carbsGrams: carbsGrams,
    fatGrams: fatGrams,
  );

  ValidationFailure? validate(List<HealthFoodEntry> entries) =>
      validateHealthFoodEntries(entries, now: now);

  group('validateHealthFoodEntries', () {
    test('accepts a meal of valid items', () {
      expect(
        validate([
          entry(proteinGrams: 12, carbsGrams: 18, fatGrams: 7),
          entry(entryId: 'e2', kcal: 5000, fatGrams: 0),
        ]),
        isNull,
      );
    });

    test('rejects an empty save', () {
      expect(validate([]), isA<ValidationFailure>());
    });

    test('kcal must be 1 to 5,000', () {
      expect(validate([entry(kcal: 0)]), isA<ValidationFailure>());
      expect(validate([entry(kcal: 1)]), isNull);
      expect(validate([entry(kcal: 5000)]), isNull);
      expect(validate([entry(kcal: 5001)]), isA<ValidationFailure>());
      expect(validate([entry(kcal: -190)]), isA<ValidationFailure>());
    });

    test('grams must be 0 to 1,000 and finite', () {
      expect(validate([entry(proteinGrams: 0)]), isNull);
      expect(validate([entry(carbsGrams: 1000)]), isNull);
      expect(validate([entry(fatGrams: 1000.5)]), isA<ValidationFailure>());
      expect(validate([entry(proteinGrams: -1)]), isA<ValidationFailure>());
      expect(
        validate([entry(carbsGrams: double.nan)]),
        isA<ValidationFailure>(),
      );
      expect(
        validate([entry(fatGrams: double.infinity)]),
        isA<ValidationFailure>(),
      );
    });

    test('the time is from the start of yesterday to now', () {
      expect(validate([entry(at: DateTime(2026, 11, 25))]), isNull);
      expect(validate([entry(at: now)]), isNull);
      expect(
        validate([entry(at: DateTime(2026, 11, 24, 23, 59))]),
        isA<ValidationFailure>(),
      );
      expect(
        validate([entry(at: now.add(const Duration(minutes: 1)))]),
        isA<ValidationFailure>(),
      );
    });

    test('ids must be present and unique within a save', () {
      expect(validate([entry(entryId: ' ')]), isA<ValidationFailure>());
      expect(validate([entry(mealId: '')]), isA<ValidationFailure>());
      expect(validate([entry(), entry()]), isA<ValidationFailure>());
    });

    test('one bad item rejects the whole meal', () {
      expect(
        validate([entry(), entry(entryId: 'e2', kcal: 9000)]),
        isA<ValidationFailure>(),
      );
    });
  });
}

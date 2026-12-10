import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  group('NutritionLabel', () {
    test('nothing read is empty, and names nothing it read', () {
      const label = NutritionLabel();
      expect(label.isEmpty, isTrue);
      expect(label.unread, NutritionLabelField.values);
    });

    test('names what it couldn’t read, in the panel’s order', () {
      const label = NutritionLabel(kcal: 140, proteinGrams: 3);
      expect(label.isEmpty, isFalse);
      expect(label.unread, [
        NutritionLabelField.fat,
        NutritionLabelField.carbs,
      ]);
    });

    test('a serving size alone is something read', () {
      expect(const NutritionLabel(servingSize: '1 cup').isEmpty, isFalse);
    });
  });

  group('foodForServings', () {
    const perServing = FoodItemDraft(
      name: 'Granola bar',
      kcal: 190,
      proteinGrams: 4,
      carbsGrams: 29,
      fatGrams: 6.5,
    );

    test('multiplies each number, rounding calories whole and grams to a '
        'tenth', () {
      final item = foodForServings(
        perServing,
        servings: 1.5,
        servingSize: '1 bar (42g)',
      );
      expect(item.kcal, 285);
      expect(item.proteinGrams, 6);
      expect(item.carbsGrams, 43.5);
      expect(item.fatGrams, 9.8);
      expect(item.name, 'Granola bar');
      expect(item.amount, '1½ × 1 bar (42g)');
      expect(item.estimated, isFalse);
    });

    test('a number never read stays empty', () {
      final item = foodForServings(
        const FoodItemDraft(kcal: 100, proteinGrams: 2),
        servings: 2,
      );
      expect(item.kcal, 200);
      expect(item.proteinGrams, 4);
      expect(item.carbsGrams, isNull);
      expect(item.fatGrams, isNull);
    });

    test('says servings when the size is unknown', () {
      expect(foodForServings(perServing, servings: 1).amount, '1 serving');
      expect(foodForServings(perServing, servings: 2).amount, '2 servings');
      expect(
        foodForServings(perServing, servings: 2, servingSize: '  ').amount,
        '2 servings',
      );
    });

    test('is never marked as an estimate', () {
      expect(
        foodForServings(
          perServing.copyWith(estimated: true),
          servings: 1,
        ).estimated,
        isFalse,
      );
    });
  });

  test('formatServings writes quarters as fractions', () {
    expect(formatServings(1), '1');
    expect(formatServings(0.5), '½');
    expect(formatServings(0.25), '¼');
    expect(formatServings(2.75), '2¾');
    expect(formatServings(1.5), '1½');
    expect(formatServings(8), '8');
    expect(formatServings(2.3), '2.3');
  });
}

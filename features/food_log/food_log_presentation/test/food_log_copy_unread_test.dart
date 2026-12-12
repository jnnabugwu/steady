import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/food_log_presentation.dart';

void main() {
  test('unreadFields offers blank only for protein, carbs and fat', () {
    expect(
      FoodLogCopy.unreadFields(const [NutritionLabelField.calories]),
      'Couldn’t read the calories. Type it from the label.',
    );
    expect(
      FoodLogCopy.unreadFields(const [NutritionLabelField.fat]),
      'Couldn’t read the fat. Type it from the label, or leave it blank.',
    );
    expect(
      FoodLogCopy.unreadFields(const [
        NutritionLabelField.calories,
        NutritionLabelField.fat,
        NutritionLabelField.carbs,
      ]),
      'Couldn’t read the calories, fat and carbs. Type them from the label. '
      'The fat and carbs can be left blank.',
    );
  });

  test('wholeProduct keeps a tenth: the size that’s saved', () {
    expect(FoodLogCopy.wholeProduct(56.7, 'g'), 'Whole package (56.7 g)');
    expect(FoodLogCopy.wholeProduct(1500, 'mL'), 'Whole package (1,500 mL)');
  });
}

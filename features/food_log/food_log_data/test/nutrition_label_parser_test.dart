import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// Lines as Vision returns them for a panel photographed square-on. The
/// real photos are in `nutrition_label_eval_test.dart`.
void main() {
  group('parseNutritionLabelLines', () {
    test('reads the 2016 US panel', () {
      final label = parseNutritionLabelLines([
        'Nutrition Facts',
        '8 servings per container',
        'Serving size 2/3 cup (55g)',
        'Amount per serving',
        'Calories 230',
        '% Daily Value*',
        'Total Fat 8g 10%',
        'Saturated Fat 1g 5%',
        'Trans Fat 0g',
        'Cholesterol 0mg 0%',
        'Sodium 160mg 7%',
        'Total Carbohydrate 37g 13%',
        'Dietary Fiber 4g 14%',
        'Total Sugars 12g',
        'Includes 10g Added Sugars 20%',
        'Protein 3g',
        'Vitamin D 2mcg 10%',
        '* The % Daily Value (DV) tells you how much a nutrient in a serving',
        'of food contributes to a daily diet. 2,000 calories a day is used for',
      ]);
      expect(
        label,
        const NutritionLabel(
          kcal: 230,
          fatGrams: 8,
          carbsGrams: 37,
          proteinGrams: 3,
          servingSize: '2/3 cup (55g)',
          servingsPerContainer: 8,
        ),
      );
    });

    test('reads the older panel, and never its footer table', () {
      final label = parseNutritionLabelLines([
        'Nutrition Facts',
        'Serving Size 1 cup (228g)',
        'Servings Per Container about 2',
        'Amount Per Serving',
        'Calories 250 Calories from Fat 110',
        'Total Fat 12g 18%',
        'Saturated Fat 3g 15%',
        'Sodium 470mg 20%',
        'Total Carbohydrate 31g 10%',
        'Protein 5g',
        'Calories: 2,000 2,500',
        'Total Fat Less than 65g 80g',
        'Total Carbohydrate 300g 375g',
        'Calories per gram: Fat 9 • Carbohydrate 4 • Protein 4',
      ]);
      expect(label.kcal, 250);
      expect(label.fatGrams, 12);
      expect(label.carbsGrams, 31);
      expect(label.proteinGrams, 5);
      expect(label.servingSize, '1 cup (228g)');
      expect(label.servingsPerContainer, 2);
    });

    test('a value missing from the panel’s main part stays empty, even when '
        'the footer table has one', () {
      final label = parseNutritionLabelLines([
        'Calories 250',
        'Calories: 2,000 2,500',
        'Total Fat Less than 65g 80g',
        'Total Carbohydrate 300g 375g',
      ]);
      expect(label.kcal, 250);
      expect(label.fatGrams, isNull);
      expect(label.carbsGrams, isNull);
    });

    test('fixes Vision’s usual slips in numbers', () {
      final label = parseNutritionLabelLines([
        'Calories 11O',
        'Total Fat Og 0%',
        'Total Carb. l2g 4%',
        'Protein 1,5 g',
      ]);
      expect(label.kcal, 110);
      expect(label.fatGrams, 0);
      expect(label.carbsGrams, 12);
      expect(label.proteinGrams, 1.5);
    });

    test('keeps the "o" of "oz" in a serving size', () {
      expect(
        parseNutritionLabelLines(['Serving size 1oz (28g)']).servingSize,
        '1oz (28g)',
      );
      expect(
        parseNutritionLabelLines(['Serving size 1 oz (28g)']).servingSize,
        '1 oz (28g)',
      );
    });

    test('leaves empty what it can’t read for sure: never a guess', () {
      final label = parseNutritionLabelLines([
        'Calories',
        'Total Fat 89 10%', // the g read as a 9: 8g or 89g?
        'Total Carbohydrate 2000g', // over Apple Health's 1,000 g
        'Protein <1g',
        'Serving size',
      ]);
      expect(label.kcal, isNull);
      expect(label.fatGrams, isNull);
      expect(label.carbsGrams, isNull);
      expect(label.proteinGrams, isNull);
      expect(label.servingSize, isNull);
    });

    test('takes the big calories number from the line under it', () {
      final label = parseNutritionLabelLines([
        'Amount per serving',
        'Calories',
        '140',
        'Total Fat 7g',
      ]);
      expect(label.kcal, 140);
      expect(label.fatGrams, 7);
    });

    test('takes the first column of a two-column panel', () {
      final label = parseNutritionLabelLines([
        'Calories 140 280',
        'Total Fat 7g 9% 14g 18%',
        'Total Carb. 19g 7% 38g 14%',
        'Protein 3g 6g',
      ]);
      expect(label.kcal, 140);
      expect(label.fatGrams, 7);
      expect(label.carbsGrams, 19);
      expect(label.proteinGrams, 3);
    });

    test('reads a serving size on the line below, and splits one that runs '
        'into the servings', () {
      expect(
        parseNutritionLabelLines(['Serving size', '1 bar (40g)']).servingSize,
        '1 bar (40g)',
      );
      final label = parseNutritionLabelLines([
        'Serving Size 2 tbsp (32g) Servings Per Container about 15',
      ]);
      expect(label.servingSize, '2 tbsp (32g)');
      expect(label.servingsPerContainer, 15);
    });

    test('doesn’t read saturated or trans fat as total fat', () {
      final label = parseNutritionLabelLines([
        'Saturated Fat 3g',
        'Trans Fat 0g',
        'Fat 9g',
      ]);
      expect(label.fatGrams, 9);
    });

    test('finds nothing in text that isn’t a panel', () {
      expect(
        parseNutritionLabelLines([
          'INGREDIENTS: WHOLE GRAIN OATS, SUGAR',
          'CONTAINS: WHEAT',
        ]).isEmpty,
        isTrue,
      );
    });
  });

  group('labelLines', () {
    RecognizedText piece(String text, double x, double y, {double h = 0.03}) =>
        RecognizedText(text, x: x, y: y, width: 0.3, height: h);

    test('joins pieces on one line, left to right, top to bottom', () {
      final lines = labelLines([
        piece('10%', 0.75, 0.301),
        piece('Total Fat 8g', 0.05, 0.30),
        // The big number is taller, but on the same line.
        piece('230', 0.7, 0.19, h: 0.06),
        piece('Calories', 0.05, 0.205),
        piece('Protein 3g', 0.05, 0.50),
      ]);
      expect(lines, ['Calories 230', 'Total Fat 8g 10%', 'Protein 3g']);
    });

    test('keeps lines apart that only touch', () {
      final lines = labelLines([
        piece('Total Fat 8g', 0.05, 0.30),
        piece('Saturated Fat 1g', 0.05, 0.325),
      ]);
      expect(lines, hasLength(2));
    });

    test('parseNutritionLabel reads the joined lines', () {
      final label = parseNutritionLabel([
        piece('Calories', 0.05, 0.205),
        piece('230', 0.7, 0.19, h: 0.06),
      ]);
      expect(label.kcal, 230);
    });
  });

  test('RecognizedText.fromWire drops malformed pieces', () {
    expect(
      RecognizedText.fromWire({'text': 'a', 'x': 0, 'y': 0, 'w': 1, 'h': 1}),
      isNotNull,
    );
    expect(RecognizedText.fromWire({'text': 'a', 'x': 0}), isNull);
    expect(RecognizedText.fromWire('a'), isNull);
    expect(
      RecognizedText.fromWire({
        'text': 'a',
        'x': double.nan,
        'y': 0,
        'w': 1,
        'h': 1,
      }),
      isNull,
    );
  });
}

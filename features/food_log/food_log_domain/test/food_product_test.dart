import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_domain/food_log_domain.dart';

void main() {
  group('normalizeBarcode', () {
    test('keeps a valid EAN-13', () {
      expect(normalizeBarcode('0009800895250'), '0009800895250');
      expect(normalizeBarcode(' 4006381333931 '), '4006381333931');
    });

    test('turns a UPC-A into its 13-digit form', () {
      expect(normalizeBarcode('009800895250'), '0009800895250');
    });

    test('expands UPC-E to UPC-A', () {
      // The standard example: UPC-E 04252614 is UPC-A 042100005264.
      expect(normalizeBarcode('04252614', upcE: true), '0042100005264');
      expect(normalizeBarcode('425261', upcE: true), '0042100005264');
      // Last digit 3, 4 and 5–9.
      expect(normalizeBarcode('01234531', upcE: true), '0012300000451');
      expect(normalizeBarcode('01234543', upcE: true), '0012340000053');
      expect(normalizeBarcode('01234565', upcE: true), '0012345000065');
    });

    test('refuses a bad check digit, a wrong length or letters', () {
      expect(normalizeBarcode('0009800895251'), isNull);
      expect(normalizeBarcode('04252615', upcE: true), isNull);
      expect(normalizeBarcode('24252614', upcE: true), isNull);
      expect(normalizeBarcode('12345'), isNull);
      expect(normalizeBarcode('00098008952x0'), isNull);
      expect(normalizeBarcode(''), isNull);
    });
  });

  group('FoodProduct', () {
    const nutella = FoodProduct(
      code: '0009800895250',
      name: 'Hazelnut Spread With Cocoa',
      brand: 'Nutella',
      perServing: ProductNutrients(
        kcal: 200,
        proteinGrams: 2,
        carbsGrams: 22,
        fatGrams: 11,
      ),
      per100: ProductNutrients(
        kcal: 540.5,
        proteinGrams: 5.4,
        carbsGrams: 59.5,
        fatGrams: 29.7,
      ),
      servingSize: '2 tbsp (37 g)',
      servingQuantity: 37,
      packageQuantity: 370,
    );

    test('is named with its brand, once', () {
      expect(nutella.displayName, 'Nutella Hazelnut Spread With Cocoa');
      expect(
        const FoodProduct(
          code: '1',
          name: 'Ritz Crackers',
          brand: 'Ritz',
        ).displayName,
        'Ritz Crackers',
      );
      expect(const FoodProduct(code: '1', brand: 'Ritz').displayName, 'Ritz');
      expect(const FoodProduct(code: '1', name: ' ').displayName, isNull);
    });

    test('a serving is as recorded, else worked out from per 100 g', () {
      expect(nutella.serving!.kcal, 200);
      const per100Only = FoodProduct(
        code: '1',
        per100: ProductNutrients(kcal: 500, fatGrams: 28),
        servingQuantity: 30,
      );
      expect(per100Only.serving!.kcal, 150);
      expect(per100Only.serving!.fatGrams, closeTo(8.4, 1e-9));
      expect(per100Only.serving!.proteinGrams, isNull);
      expect(per100Only.basis, ProductAmountBasis.servings);
    });

    test('by weight when only per 100 g is known; none without calories', () {
      const ritz = FoodProduct(
        code: '0044000063382',
        per100: ProductNutrients(kcal: 500, carbsGrams: 62.5),
      );
      expect(ritz.serving, isNull);
      expect(ritz.basis, ProductAmountBasis.weight);
      expect(ritz.hasValues, isTrue);

      const noCalories = FoodProduct(
        code: '1',
        perServing: ProductNutrients(proteinGrams: 4),
        per100: ProductNutrients(fatGrams: 1),
        servingQuantity: 56,
      );
      expect(noCalories.basis, ProductAmountBasis.none);
      expect(noCalories.hasValues, isFalse);
    });

    test('the package from per 100 g, else from servings', () {
      expect(nutella.package!.kcal, closeTo(1999.85, 1e-6));
      expect(nutella.servingsPerPackage, 10);
      const servingsOnly = FoodProduct(
        code: '1',
        perServing: ProductNutrients(kcal: 120),
        servingQuantity: 40,
        packageQuantity: 400,
      );
      expect(servingsOnly.package!.kcal, 1200);
      expect(const FoodProduct(code: '1').package, isNull);
    });
  });

  group('productFood', () {
    const product = FoodProduct(
      code: '0009800895250',
      name: 'Hazelnut Spread With Cocoa',
      brand: 'Nutella',
      perServing: ProductNutrients(kcal: 200, carbsGrams: 22, fatGrams: 11),
      per100: ProductNutrients(
        kcal: 540.54,
        carbsGrams: 59.46,
        fatGrams: 29.73,
      ),
      servingSize: '2 tbsp (37 g)',
      servingQuantity: 37,
      packageQuantity: 400,
    );

    test('servings: rounded, named, with the serving size', () {
      final food = productFood(product, const FoodAmount.servings(1.5))!;
      expect(food.kcal, 300);
      expect(food.carbsGrams, 33);
      expect(food.fatGrams, 16.5);
      expect(food.proteinGrams, isNull);
      expect(food.name, 'Nutella Hazelnut Spread With Cocoa');
      expect(food.amount, '1½ × 2 tbsp (37 g)');
      expect(food.estimated, isFalse);
    });

    test('weight: from per 100 g', () {
      final food = productFood(product, const FoodAmount.weight(50))!;
      expect(food.kcal, 270);
      expect(food.carbsGrams, 29.7);
      expect(food.amount, '50 g');
    });

    test('the whole package, in mL for a liquid', () {
      final food = productFood(product, const FoodAmount.package())!;
      expect(food.kcal, 2162);
      expect(food.amount, '1 package (400 g)');
      const drink = FoodProduct(
        code: '1',
        per100: ProductNutrients(kcal: 20.8),
        packageQuantity: 591,
        liquid: true,
      );
      expect(
        productFood(drink, const FoodAmount.package())!.amount,
        '1 package (591 mL)',
      );
      expect(
        productFood(drink, const FoodAmount.weight(250))!.amount,
        '250 mL',
      );
    });

    test('null when the amount has no calories, or is out of range', () {
      const ritz = FoodProduct(code: '1', per100: ProductNutrients(kcal: 500));
      expect(productFood(ritz, const FoodAmount.servings(1)), isNull);
      expect(productFood(ritz, const FoodAmount.package()), isNull);
      expect(productFood(ritz, const FoodAmount.weight(0.5)), isNull);
      expect(productFood(ritz, const FoodAmount.weight(5001)), isNull);
      expect(productFood(product, const FoodAmount.servings(0.2)), isNull);
      expect(productFood(product, const FoodAmount.servings(51)), isNull);
    });
  });

  test('productHasSavableAmount: some amount reaches 1 cal', () {
    const zero = FoodProduct(
      code: '1',
      perServing: ProductNutrients(kcal: 0),
      per100: ProductNutrients(kcal: 0),
      servingQuantity: 355,
    );
    expect(zero.hasValues, isTrue);
    expect(productHasSavableAmount(zero), isFalse);
    expect(
      productHasSavableAmount(
        const FoodProduct(code: '1', per100: ProductNutrients(kcal: 0.5)),
      ),
      isTrue,
    );
    expect(
      productHasSavableAmount(
        const FoodProduct(code: '1', perServing: ProductNutrients(kcal: 5)),
      ),
      isTrue,
    );
    expect(productHasSavableAmount(const FoodProduct(code: '1')), isFalse);
  });
}

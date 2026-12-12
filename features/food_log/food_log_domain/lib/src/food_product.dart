import 'package:food_log_domain/src/food_entry.dart';
import 'package:food_log_domain/src/nutrition_label.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'food_product.freezed.dart';

/// Calories, protein, carbs and fat for one amount of a product, as Open
/// Food Facts has them (#238). Each is `null` where it isn't recorded:
/// nothing is ever filled in for it.
@freezed
abstract class ProductNutrients with _$ProductNutrients {
  /// Creates the values.
  const factory ProductNutrients({
    /// Calories, or `null`.
    double? kcal,

    /// Protein in grams, or `null`.
    double? proteinGrams,

    /// Total carbohydrate in grams, or `null`.
    double? carbsGrams,

    /// Total fat in grams, or `null`.
    double? fatGrams,
  }) = _ProductNutrients;

  const ProductNutrients._();

  /// Each value times [factor]; a `null` stays `null`.
  ProductNutrients times(double factor) => ProductNutrients(
    kcal: kcal == null ? null : kcal! * factor,
    proteinGrams: proteinGrams == null ? null : proteinGrams! * factor,
    carbsGrams: carbsGrams == null ? null : carbsGrams! * factor,
    fatGrams: fatGrams == null ? null : fatGrams! * factor,
  );
}

/// A packaged food found by its barcode in Open Food Facts (#238).
///
/// [perServing] and [per100] are what Open Food Facts contributors
/// recorded; either can be missing, or have gaps. Amounts are in grams, or
/// millilitres where [liquid].
@freezed
abstract class FoodProduct with _$FoodProduct {
  /// Creates the product.
  const factory FoodProduct({
    /// The barcode, as looked up (13 digits for EAN-13 and UPC-A).
    required String code,

    /// Its name ("Hazelnut Spread With Cocoa"), or `null`.
    String? name,

    /// Its brand ("Nutella"), or `null`.
    String? brand,

    /// The values for one serving, as recorded, or `null`.
    ProductNutrients? perServing,

    /// The values for 100 g (100 mL where [liquid]), or `null`.
    ProductNutrients? per100,

    /// The serving size as recorded ("2 tbsp (37 g)"), or `null`.
    String? servingSize,

    /// One serving's weight in grams (mL where [liquid]), or `null`.
    double? servingQuantity,

    /// The package's weight in grams (mL where [liquid]), or `null`.
    double? packageQuantity,

    /// Whether amounts are in millilitres rather than grams.
    @Default(false) bool liquid,
  }) = _FoodProduct;

  const FoodProduct._();

  /// The name to log it under: "Nutella Hazelnut Spread With Cocoa", the
  /// brand alone or the name alone, or `null` for neither.
  String? get displayName {
    final name = this.name?.trim();
    final brand = this.brand?.trim();
    if (name == null || name.isEmpty) {
      return brand == null || brand.isEmpty ? null : brand;
    }
    if (brand == null ||
        brand.isEmpty ||
        name.toLowerCase().contains(brand.toLowerCase())) {
      return name;
    }
    return '$brand $name';
  }

  /// One serving's values: as recorded per serving when that has calories,
  /// else worked out from [per100] and [servingQuantity]. `null` when
  /// neither gives calories.
  ProductNutrients? get serving {
    if (perServing case final recorded? when recorded.kcal != null) {
      return recorded;
    }
    final quantity = servingQuantity;
    if (per100 case final per100? when per100.kcal != null) {
      if (quantity != null && quantity > 0) return per100.times(quantity / 100);
    }
    return null;
  }

  /// How the person says how much: by servings when a serving's values are
  /// known, else by weight when [per100] has calories.
  ProductAmountBasis get basis {
    if (serving != null) return ProductAmountBasis.servings;
    if (per100?.kcal != null) return ProductAmountBasis.weight;
    return ProductAmountBasis.none;
  }

  /// Whether there's anything to log: no calories means no.
  bool get hasValues => basis != ProductAmountBasis.none;

  /// The whole package's values, or `null` when its size, or the values to
  /// scale, aren't known. From [per100] where it has calories (the most
  /// direct), else from a serving and the servings in the package.
  ProductNutrients? get package {
    final quantity = packageQuantity;
    if (quantity == null || quantity <= 0) return null;
    if (per100 case final per100? when per100.kcal != null) {
      return per100.times(quantity / 100);
    }
    final perServing = serving;
    final servingQuantity = this.servingQuantity;
    if (perServing == null || servingQuantity == null || servingQuantity <= 0) {
      return null;
    }
    return perServing.times(quantity / servingQuantity);
  }

  /// How many servings the package holds, or `null`.
  double? get servingsPerPackage {
    final quantity = packageQuantity;
    final serving = servingQuantity;
    if (quantity == null || serving == null || quantity <= 0 || serving <= 0) {
      return null;
    }
    return quantity / serving;
  }

  /// The unit amounts are in: "g" or "mL".
  String get unit => liquid ? 'mL' : 'g';
}

/// Whether some amount of [product] can be saved to Apple Health: it has
/// calories, and the most the amount step takes comes to at least
/// [foodItemMinKcal]. A product recorded at 0 calories can't be, so it's
/// offered the other ways to log it instead of an amount step that can't
/// go on.
bool productHasSavableAmount(FoodProduct product) {
  final most = switch (product.basis) {
    ProductAmountBasis.servings => const FoodAmount.servings(maxFoodServings),
    ProductAmountBasis.weight => const FoodAmount.weight(maxProductQuantity),
    ProductAmountBasis.none => null,
  };
  if (most == null) return false;
  final food = productFood(product, most);
  return food != null && food.kcal >= foodItemMinKcal;
}

/// How the amount of a [FoodProduct] is given.
enum ProductAmountBasis {
  /// A number of servings (a serving's values are known).
  servings,

  /// A weight in grams or mL (only per-100 values are known).
  weight,

  /// Neither: no calories recorded.
  none,
}

/// How much of a product the person ate (#238).
@freezed
sealed class FoodAmount with _$FoodAmount {
  /// [servings] servings, [minFoodServings] to [maxFoodServings].
  const factory FoodAmount.servings(double servings) = FoodAmountServings;

  /// [quantity] grams (mL for a liquid), [minProductQuantity] to
  /// [maxProductQuantity].
  const factory FoodAmount.weight(double quantity) = FoodAmountWeight;

  /// The whole package.
  const factory FoodAmount.package() = FoodAmountPackage;
}

/// The least weight the amount step takes, in grams or mL.
const double minProductQuantity = 1;

/// The most weight the amount step takes, in grams or mL.
const double maxProductQuantity = 5000;

/// What's saved when the person ate [amount] of [product], or `null` when
/// that amount can't be worked out from what's recorded (no calories for
/// it, or out of range). Calories round to a whole number and grams to a
/// tenth; a value that isn't recorded stays `null`. Named
/// [FoodProduct.displayName], with the amount: "1½ × 2 tbsp (37 g)",
/// "150 g", or "1 package (400 g)".
FoodItemDraft? productFood(FoodProduct product, FoodAmount amount) {
  final (values, text) = switch (amount) {
    FoodAmountServings(:final servings)
        when servings >= minFoodServings && servings <= maxFoodServings =>
      (
        product.serving?.times(servings),
        _servingsText(servings, product.servingSize),
      ),
    FoodAmountWeight(:final quantity)
        when quantity >= minProductQuantity && quantity <= maxProductQuantity =>
      (
        product.per100?.times(quantity / 100),
        '${_quantity(quantity)} ${product.unit}',
      ),
    FoodAmountPackage() => (
      product.package,
      '1 package (${_quantity(product.packageQuantity ?? 0)} ${product.unit})',
    ),
    _ => (null, ''),
  };
  final kcal = values?.kcal;
  if (values == null || kcal == null) return null;
  double? tenth(double? grams) =>
      grams == null ? null : (grams * 10).round() / 10;
  return FoodItemDraft(
    kcal: kcal.round(),
    name: product.displayName,
    amount: text,
    proteinGrams: tenth(values.proteinGrams),
    carbsGrams: tenth(values.carbsGrams),
    fatGrams: tenth(values.fatGrams),
  );
}

String _servingsText(double servings, String? servingSize) {
  final size = servingSize?.trim();
  final count = formatServings(servings);
  return size == null || size.isEmpty
      ? '$count ${servings == 1 ? 'serving' : 'servings'}'
      : '$count × $size';
}

String _quantity(double quantity) => quantity == quantity.roundToDouble()
    ? quantity.round().toString()
    : quantity.toStringAsFixed(1);

/// The barcode to look up for a scanned [payload], or `null` when it isn't
/// a valid EAN-13, UPC-A or UPC-E code (wrong length, or a bad check
/// digit). [upcE] says the scanner read it as UPC-E, which is expanded to
/// its UPC-A form. UPC-A comes back as 13 digits, with a leading 0, the
/// form Open Food Facts keeps it under.
String? normalizeBarcode(String payload, {bool upcE = false}) {
  final digits = payload.trim();
  if (!RegExp(r'^\d+$').hasMatch(digits)) return null;
  final String gtin;
  if (upcE) {
    final expanded = _expandUpcE(digits);
    if (expanded == null) return null;
    gtin = '0$expanded';
  } else if (digits.length == 12) {
    gtin = '0$digits';
  } else if (digits.length == 13) {
    gtin = digits;
  } else {
    return null;
  }
  return _checkDigitOk(gtin) ? gtin : null;
}

/// UPC-E as UPC-A's 12 digits: 8 digits (number system 0 or 1, six
/// digits, check digit), or the six alone (number system 0; the check digit
/// is worked out). `null` for anything else.
String? _expandUpcE(String digits) {
  final (system, d, check) = switch (digits.length) {
    8 => (digits[0], digits.substring(1, 7), digits[7]),
    6 => ('0', digits, null),
    _ => (null, '', null),
  };
  if (system != '0' && system != '1') return null;
  final body = switch (d[5]) {
    '0' || '1' || '2' => '${d.substring(0, 2)}${d[5]}0000${d.substring(2, 5)}',
    '3' => '${d.substring(0, 3)}00000${d.substring(3, 5)}',
    '4' => '${d.substring(0, 4)}00000${d[4]}',
    _ => '${d.substring(0, 5)}0000${d[5]}',
  };
  final upcA = '$system$body';
  return '$upcA${check ?? _checkDigit(upcA)}';
}

/// The GTIN check digit for [digits] (everything but the check digit).
int _checkDigit(String digits) {
  var sum = 0;
  for (var i = 0; i < digits.length; i++) {
    final digit = digits.codeUnitAt(digits.length - 1 - i) - 0x30;
    sum += i.isEven ? digit * 3 : digit;
  }
  return (10 - sum % 10) % 10;
}

bool _checkDigitOk(String gtin) =>
    _checkDigit(gtin.substring(0, gtin.length - 1)) ==
    gtin.codeUnitAt(gtin.length - 1) - 0x30;

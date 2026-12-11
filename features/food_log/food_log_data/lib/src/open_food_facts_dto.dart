import 'package:food_log_domain/food_log_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'open_food_facts_dto.freezed.dart';
part 'open_food_facts_dto.g.dart';

/// Open Food Facts' reply to `GET /api/v2/product/<code>` (#238):
/// `{"code", "status": 1 | 0, "status_verbose", "product": {...}}`. Read
/// only: nothing is ever sent in this shape.
@Freezed(toJson: false)
abstract class OpenFoodFactsReplyDto with _$OpenFoodFactsReplyDto {
  /// Creates the DTO.
  const factory OpenFoodFactsReplyDto({
    /// 1 when the product was found, 0 when it wasn't.
    @JsonKey(fromJson: lenientNumber) double? status,

    /// The product, when found.
    OpenFoodFactsProductDto? product,
  }) = _OpenFoodFactsReplyDto;

  /// Reads the reply. Throws (a `TypeError`) for a field of the wrong type.
  factory OpenFoodFactsReplyDto.fromJson(Map<String, dynamic> json) =>
      _$OpenFoodFactsReplyDtoFromJson(json);
}

/// The product's fields Steady asks for
/// ([OpenFoodFactsProductDto.requestedFields]), read loosely: Open Food
/// Facts sends numbers as numbers or as strings, and any field can be
/// missing. [toDomain] decides what's usable.
@Freezed(toJson: false)
abstract class OpenFoodFactsProductDto with _$OpenFoodFactsProductDto {
  /// Creates the DTO.
  const factory OpenFoodFactsProductDto({
    @JsonKey(name: 'product_name') String? productName,
    @JsonKey(name: 'product_name_en') String? productNameEn,
    String? brands,
    @Default(<String, dynamic>{}) Map<String, dynamic> nutriments,
    @JsonKey(name: 'serving_size') String? servingSize,
    @JsonKey(name: 'serving_quantity', fromJson: lenientNumber)
    double? servingQuantity,
    @JsonKey(name: 'serving_quantity_unit') String? servingQuantityUnit,
    @JsonKey(name: 'product_quantity', fromJson: lenientNumber)
    double? productQuantity,
    @JsonKey(name: 'product_quantity_unit') String? productQuantityUnit,
  }) = _OpenFoodFactsProductDto;

  const OpenFoodFactsProductDto._();

  /// Reads the product. Throws (a `TypeError`) for a field of the wrong
  /// type.
  factory OpenFoodFactsProductDto.fromJson(Map<String, dynamic> json) =>
      _$OpenFoodFactsProductDtoFromJson(json);

  /// The fields asked for: only what the amount step and the review need.
  static const requestedFields = [
    'code',
    'product_name',
    'product_name_en',
    'brands',
    'nutriments',
    'serving_size',
    'serving_quantity',
    'serving_quantity_unit',
    'product_quantity',
    'product_quantity_unit',
  ];

  /// The product as the amount step gets it, looked up as [code]:
  ///
  /// - **Name:** `product_name`, else `product_name_en`; the first of
  ///   `brands`.
  /// - **Values:** `energy-kcal`, `proteins`, `carbohydrates` (else
  ///   `carbohydrates-total`, the US label's Total Carbohydrate) and `fat`,
  ///   `_serving` and `_100g`. Never the `_prepared` ones (made up with
  ///   milk, water…): those aren't what's in the package. A value that's
  ///   missing, negative or not a number is left out, never filled in.
  /// - **Amounts:** in grams, or mL when a unit says `ml`; a quantity in
  ///   any other unit is left out. When the serving's unit and the
  ///   package's differ (one g, one mL), the package's is left out, since
  ///   the two can't be compared.
  FoodProduct toDomain(String code) {
    final servingUnit = _unit(servingQuantityUnit);
    final packageUnit = _unit(productQuantityUnit);
    var serving = servingUnit == null ? null : _positive(servingQuantity);
    var package = packageUnit == null ? null : _positive(productQuantity);
    if (serving != null && package != null && servingUnit != packageUnit) {
      package = null;
    }
    if (serving != null && serving > maxProductQuantity) serving = null;
    final liquid =
        (serving != null && servingUnit == _Unit.ml) ||
        (package != null && packageUnit == _Unit.ml);
    return FoodProduct(
      code: code,
      name: _text(productName) ?? _text(productNameEn),
      brand: _text(brands?.split(',').first),
      perServing: _nutrients('_serving'),
      per100: _nutrients('_100g'),
      servingSize: _text(servingSize),
      servingQuantity: serving,
      packageQuantity: package,
      liquid: liquid,
    );
  }

  ProductNutrients? _nutrients(String suffix) {
    double? value(String name) => _nonNegative(nutriments['$name$suffix']);
    final values = ProductNutrients(
      kcal: value('energy-kcal'),
      proteinGrams: value('proteins'),
      carbsGrams: value('carbohydrates') ?? value('carbohydrates-total'),
      fatGrams: value('fat'),
    );
    return values == const ProductNutrients() ? null : values;
  }
}

enum _Unit { g, ml }

/// A quantity's unit: g (also when none is given: Open Food Facts'
/// quantities default to grams) or mL, else `null`.
_Unit? _unit(String? unit) => switch (unit?.trim().toLowerCase()) {
  null || '' || 'g' => _Unit.g,
  'ml' => _Unit.ml,
  _ => null,
};

String? _text(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? null : text;
}

double? _positive(double? value) => value != null && value > 0 ? value : null;

double? _nonNegative(Object? value) {
  final number = lenientNumber(value);
  return number != null && number >= 0 ? number : null;
}

/// A number sent as a number or as a string ("37", "12,5"); `null` for
/// anything else, and for NaN or infinity.
double? lenientNumber(Object? value) {
  final number = switch (value) {
    final num n => n.toDouble(),
    final String s => double.tryParse(s.trim().replaceAll(',', '.')),
    _ => null,
  };
  return number != null && number.isFinite ? number : null;
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'open_food_facts_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OpenFoodFactsReplyDto _$OpenFoodFactsReplyDtoFromJson(
  Map<String, dynamic> json,
) => _OpenFoodFactsReplyDto(
  status: lenientNumber(json['status']),
  product: json['product'] == null
      ? null
      : OpenFoodFactsProductDto.fromJson(
          json['product'] as Map<String, dynamic>,
        ),
);

_OpenFoodFactsProductDto _$OpenFoodFactsProductDtoFromJson(
  Map<String, dynamic> json,
) => _OpenFoodFactsProductDto(
  productName: json['product_name'] as String?,
  productNameEn: json['product_name_en'] as String?,
  brands: json['brands'] as String?,
  nutriments:
      json['nutriments'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  servingSize: json['serving_size'] as String?,
  servingQuantity: lenientNumber(json['serving_quantity']),
  servingQuantityUnit: json['serving_quantity_unit'] as String?,
  productQuantity: lenientNumber(json['product_quantity']),
  productQuantityUnit: json['product_quantity_unit'] as String?,
);

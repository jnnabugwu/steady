// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'open_food_facts_search_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OpenFoodFactsSearchReplyDto _$OpenFoodFactsSearchReplyDtoFromJson(
  Map<String, dynamic> json,
) => _OpenFoodFactsSearchReplyDto(
  hits:
      (json['hits'] as List<dynamic>?)
          ?.map(
            (e) =>
                OpenFoodFactsSearchHitDto.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const <OpenFoodFactsSearchHitDto>[],
);

_OpenFoodFactsSearchHitDto _$OpenFoodFactsSearchHitDtoFromJson(
  Map<String, dynamic> json,
) => _OpenFoodFactsSearchHitDto(
  code: _readText(json['code']),
  productName: _readText(json['product_name']),
  brands: json['brands'] == null
      ? const <String>[]
      : _readBrands(json['brands']),
  servingSize: _readText(json['serving_size']),
  nutriments:
      json['nutriments'] as Map<String, dynamic>? ?? const <String, dynamic>{},
);

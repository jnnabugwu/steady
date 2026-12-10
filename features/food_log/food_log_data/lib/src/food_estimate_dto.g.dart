// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_estimate_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FoodEstimateItemDto _$FoodEstimateItemDtoFromJson(Map<String, dynamic> json) =>
    _FoodEstimateItemDto(
      name: json['name'] as String?,
      amount: json['amount'] as String?,
      kcal: json['kcal'] as num?,
      proteinG: json['proteinG'] as num?,
      carbsG: json['carbsG'] as num?,
      fatG: json['fatG'] as num?,
      confidence:
          $enumDecodeNullable(
            _$FoodConfidenceDtoEnumMap,
            json['confidence'],
            unknownValue: FoodConfidenceDto.low,
          ) ??
          FoodConfidenceDto.low,
    );

const _$FoodConfidenceDtoEnumMap = {
  FoodConfidenceDto.high: 'high',
  FoodConfidenceDto.medium: 'medium',
  FoodConfidenceDto.low: 'low',
};

_FoodEstimateResponseDto _$FoodEstimateResponseDtoFromJson(
  Map<String, dynamic> json,
) => _FoodEstimateResponseDto(
  items: json['items'] == null
      ? const <FoodEstimateItemDto>[]
      : _itemsFromJson(json['items']),
  notFood: json['notFood'] as bool? ?? false,
);

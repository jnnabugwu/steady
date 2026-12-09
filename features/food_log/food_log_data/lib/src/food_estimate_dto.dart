import 'package:food_log_domain/food_log_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'food_estimate_dto.freezed.dart';
part 'food_estimate_dto.g.dart';

/// An item's `confidence` on the wire. Anything else, or none, reads as
/// [low].
enum FoodConfidenceDto {
  /// `high`.
  high,

  /// `medium`.
  medium,

  /// `low`, and anything this build doesn't know.
  low,
}

/// One item of the proxy's answer to `POST /api/food/estimate`, as sent
/// (`{"name", "amount", "kcal", "proteinG", "carbsG", "fatG",
/// "confidence"}`). Every field is read loosely here; [toDomain] decides
/// what's usable. Read only: nothing is ever sent in this shape.
@Freezed(toJson: false)
abstract class FoodEstimateItemDto with _$FoodEstimateItemDto {
  /// Creates the DTO.
  const factory FoodEstimateItemDto({
    String? name,
    String? amount,
    num? kcal,
    num? proteinG,
    num? carbsG,
    num? fatG,
    @JsonKey(unknownEnumValue: FoodConfidenceDto.low)
    @Default(FoodConfidenceDto.low)
    FoodConfidenceDto confidence,
  }) = _FoodEstimateItemDto;

  const FoodEstimateItemDto._();

  /// Reads one item. Throws (a `TypeError`) for a field of the wrong type.
  factory FoodEstimateItemDto.fromJson(Map<String, dynamic> json) =>
      _$FoodEstimateItemDtoFromJson(json);

  /// The item as the review screen gets it, or `null` when it's dropped:
  ///
  /// - **Dropped:** no name (missing or blank), or `kcal` missing, negative
  ///   or, rounded, over [foodItemMaxKcal] (an absurd estimate).
  /// - **Rounded:** `kcal` and each macro to whole numbers (the proxy may
  ///   send decimals).
  /// - **A macro out of range is dropped, not clamped:** negative, or over
  ///   [foodItemMaxGrams] once rounded, becomes `null` (none given), so no
  ///   number is invented. The item itself stays.
  /// - A blank `amount` is none.
  EstimatedItem? toDomain() {
    final name = this.name?.trim();
    if (name == null || name.isEmpty) return null;
    final kcal = _whole(this.kcal, max: foodItemMaxKcal);
    if (kcal == null) return null;
    final amount = this.amount?.trim();
    return EstimatedItem(
      name: name,
      amount: amount == null || amount.isEmpty ? null : amount,
      kcal: kcal,
      proteinGrams: _whole(proteinG, max: foodItemMaxGrams.toInt()),
      carbsGrams: _whole(carbsG, max: foodItemMaxGrams.toInt()),
      fatGrams: _whole(fatG, max: foodItemMaxGrams.toInt()),
      confidence: switch (confidence) {
        FoodConfidenceDto.high => EstimateConfidence.high,
        FoodConfidenceDto.medium => EstimateConfidence.medium,
        FoodConfidenceDto.low => EstimateConfidence.low,
      },
    );
  }

  /// [value] rounded to a whole number, or `null` when it's missing, not
  /// finite, negative, or over [max] once rounded.
  static int? _whole(num? value, {required int max}) {
    if (value == null || !value.isFinite || value < 0) return null;
    final whole = value.round();
    return whole > max ? null : whole;
  }
}

/// The proxy's answer to `POST /api/food/estimate`:
/// `{"items": [...], "notFood": bool}`. Read only.
@Freezed(toJson: false)
abstract class FoodEstimateResponseDto with _$FoodEstimateResponseDto {
  /// Creates the DTO.
  const factory FoodEstimateResponseDto({
    // Read one by one: an item of the wrong shape is dropped, not the
    // whole answer.
    @JsonKey(fromJson: _itemsFromJson)
    @Default(<FoodEstimateItemDto>[])
    List<FoodEstimateItemDto> items,
    @Default(false) bool notFood,
  }) = _FoodEstimateResponseDto;

  const FoodEstimateResponseDto._();

  /// Reads the answer. Throws (a `TypeError`) when `items` isn't a list or
  /// `notFood` isn't a bool.
  factory FoodEstimateResponseDto.fromJson(Map<String, dynamic> json) =>
      _$FoodEstimateResponseDtoFromJson(json);

  /// The estimate, or `null` when there's nothing usable in it: no item
  /// survived [FoodEstimateItemDto.toDomain] and it isn't `notFood`.
  /// `notFood` wins over any items (the proxy never sends both).
  FoodEstimate? toDomain() {
    if (notFood) return FoodEstimate.nothingToLog;
    final usable = [for (final item in items) ?item.toDomain()];
    return usable.isEmpty ? null : FoodEstimate(items: usable);
  }
}

List<FoodEstimateItemDto> _itemsFromJson(Object? json) {
  if (json == null) return const [];
  return [for (final item in json as List<Object?>) ?_itemFromJson(item)];
}

FoodEstimateItemDto? _itemFromJson(Object? json) {
  if (json is! Map<String, dynamic>) return null;
  try {
    return FoodEstimateItemDto.fromJson(json);
  } on Object {
    // The generated reader throws a TypeError for a field of the wrong type.
    return null;
  }
}

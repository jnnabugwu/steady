import 'package:food_log_data/src/open_food_facts_dto.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'open_food_facts_search_dto.freezed.dart';
part 'open_food_facts_search_dto.g.dart';

/// Search-a-licious' reply to `GET /search` (#285): `{"hits": [...],
/// "count", "page", ...}`. Only [hits] is read; nothing is ever sent in
/// this shape.
@Freezed(toJson: false)
abstract class OpenFoodFactsSearchReplyDto with _$OpenFoodFactsSearchReplyDto {
  /// Creates the DTO.
  const factory OpenFoodFactsSearchReplyDto({
    /// The products found, best first.
    @Default(<OpenFoodFactsSearchHitDto>[])
    List<OpenFoodFactsSearchHitDto> hits,
  }) = _OpenFoodFactsSearchReplyDto;

  /// Reads the reply. Throws (a `TypeError`) for a field of the wrong type.
  factory OpenFoodFactsSearchReplyDto.fromJson(Map<String, dynamic> json) =>
      _$OpenFoodFactsSearchReplyDtoFromJson(json);
}

/// One hit's fields ([requestedFields]), read loosely: any can be
/// missing, `brands` comes as a list (each tagged `xx:`) or a string, and
/// numbers as numbers or strings.
@Freezed(toJson: false)
abstract class OpenFoodFactsSearchHitDto with _$OpenFoodFactsSearchHitDto {
  /// Creates the DTO.
  const factory OpenFoodFactsSearchHitDto({
    @JsonKey(fromJson: _readText) String? code,
    @JsonKey(name: 'product_name', fromJson: _readText) String? productName,
    @JsonKey(fromJson: _readBrands) @Default(<String>[]) List<String> brands,
    @JsonKey(name: 'serving_size', fromJson: _readText) String? servingSize,
    @Default(<String, dynamic>{}) Map<String, dynamic> nutriments,
  }) = _OpenFoodFactsSearchHitDto;

  const OpenFoodFactsSearchHitDto._();

  /// Reads the hit. Throws (a `TypeError`) for a field of the wrong type.
  factory OpenFoodFactsSearchHitDto.fromJson(Map<String, dynamic> json) =>
      _$OpenFoodFactsSearchHitDtoFromJson(json);

  /// The fields asked for: only what a row shows and the lookup needs.
  static const requestedFields = [
    'code',
    'product_name',
    'brands',
    'serving_size',
    'nutriments',
  ];

  /// The hit as the search screen shows it, or `null` when it can't be
  /// logged: no barcode to look it up by, or no calories recorded (neither
  /// `energy-kcal_100g` nor `energy-kcal_serving`). Never the `_prepared`
  /// values, as for a scanned product.
  FoodSearchHit? toDomain() {
    final code = this.code;
    if (code == null || !RegExp(r'^\d{8,14}$').hasMatch(code)) return null;
    final per100 = _kcal(nutriments['energy-kcal_100g']);
    final perServing = _kcal(nutriments['energy-kcal_serving']);
    if (per100 == null && perServing == null) return null;
    return FoodSearchHit(
      code: code,
      name: productName,
      brand: brands.isEmpty ? null : brands.first,
      kcalPer100: per100,
      kcalPerServing: perServing,
      servingSize: servingSize,
    );
  }
}

double? _kcal(Object? value) {
  final number = lenientNumber(value);
  return number != null && number >= 0 ? number : null;
}

String? _readText(Object? value) {
  final text = switch (value) {
    final String s => s.trim(),
    final num n => n.toString(),
    _ => null,
  };
  return text == null || text.isEmpty ? null : text;
}

/// Brands as a list or a comma-separated string, each without its
/// language tag (`xx:chobani` is `chobani`), blanks left out.
List<String> _readBrands(Object? value) {
  final raw = switch (value) {
    final List<dynamic> list => list.whereType<String>(),
    final String s => s.split(','),
    _ => const <String>[],
  };
  return [
    for (final brand in raw)
      if (brand.replaceFirst(RegExp('^[a-z]{2}:'), '').trim() case final name
          when name.isNotEmpty)
        name,
  ];
}

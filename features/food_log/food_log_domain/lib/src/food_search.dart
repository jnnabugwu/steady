import 'package:failures/failures.dart';
import 'package:food_log_domain/src/product_lookup.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'food_search.freezed.dart';

/// The fewest characters a search is sent with (#285).
const foodSearchMinLength = 2;

/// The most characters a search is sent with (#285).
const foodSearchMaxLength = 100;

/// [text] as it's searched for: trimmed, with runs of spaces made one.
/// `null` when that's shorter than [foodSearchMinLength] or longer than
/// [foodSearchMaxLength] characters, so nothing is sent for it.
String? foodSearchQuery(String text) {
  final query = text.trim().replaceAll(RegExp(r'\s+'), ' ');
  final length = query.runes.length;
  if (length < foodSearchMinLength || length > foodSearchMaxLength) {
    return null;
  }
  return query;
}

/// Whether a saved or recent food called [name] matches [query]: every
/// word of the query is in the name, ignoring case. Nothing leaves the
/// phone for this (#285).
bool foodNameMatches(String? name, String query) {
  final haystack = name?.toLowerCase();
  if (haystack == null || haystack.isEmpty) return false;
  final words = query.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((word) => word.isEmpty);
  return words.isNotEmpty && words.every(haystack.contains);
}

/// One product a search found in Open Food Facts (#285): enough to choose
/// it by. Tapping it looks the product up by [code], as a scanned barcode
/// is ([ProductLookup]), for the amount step's full values.
@freezed
abstract class FoodSearchHit with _$FoodSearchHit {
  /// Creates the hit.
  const factory FoodSearchHit({
    /// Its barcode, to look it up by.
    required String code,

    /// Its name, or `null`.
    String? name,

    /// Its first brand, or `null`.
    String? brand,

    /// Calories per 100 g (100 mL for a drink), or `null`.
    double? kcalPer100,

    /// Calories per serving, as recorded, or `null`.
    double? kcalPerServing,

    /// The serving as recorded ("1 container (150 g)"), or `null`.
    String? servingSize,
  }) = _FoodSearchHit;

  const FoodSearchHit._();

  /// The name to show: "Chobani Greek Yogurt", or the brand alone, or
  /// `null` for neither. The brand is shown apart ([brand]).
  String? get displayName {
    final name = this.name?.trim();
    if (name != null && name.isNotEmpty) return name;
    final brand = this.brand?.trim();
    return brand == null || brand.isEmpty ? null : brand;
  }
}

/// Searches Open Food Facts for products by name (#285), straight from the
/// iPhone: the typed text plus the request's usual metadata (a User-Agent
/// naming Steady, and the IP address any server sees), with no account or
/// identifier.
///
/// Open Food Facts allows about 10 searches a minute from one address and
/// asks apps not to search as the person types, so a search is sent only
/// when the person submits it.
abstract interface class FoodSearch {
  /// The products matching [query] (already [foodSearchQuery]'d), best
  /// first, with calories recorded. [language] is the person's (a language
  /// code, such as `en`); English is always searched too. Fails with a
  /// [ProductLookupFailure].
  ResultFuture<List<FoodSearchHit>> search(String query, {String? language});
}

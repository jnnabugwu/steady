import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpException, SocketException, TlsException;

import 'package:failures/failures.dart';
import 'package:food_log_data/src/open_food_facts_product_lookup.dart';
import 'package:food_log_data/src/open_food_facts_search_dto.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:http/http.dart' as http;

/// Searches Open Food Facts by name (#285), straight from the iPhone, with
/// its full-text search, Search-a-licious: `GET
/// https://search.openfoodfacts.org/search?q=…&langs=…&page_size=20&boost_phrase=true&fields=…`.
///
/// **What's sent:** the typed text, the person's language, plus the
/// request's usual metadata: the same User-Agent as the barcode lookup
/// ([OpenFoodFactsProductLookup.userAgent]) and the iPhone's IP address,
/// which any server sees. No account, no identifier, no cookie.
///
/// Open Food Facts allows about 10 searches a minute from one address, so
/// it's called only when the person submits a search, never as they type.
///
/// Hits with no barcode or no calories are left out
/// ([OpenFoodFactsSearchHitDto.toDomain]). Errors become
/// [ProductLookupFailure]s, as for a barcode: no connection is
/// [ProductLookupOfflineFailure], no answer within `timeout` is
/// [ProductLookupTimeoutFailure], and any other status (a 429 or 503 when
/// Open Food Facts is busy), or a reply that can't be read, is
/// [ProductLookupServerFailure]. Never throws.
class OpenFoodFactsFoodSearch implements FoodSearch {
  /// Creates the search. `client` is injectable for tests; one is made per
  /// search otherwise.
  OpenFoodFactsFoodSearch({
    this._client,
    this.timeout = const Duration(seconds: 10),
    String? host,
  }) : _host = host ?? defaultHost;

  /// Where Search-a-licious lives.
  static const defaultHost = 'https://search.openfoodfacts.org';

  /// How many hits one search asks for.
  static const pageSize = 20;

  /// How long to wait for the whole reply.
  final Duration timeout;

  final http.Client? _client;
  final String _host;

  /// The request for [query] in [language] (English is always searched
  /// too).
  Uri searchUri(String query, {String? language}) {
    final lang = language?.trim().toLowerCase();
    final langs = [
      'en',
      if (lang != null &&
          RegExp(r'^[a-z]{2,3}$').hasMatch(lang) &&
          lang != 'en')
        lang,
    ];
    return Uri.parse('$_host/search').replace(
      queryParameters: {
        'q': query,
        'langs': langs.join(','),
        'page_size': '$pageSize',
        'boost_phrase': 'true',
        'fields': OpenFoodFactsSearchHitDto.requestedFields.join(','),
      },
    );
  }

  @override
  ResultFuture<List<FoodSearchHit>> search(
    String query, {
    String? language,
  }) async {
    final text = foodSearchQuery(query);
    if (text == null) return const Ok([]);
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(
            searchUri(text, language: language),
            headers: const {
              'User-Agent': OpenFoodFactsProductLookup.userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(timeout);
      return _read(response);
    } on TimeoutException catch (error) {
      return Err(ProductLookupTimeoutFailure(cause: error));
    } on Object catch (error) {
      if (error is SocketException ||
          error is TlsException ||
          error is HttpException ||
          error is http.ClientException) {
        return Err(ProductLookupOfflineFailure(cause: error));
      }
      return Err(ProductLookupServerFailure(cause: error));
    } finally {
      if (_client == null) client.close();
    }
  }

  Result<List<FoodSearchHit>> _read(http.Response response) {
    if (response.statusCode != 200) {
      return Err(ProductLookupServerFailure(statusCode: response.statusCode));
    }
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      final reply = OpenFoodFactsSearchReplyDto.fromJson(
        json as Map<String, dynamic>,
      );
      final seen = <String>{};
      return Ok([
        for (final hit in reply.hits)
          if (hit.toDomain() case final found? when seen.add(found.code)) found,
      ]);
    } on Object catch (error) {
      return Err(ProductLookupServerFailure(statusCode: 200, cause: error));
    }
  }
}

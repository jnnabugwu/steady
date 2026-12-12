import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpException, SocketException, TlsException;

import 'package:failures/failures.dart';
import 'package:food_log_data/src/open_food_facts_dto.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:http/http.dart' as http;

/// Looks a barcode up in Open Food Facts (#238): `GET
/// /api/v2/product/<code>?fields=…` straight from the iPhone, asking only
/// for [OpenFoodFactsProductDto.requestedFields].
///
/// **What's sent:** the barcode's number, plus the request's usual
/// metadata: a User-Agent naming Steady and its repository (`userAgent`),
/// as Open Food Facts asks of apps, and the iPhone's IP address, which any
/// server sees. No account, no identifier, no cookie.
///
/// A 404, or a reply whose `status` is 0, is "not found" (`Ok(null)`). A
/// 200 that's neither (status 1 with no product, or no or another status)
/// is a [ProductLookupServerFailure], so Try again stays offered.
/// Errors become [ProductLookupFailure]s: no connection is
/// [ProductLookupOfflineFailure], no answer within `timeout` is
/// [ProductLookupTimeoutFailure], and any other status, or a reply that
/// can't be read, is [ProductLookupServerFailure]. Never throws.
class OpenFoodFactsProductLookup implements ProductLookup {
  /// Creates the lookup. `client` is injectable for tests; one is made per
  /// lookup otherwise.
  OpenFoodFactsProductLookup({
    this._client,
    this.timeout = const Duration(seconds: 10),
    String? host,
  }) : _host = host ?? defaultHost;

  /// Where Open Food Facts' API lives.
  static const defaultHost = 'https://world.openfoodfacts.org';

  /// Names the app and where to reach its maintainers, as Open Food Facts
  /// asks: the repository, not a person's address.
  static const userAgent =
      'Steady/1.2 (iOS food log; https://github.com/jnnabugwu/steady)';

  /// How long to wait for the whole reply.
  final Duration timeout;

  final http.Client? _client;
  final String _host;

  /// The request for [barcode].
  Uri productUri(String barcode) => Uri.parse(
    '$_host/api/v2/product/$barcode'
    '?fields=${OpenFoodFactsProductDto.requestedFields.join(',')}',
  );

  @override
  ResultFuture<FoodProduct?> lookUp(String barcode) async {
    if (!RegExp(r'^\d{8,14}$').hasMatch(barcode)) return const Ok(null);
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(
            productUri(barcode),
            headers: const {
              'User-Agent': userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(timeout);
      return _read(barcode, response);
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

  Result<FoodProduct?> _read(String barcode, http.Response response) {
    if (response.statusCode == 404) return const Ok(null);
    if (response.statusCode != 200) {
      return Err(ProductLookupServerFailure(statusCode: response.statusCode));
    }
    try {
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      final reply = OpenFoodFactsReplyDto.fromJson(
        json as Map<String, dynamic>,
      );
      final product = reply.product;
      if (reply.status == 0) return const Ok(null);
      if (reply.status != 1 || product == null) {
        return const Err(ProductLookupServerFailure(statusCode: 200));
      }
      return Ok(product.toDomain(barcode));
    } on Object catch (error) {
      return Err(ProductLookupServerFailure(statusCode: 200, cause: error));
    }
  }
}

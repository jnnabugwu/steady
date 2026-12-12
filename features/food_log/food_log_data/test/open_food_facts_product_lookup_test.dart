// The lookup's mapping, against real Open Food Facts replies recorded with
// the exact request the app makes (`test/fixtures/open_food_facts/`, each
// with its request, status and credit). They aren't hand-written: they
// show what Open Food Facts actually sends, gaps included. A product's
// record can change later; these are the replies as of the recording.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The recorded reply for [code].
Map<String, dynamic> _recorded(String code) => jsonDecode(
  File('test/fixtures/open_food_facts/$code.json').readAsStringSync(),
) as Map<String, dynamic>;

void main() {
  late List<http.Request> requests;

  /// A lookup whose client answers every request with [code]'s recording.
  OpenFoodFactsProductLookup replaying(String code) {
    final recorded = _recorded(code);
    return OpenFoodFactsProductLookup(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode(recorded['body']),
          recorded['status'] as int,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
  }

  Future<FoodProduct?> lookUp(String code) async {
    final result = await replaying(code).lookUp(code);
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => fail('Expected a product, got $failure'),
    };
  }

  setUp(() => requests = []);

  test(
    'asks exactly what was recorded, naming Steady, with no email',
    () async {
      await lookUp('0009800895250');
      final request = requests.single;
      expect(request.method, 'GET');
      expect(request.url.toString(), _recorded('0009800895250')['request']);
      final agent = request.headers['User-Agent']!;
      expect(agent, startsWith('Steady/'));
      expect(agent, contains('https://github.com/jnnabugwu/steady'));
      expect(agent, isNot(contains('@')));
      // No account, no identifier: nothing but the barcode and the agent.
      expect(request.headers.keys.map((k) => k.toLowerCase()), {
        'user-agent',
        'accept',
      });
      expect(request.body, isEmpty);
    },
  );

  test('a complete product: per serving and per 100 g (Nutella)', () async {
    final product = (await lookUp('0009800895250'))!;
    expect(product.code, '0009800895250');
    expect(product.displayName, 'Nutella Hazelnut Spread With Cocoa');
    expect(
      product.perServing,
      const ProductNutrients(
        kcal: 200,
        proteinGrams: 2,
        carbsGrams: 22,
        fatGrams: 11,
      ),
    );
    expect(product.per100!.kcal, closeTo(540.54, 0.01));
    expect(product.servingSize, '2 tbsp (37 g)');
    expect(product.servingQuantity, 37);
    // Not recorded for this product: no whole-package choice.
    expect(product.packageQuantity, isNull);
    expect(product.package, isNull);
    expect(product.liquid, isFalse);
    expect(product.basis, ProductAmountBasis.servings);
    expect(productFood(product, const FoodAmount.servings(1))!.kcal, 200);
  });

  test('per 100 g only, no serving weight: by weight (Ritz)', () async {
    final product = (await lookUp('0044000063382'))!;
    expect(product.displayName, 'Ritz Crackers');
    expect(product.perServing, isNull);
    expect(product.servingQuantity, isNull);
    expect(
      product.per100,
      const ProductNutrients(
        kcal: 500,
        proteinGrams: 6.25,
        carbsGrams: 62.5,
        fatGrams: 28.125,
      ),
    );
    expect(product.basis, ProductAmountBasis.weight);
    final food = productFood(product, const FoodAmount.weight(30))!;
    expect(food.kcal, 150);
    expect(food.fatGrams, 8.4);
    expect(food.amount, '30 g');
  });

  test(
    'carbs recorded only as carbohydrates-total are read (Barilla)',
    () async {
      final product = (await lookUp('0076808003888'))!;
      expect(product.displayName, 'Barilla Gluten Free Spaghetti');
      expect(
        product.perServing,
        const ProductNutrients(
          kcal: 190,
          proteinGrams: 4,
          carbsGrams: 44,
          fatGrams: 1,
        ),
      );
      expect(product.servingSize, '2 oz /56 g');
      expect(product.servingQuantity, closeTo(56.7, 0.01));
    },
  );

  test('values only as prepared count as none (Kraft Mac & Cheese)', () async {
    final product = (await lookUp('0021000658947'))!;
    expect(product.displayName, 'Kraft Macaroni & Cheese Dinner');
    expect(product.perServing, isNull);
    expect(product.per100, isNull);
    expect(product.hasValues, isFalse);
    expect(product.basis, ProductAmountBasis.none);
  });

  test('a drink is in mL (Gatorade)', () async {
    final product = (await lookUp('0052000207835'))!;
    expect(product.liquid, isTrue);
    expect(product.unit, 'mL');
    expect(product.servingQuantity, 591);
    expect(product.perServing!.kcal, 123);
    expect(product.perServing!.carbsGrams, 34.5);
    expect(
      productFood(product, const FoodAmount.weight(250))!.amount,
      '250 mL',
    );
  });

  test('not found: a 404 is no product (Coca-Cola mini can)', () async {
    expect(await lookUp('0049000550924'), isNull);
    expect(_recorded('0049000550924')['status'], 404);
  });

  test('a 200 whose status is 0 is no product too', () async {
    final lookup = OpenFoodFactsProductLookup(
      client: MockClient(
        (_) async => http.Response(
          '{"code":"1","status":0,"status_verbose":"product not found"}',
          200,
        ),
      ),
    );
    final result = await lookup.lookUp('0049000550924');
    expect((result as Ok<FoodProduct?>).value, isNull);
  });

  group('failures', () {
    Future<Failure> failureOf(
      http.Client client, {
      Duration timeout = const Duration(seconds: 10),
    }) async {
      final result = await OpenFoodFactsProductLookup(
        client: client,
        timeout: timeout,
      ).lookUp('0009800895250');
      return (result as Err<FoodProduct?>).failure;
    }

    test('no connection is offline', () async {
      expect(
        await failureOf(
          MockClient((_) async => throw const SocketException('no route')),
        ),
        isA<ProductLookupOfflineFailure>(),
      );
      expect(
        await failureOf(
          MockClient((_) async => throw http.ClientException('closed')),
        ),
        isA<ProductLookupOfflineFailure>(),
      );
    });

    test('no answer in time is a timeout', () async {
      final never = Completer<http.Response>();
      expect(
        await failureOf(
          MockClient((_) => never.future),
          timeout: const Duration(milliseconds: 10),
        ),
        isA<ProductLookupTimeoutFailure>(),
      );
    });

    test('rate-limited, a server error or an unreadable reply', () async {
      final limited = await failureOf(
        MockClient((_) async => http.Response('{"status":"failure"}', 429)),
      );
      expect(limited, isA<ProductLookupServerFailure>());
      expect((limited as ProductLookupServerFailure).statusCode, 429);
      expect(
        await failureOf(MockClient((_) async => http.Response('', 503))),
        isA<ProductLookupServerFailure>(),
      );
      expect(
        await failureOf(MockClient((_) async => http.Response('<html>', 200))),
        isA<ProductLookupServerFailure>(),
      );
      expect(
        await failureOf(
          MockClient(
            (_) async => http.Response('{"status":1,"product":[]}', 200),
          ),
        ),
        isA<ProductLookupServerFailure>(),
      );
      // A 200 that's neither found nor status 0 isn't "not found".
      for (final body in [
        '{}',
        '{"status":"failure"}',
        '{"status":1}',
        '{"status":2,"product":{}}',
      ]) {
        expect(
          await failureOf(MockClient((_) async => http.Response(body, 200))),
          isA<ProductLookupServerFailure>(),
          reason: body,
        );
      }
    });

    test('not a barcode: nothing is sent', () async {
      final lookup = OpenFoodFactsProductLookup(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('{}', 200);
        }),
      );
      expect(
        (await lookup.lookUp('../search') as Ok<FoodProduct?>).value,
        isNull,
      );
      expect(requests, isEmpty);
    });
  });

  group('the DTO reads loosely', () {
    test('numbers sent as strings, odd units, a bad value', () {
      final product = OpenFoodFactsProductDto.fromJson({
        'product_name': ' Yogurt ',
        'brands': 'Brand A, Brand B',
        'nutriments': {
          'energy-kcal_serving': '150',
          'proteins_serving': '12,5',
          'fat_serving': -1,
          'carbohydrates_serving': 'n/a',
        },
        'serving_quantity': '170',
        'serving_quantity_unit': 'g',
        'product_quantity': '32',
        'product_quantity_unit': 'oz',
      }).toDomain('1');
      expect(product.displayName, 'Brand A Yogurt');
      expect(
        product.perServing,
        const ProductNutrients(kcal: 150, proteinGrams: 12.5),
      );
      expect(product.servingQuantity, 170);
      expect(product.packageQuantity, isNull);
    });

    test('a serving in g and a package in mL: no package', () {
      final product = OpenFoodFactsProductDto.fromJson({
        'serving_quantity': 30,
        'serving_quantity_unit': 'g',
        'product_quantity': 500,
        'product_quantity_unit': 'ml',
      }).toDomain('1');
      expect(product.servingQuantity, 30);
      expect(product.packageQuantity, isNull);
      expect(product.liquid, isFalse);
    });
  });
}

// The search's mapping, against real Search-a-licious replies recorded with
// the exact request the app makes (`test/fixtures/open_food_facts/search/`,
// each with its request, status and credit). They aren't hand-written:
// they show what Open Food Facts actually sends, gaps and odd hits
// included. Results can change later; these are the replies as of the
// recording.
import 'dart:convert';
import 'dart:io';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// The recorded reply called [name].
Map<String, dynamic> _recorded(String name) => jsonDecode(
  File('test/fixtures/open_food_facts/search/$name.json').readAsStringSync(),
) as Map<String, dynamic>;

/// The query each recording was made with.
String _query(String name) =>
    Uri.parse(_recorded(name)['request'] as String).queryParameters['q']!;

void main() {
  late List<http.Request> requests;

  /// A search whose client answers every request with [name]'s recording.
  OpenFoodFactsFoodSearch replaying(String name) {
    final recorded = _recorded(name);
    return OpenFoodFactsFoodSearch(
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

  Future<List<FoodSearchHit>> search(String name) async {
    final result = await replaying(name).search(_query(name), language: 'en');
    return switch (result) {
      Ok(:final value) => value,
      Err(:final failure) => fail('Expected hits, got $failure'),
    };
  }

  OpenFoodFactsFoodSearch answering(
    Future<http.Response> Function(http.Request) answer,
  ) => OpenFoodFactsFoodSearch(
    client: MockClient((request) {
      requests.add(request);
      return answer(request);
    }),
    timeout: const Duration(milliseconds: 50),
  );

  setUp(() => requests = []);

  test('asks what was recorded, naming Steady, with no email', () async {
    await search('banana');
    final request = requests.single;
    final recorded = Uri.parse(_recorded('banana')['request'] as String);
    expect(request.method, 'GET');
    expect(request.url.origin, recorded.origin);
    expect(request.url.path, recorded.path);
    expect(request.url.queryParameters, recorded.queryParameters);
    final agent = request.headers['User-Agent']!;
    expect(agent, OpenFoodFactsProductLookup.userAgent);
    expect(agent, isNot(contains('@')));
    // No account, no identifier: nothing but the words and the agent.
    expect(request.headers.keys.map((k) => k.toLowerCase()), {
      'user-agent',
      'accept',
    });
    expect(request.body, isEmpty);
  });

  test("searches English and the person's language", () {
    final search = OpenFoodFactsFoodSearch();
    expect(
      search.searchUri('pain', language: 'fr').queryParameters['langs'],
      'en,fr',
    );
    expect(
      search.searchUri('pain', language: 'EN').queryParameters['langs'],
      'en',
    );
    expect(search.searchUri('pain').queryParameters['langs'], 'en');
    expect(
      search.searchUri('pain', language: 'x;y').queryParameters['langs'],
      'en',
    );
  });

  test(
    'a branded search: names, brands without their tags, calories',
    () async {
      final hits = await search('chobani_greek_yogurt');
      final recorded =
          (_recorded('chobani_greek_yogurt')['body'] as Map)['hits'] as List;
      // 20 came back; the ones without calories can't be logged.
      expect(recorded, hasLength(20));
      expect(hits.length, lessThan(recorded.length));
      expect(
        hits.first,
        const FoodSearchHit(
          code: '9310653105382',
          name: 'Chobani Greek yogurt',
          brand: 'chobani',
          kcalPer100: 74,
        ),
      );
      expect(
        hits.firstWhere((h) => h.code == '0894854010144'),
        const FoodSearchHit(
          code: '0894854010144',
          name: 'Chobani Greek Yogurt Vanilla',
          brand: 'chobani',
          kcalPer100: 76.5,
          servingSize: '0.75 cup (170 g)',
        ),
      );
      // Recorded without calories: left out.
      expect(hits.map((h) => h.code), isNot(contains('0214214661760')));
      expect(hits.map((h) => h.code), isNot(contains('0818290014726')));
      for (final hit in hits) {
        expect(hit.kcalPer100 ?? hit.kcalPerServing, isNotNull);
        expect(hit.brand ?? '', isNot(contains(':')));
      }
    },
  );

  test(
    'a generic search: what Open Food Facts has, odd hits included',
    () async {
      final hits = await search('banana');
      expect(hits.first.name, 'Banana');
      expect(hits.first.brand, 'Chiquita');
      // A lotion with no nutrition facts is left out; candy with them stays,
      // which is why each row shows its brand and calories.
      expect(hits.map((h) => h.code), isNot(contains('09490864')));
      expect(hits.map((h) => h.name), contains('HI-CHEW Tropical Mix'));
      // An 8-digit EAN-8 code is a barcode the lookup takes.
      expect(hits.map((h) => h.code), contains('03341148'));
    },
  );

  test('nothing found is an empty list', () async {
    expect(await search('no_results'), isEmpty);
  });

  test('a query too short or long is never sent', () async {
    final search = answering((_) async => http.Response('{}', 200));
    expect(await search.search(' a '), const Ok<List<FoodSearchHit>>([]));
    expect(await search.search('a' * 101), const Ok<List<FoodSearchHit>>([]));
    expect(requests, isEmpty);
  });

  test('Open Food Facts busy (503, 429) is a server failure', () async {
    for (final status in [503, 429]) {
      final result = await answering((_) async => http.Response('busy', status))
          .search('banana');
      expect(
        result,
        isA<Err<List<FoodSearchHit>>>().having(
          (e) => e.failure,
          'failure',
          isA<ProductLookupServerFailure>().having(
            (f) => f.statusCode,
            'statusCode',
            status,
          ),
        ),
      );
    }
  });

  test('a reply that is not the expected shape is a server failure', () async {
    final result = await answering(
      (_) async => http.Response('{"hits": "nope"}', 200),
    ).search('banana');
    expect((result as Err).failure, isA<ProductLookupServerFailure>());
  });

  test('no connection is offline; no answer in time is a timeout', () async {
    final offline = await answering(
      (_) async => throw const SocketException('down'),
    ).search('banana');
    expect((offline as Err).failure, isA<ProductLookupOfflineFailure>());
    final slow = await answering((_) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return http.Response('{}', 200);
    }).search('banana');
    expect((slow as Err).failure, isA<ProductLookupTimeoutFailure>());
  });

  test('the same barcode twice is listed once', () async {
    final hit = {
      'code': '0074904040110',
      'product_name': 'Banana',
      'nutriments': {'energy-kcal_100g': 89},
    };
    final result = await answering(
      (_) async => http.Response(
        jsonEncode({
          'hits': [hit, hit],
        }),
        200,
      ),
    ).search('banana');
    expect((result as Ok<List<FoodSearchHit>>).value, hasLength(1));
  });
}

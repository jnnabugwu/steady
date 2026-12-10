import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_log_data/food_log_data.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/steady_proxy.dart';
import 'package:steady_proxy/testing.dart';

import 'helpers/fake_proxy.dart';

final Uri _base = Uri.parse('https://proxy.example.com');

/// The smallest thing that starts like a JPEG.
final Uint8List _jpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2]);

/// A meal's request id, as `PendingEstimateRepository` makes them.
const String _id = '3f2b8c1e-7d4a-4c9b-9e21-5a6f0d8b7c43';

const _eggs = FoodEstimateRequest.described(
  requestId: _id,
  text: 'two scrambled eggs',
  locale: 'en_US',
);

void main() {
  late FakeProxy proxy;
  late FakeAppAttest attest;
  late MemoryAppAttestKeyStore keys;
  late bool consent;
  final now = DateTime(2026, 12, 8, 21);

  HostedFoodEstimator estimator({
    SteadyProxyConfig? config,
    String? signedTransaction = 'jws',
    Duration timeout = FoodProxyWire.timeout,
  }) => HostedFoodEstimator(
    proxy: SteadyProxyClient(
      config: config ?? SteadyProxyConfig(baseUrl: _base),
      appAttest: attest,
      keyStore: keys,
      subscriptionProof: FakeSubscriptionProof(signedTransaction),
      client: proxy,
    ),
    consentGiven: () => consent,
    timeout: timeout,
    clock: () => now,
  );

  setUp(() {
    proxy = FakeProxy();
    attest = FakeAppAttest();
    keys = MemoryAppAttestKeyStore('key-1');
    consent = true;
  });

  Failure failureOf(Result<Object?> result) => switch (result) {
    Err(:final failure) => failure,
    Ok(:final value) => fail('Expected Err, got Ok($value)'),
  };

  T ok<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => fail('Expected Ok, got $failure'),
  };

  test('waits up to 60 seconds for an estimate by default', () {
    expect(estimator().timeout, const Duration(seconds: 60));
  });

  group('the request', () {
    test('a described meal: its text, the locale as BCP 47, its request '
        'id and the subscription; nothing else', () async {
      final estimate = ok(await estimator().estimate(_eggs));
      expect(estimate.items.single.name, 'Scrambled eggs');
      final sent = proxy.estimates.single;
      expect(sent.request.method, 'POST');
      expect(sent.headers[SteadyProxyWire.keyIdHeader], 'key-1');
      expect(sent.json, {
        'text': 'two scrambled eggs',
        'locale': 'en-US',
        'requestId': _id,
        'subscription': {'store': 'app_store', 'signedTransaction': 'jws'},
      });
    });

    test('a photo: padded standard base64 of the JPEG, with its line of '
        'text', () async {
      await estimator().estimate(
        FoodEstimateRequest.photo(
          requestId: _id,
          jpeg: _jpeg,
          text: 'I ate half',
          locale: 'en-GB',
        ),
      );
      expect(proxy.estimates.single.json, {
        'text': 'I ate half',
        'photo': base64Encode(_jpeg),
        'locale': 'en-GB',
        'requestId': _id,
        'subscription': {'store': 'app_store', 'signedTransaction': 'jws'},
      });
      expect(base64Encode(_jpeg), '/9j/4AEC');
    });

    test('a photo alone, or with blank text, sends no text', () async {
      for (final text in [null, '   ']) {
        await estimator().estimate(
          FoodEstimateRequest.photo(
            requestId: _id,
            jpeg: _jpeg,
            text: text,
            locale: 'en',
          ),
        );
      }
      for (final sent in proxy.estimates) {
        expect(sent.json.containsKey('text'), isFalse);
        expect(sent.json['photo'], isNotNull);
      }
    });

    test('without a subscription the request still goes (the proxy '
        'decides)', () async {
      await estimator(signedTransaction: null).estimate(_eggs);
      expect(proxy.estimates.single.json.containsKey('subscription'), isFalse);
    });

    test('text is sent as typed, untrimmed', () async {
      await estimator().estimate(
        const FoodEstimateRequest.described(
          requestId: _id,
          text: ' a latte ',
          locale: 'en',
        ),
      );
      expect(proxy.estimates.single.json['text'], ' a latte ');
    });
  });

  group('the request id: one estimate to the proxy, however often it is '
      'sent', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('food_request_id'));
    tearDown(() => dir.deleteSync(recursive: true));

    FilePendingEstimateRepository store() => FilePendingEstimateRepository(
      File('${dir.path}/pending_estimates.json'),
      clock: now.toUtc,
    );

    test('the same pending estimate retries with the same id, after a '
        'relaunch too', () async {
      final meal = ok(
        await store().start(
          kind: FoodEstimateKind.described,
          locale: 'en_US',
          text: 'a bagel',
        ),
      );
      expect(isFoodEstimateRequestId(meal.id), isTrue);

      // The first try's answer never arrives; the retry is the same meal.
      proxy.answers.add(
        () => FakeProxy.error(503, {'code': 'upstream_unavailable'}),
      );
      failureOf(await estimator().estimate(ok(meal.estimateRequest())));
      await estimator().estimate(ok(meal.estimateRequest()));

      // A relaunch: a new store reads the meal back from the file.
      final reloaded = ok(await store().pending()).single;
      await estimator().estimate(ok(reloaded.estimateRequest()));

      expect(proxy.estimates, hasLength(3));
      expect(
        proxy.estimates.map((sent) => sent.json['requestId']),
        everyElement(meal.id),
      );
    });

    test('a photo meal sends its id with the photo', () async {
      final meal = ok(
        await store().start(kind: FoodEstimateKind.photo, locale: 'en'),
      );
      await estimator().estimate(ok(meal.estimateRequest(jpeg: _jpeg)));
      expect(proxy.estimates.single.json, {
        'photo': base64Encode(_jpeg),
        'locale': 'en',
        'requestId': meal.id,
        'subscription': {'store': 'app_store', 'signedTransaction': 'jws'},
      });
    });

    test('two meals send different ids', () async {
      final repository = store();
      for (var i = 0; i < 2; i++) {
        final meal = ok(
          await repository.start(
            kind: FoodEstimateKind.described,
            locale: 'en',
            text: 'toast',
          ),
        );
        await estimator().estimate(ok(meal.estimateRequest()));
      }
      final ids = proxy.estimates.map((sent) => sent.json['requestId']);
      expect(ids.toSet(), hasLength(2));
    });
  });

  group('the locale', () {
    for (final (given, sent) in [
      ('en_US', 'en-US'),
      ('en-US', 'en-US'),
      ('fr', 'fr'),
      ('zh_Hant_TW', 'zh-Hant-TW'),
      ('en_US.UTF-8', 'en-US'),
      ('de_DE@euro', 'de-DE'),
      ('en-US-u-ca-gregory', 'en-US'),
      ('sr-Latn-RS-1996-x', 'sr-Latn-RS-1996'),
      (' en_GB ', 'en-GB'),
    ]) {
      test('$given is sent as $sent', () {
        expect(foodEstimateLocaleTag(given), sent);
      });
    }

    for (final given in ['', 'e', 'english', '1x_US', 'C']) {
      test(
        '"$given" has no usable language: a bad request, never sent',
        () async {
          expect(foodEstimateLocaleTag(given), isNull);
          expect(
            failureOf(
              await estimator().estimate(
                FoodEstimateRequest.described(
                  requestId: _id,
                  text: 'toast',
                  locale: given,
                ),
              ),
            ),
            isA<FoodEstimateBadRequestFailure>(),
          );
          expect(proxy.sent, isEmpty);
        },
      );
    }
  });

  group('refused before anything is sent', () {
    test('without consent', () async {
      consent = false;
      expect(
        failureOf(await estimator().estimate(_eggs)),
        isA<FoodEstimateConsentNotGivenFailure>(),
      );
      expect(proxy.sent, isEmpty);
    });

    test('when reading consent throws', () async {
      final e = HostedFoodEstimator(
        proxy: SteadyProxyClient(
          config: SteadyProxyConfig(baseUrl: _base),
          appAttest: attest,
          keyStore: keys,
          client: proxy,
        ),
        consentGiven: () => throw StateError('not loaded'),
      );
      expect(
        failureOf(await e.estimate(_eggs)),
        isA<FoodEstimateConsentNotGivenFailure>(),
      );
      expect(proxy.sent, isEmpty);
    });

    test('consent withdrawn while the challenge is fetched: the meal never '
        'leaves the phone', () async {
      proxy.onSend = (request) {
        if (request.url.path == SteadyProxyWire.challengePath) consent = false;
      };
      expect(
        failureOf(await estimator().estimate(_eggs)),
        isA<FoodEstimateConsentNotGivenFailure>(),
      );
      expect(proxy.estimates, isEmpty);
    });

    final tooLong = 'a' * (foodEstimateMaxTextChars + 1);
    for (final (name, request) in [
      (
        'a request id that is not a UUID',
        const FoodEstimateRequest.described(
          requestId: 'pending-1',
          text: 'toast',
          locale: 'en',
        ),
      ),
      (
        'text over 1,000 code points',
        FoodEstimateRequest.described(
          requestId: _id,
          text: tooLong,
          locale: 'en',
        ),
      ),
      (
        'a photo’s text over 1,000 code points',
        FoodEstimateRequest.photo(
          requestId: _id,
          jpeg: _jpeg,
          text: tooLong,
          locale: 'en',
        ),
      ),
      (
        'blank text',
        const FoodEstimateRequest.described(
          requestId: _id,
          text: '  \n',
          locale: 'en',
        ),
      ),
      (
        'a photo that is not a JPEG',
        FoodEstimateRequest.photo(
          requestId: _id,
          jpeg: Uint8List.fromList([0x89, 0x50, 0x4E, 0x47]),
          locale: 'en',
        ),
      ),
      (
        'a photo over 2 MB',
        FoodEstimateRequest.photo(
          requestId: _id,
          jpeg: Uint8List(foodEstimateMaxPhotoBytes + 1)
            ..setAll(0, [0xFF, 0xD8, 0xFF]),
          locale: 'en',
        ),
      ),
    ]) {
      test('$name: a bad request', () async {
        expect(
          failureOf(await estimator().estimate(request)),
          isA<FoodEstimateBadRequestFailure>(),
        );
        expect(proxy.sent, isEmpty);
      });
    }

    test('1,000 code points is fine, counted as runes', () async {
      ok(
        await estimator().estimate(
          FoodEstimateRequest.described(
            requestId: _id,
            text: '🍕' * foodEstimateMaxTextChars,
            locale: 'en',
          ),
        ),
      );
    });

    test('a build with no proxy URL: turned off', () async {
      expect(
        failureOf(
          await estimator(config: const SteadyProxyConfig()).estimate(_eggs),
        ),
        isA<FoodEstimateTurnedOffFailure>(),
      );
      expect(proxy.sent, isEmpty);
    });

    test('an iPhone that can’t be verified', () async {
      attest.supported = false;
      expect(
        failureOf(await estimator().estimate(_eggs)),
        isA<FoodEstimateDeviceNotVerifiedFailure>(),
      );
      expect(proxy.sent, isEmpty);
    });
  });

  group('checkAvailability, with no request', () {
    test('ready', () async {
      expect(await estimator().checkAvailability(), isA<Ok<Unit>>());
      expect(proxy.sent, isEmpty);
    });

    test('no proxy URL: turned off', () async {
      expect(
        failureOf(
          await estimator(config: const SteadyProxyConfig())
              .checkAvailability(),
        ),
        isA<FoodEstimateTurnedOffFailure>(),
      );
    });

    test('no App Attest: not verified', () async {
      attest.supported = false;
      expect(
        failureOf(await estimator().checkAvailability()),
        isA<FoodEstimateDeviceNotVerifiedFailure>(),
      );
      expect(proxy.sent, isEmpty);
    });
  });

  group('the answer', () {
    test('items come back rounded, with their macros', () async {
      proxy.answers.add(
        () => FakeProxy.json(200, {
          'items': [
            {
              'name': 'Bagel with cream cheese',
              'amount': '1 bagel, 2 tbsp cream cheese',
              'kcal': 369.6,
              'proteinG': 12.4,
              'carbsG': 50,
              'fatG': 13.5,
              'confidence': 'medium',
            },
          ],
          'notFood': false,
        }),
      );
      expect(
        ok(await estimator().estimate(_eggs)),
        const FoodEstimate(
          items: [
            EstimatedItem(
              name: 'Bagel with cream cheese',
              amount: '1 bagel, 2 tbsp cream cheese',
              kcal: 370,
              proteinGrams: 12,
              carbsGrams: 50,
              fatGrams: 14,
              confidence: EstimateConfidence.medium,
            ),
          ],
        ),
      );
    });

    test('notFood is an estimate, not a failure', () async {
      proxy.answers.add(
        () => FakeProxy.json(200, {'items': <Object>[], 'notFood': true}),
      );
      expect(ok(await estimator().estimate(_eggs)), FoodEstimate.nothingToLog);
    });

    test('nothing usable in it is a server failure', () async {
      proxy.answers.add(
        () => FakeProxy.json(200, {
          'items': [
            {'name': '', 'kcal': 100, 'confidence': 'high'},
          ],
          'notFood': false,
        }),
      );
      expect(
        failureOf(await estimator().estimate(_eggs)),
        isA<FoodEstimateServerFailure>(),
      );
    });

    for (final (name, body) in [
      ('items that are not a list', {'items': 'eggs', 'notFood': false}),
      ('notFood that is not a bool', {'items': <Object>[], 'notFood': 'no'}),
      ('a list, not an object', ['eggs']),
    ]) {
      test('$name: a server failure', () async {
        proxy.answers.add(() => FakeProxy.json(200, body));
        expect(
          failureOf(await estimator().estimate(_eggs)),
          isA<FoodEstimateServerFailure>(),
        );
      });
    }
  });

  group('every proxy error code', () {
    for (final (code, status, matcher) in <(String, int, Matcher)>[
      ('not_subscribed', 402, isA<FoodEstimateNotSubscribedFailure>()),
      ('device_limit', 403, isA<FoodEstimateDeviceLimitFailure>()),
      ('bad_request', 400, isA<FoodEstimateBadRequestFailure>()),
      ('refusal', 422, isA<FoodEstimateRefusalFailure>()),
      (
        'upstream_unavailable',
        503,
        isA<FoodEstimateServerFailure>().having(
          (f) => f.message,
          'message',
          contains('busy'),
        ),
      ),
      ('server_error', 500, isA<FoodEstimateServerFailure>()),
      ('coach_disabled', 503, isA<FoodEstimateTurnedOffFailure>()),
      ('something_new', 500, isA<FoodEstimateServerFailure>()),
    ]) {
      test('$code ($status)', () async {
        proxy.answers.add(() => FakeProxy.error(status, {'code': code}));
        expect(failureOf(await estimator().estimate(_eggs)), matcher);
      });
    }

    for (final (scope, limit) in [
      ('photo', FoodEstimateLimit.photos),
      ('described', FoodEstimateLimit.described),
      ('global', FoodEstimateLimit.overall),
      (null, FoodEstimateLimit.overall),
    ]) {
      test('rate_limited, scope $scope: $limit, resetting at now + '
          'retryAfter', () async {
        proxy.answers.add(
          () => FakeProxy.error(
            429,
            {'code': 'rate_limited', 'retryAfter': 3600, 'scope': ?scope},
            headers: {'retry-after': '3600'},
          ),
        );
        expect(
          failureOf(await estimator().estimate(_eggs)),
          FoodEstimateRateLimitedFailure(
            retryAfter: const Duration(hours: 1),
            resetsAt: now.add(const Duration(hours: 1)),
            limit: limit,
          ),
        );
      });
    }

    test('a 429 that is not the proxy’s (no code): the overall limit, from '
        'its retry-after header', () async {
      proxy.answers.add(
        () => http.StreamedResponse(
          Stream.value(utf8.encode('Too Many Requests')),
          429,
          headers: {'retry-after': '60'},
        ),
      );
      expect(
        failureOf(await estimator().estimate(_eggs)),
        FoodEstimateRateLimitedFailure(
          retryAfter: const Duration(minutes: 1),
          resetsAt: now.add(const Duration(minutes: 1)),
        ),
      );
    });

    test('another page with no code (a login page, say): a server '
        'failure', () async {
      proxy.answers.add(
        () => http.StreamedResponse(Stream.value(utf8.encode('<html>')), 401),
      );
      expect(
        failureOf(await estimator().estimate(_eggs)),
        isA<FoodEstimateServerFailure>(),
      );
    });

    test('attestation_failed: re-attests once and retries; twice is a '
        'server failure', () async {
      proxy.answers
        ..add(() => FakeProxy.error(401, {'code': 'attestation_failed'}))
        ..add(() => FakeProxy.error(401, {'code': 'attestation_failed'}));
      expect(
        failureOf(await estimator().estimate(_eggs)),
        isA<FoodEstimateServerFailure>(),
      );
      expect(proxy.estimates, hasLength(2));
    });

    test('attestation_failed once, then an answer: the estimate', () async {
      proxy.answers.add(
        () => FakeProxy.error(401, {'code': 'attestation_failed'}),
      );
      expect(ok(await estimator().estimate(_eggs)).items, hasLength(1));
      expect(proxy.estimates, hasLength(2));
    });
  });

  group('the connection', () {
    test('no connection is offline', () async {
      proxy.throwOnSend = const SocketException('Network is unreachable');
      expect(
        failureOf(await estimator().estimate(_eggs)),
        isA<FoodEstimateOfflineFailure>(),
      );
    });

    test('no answer within the timeout is offline', () async {
      proxy.answers.add(() => Completer<http.StreamedResponse>().future);
      expect(
        failureOf(
          await estimator(timeout: const Duration(milliseconds: 20))
              .estimate(_eggs),
        ),
        isA<FoodEstimateOfflineFailure>(),
      );
    });
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:failures/failures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/steady_proxy.dart';
import 'package:steady_proxy/testing.dart';

// The coach's use of the client (server-sent events, its failures) is
// tested end to end in `coach_data`'s `hosted_coach_model_test.dart`. These
// tests cover what a plain JSON caller sees ([SteadyProxyClient.postJson]),
// and that callers share one request in flight.

final Uri _base = Uri.parse('https://proxy.example.com');

const _path = '/api/food/estimate';

Uint8List _sha256(List<int> bytes) =>
    Uint8List.fromList(sha256.convert(bytes).bytes);

/// A request the fake proxy received.
class _Sent {
  _Sent(this.request, this.body);

  final http.BaseRequest request;
  final Uint8List body;

  String get path => request.url.path;
  Map<String, String> get headers => request.headers;
  Map<String, Object?> get json =>
      jsonDecode(utf8.decode(body)) as Map<String, Object?>;
}

/// The proxy, in memory: challenges `challenge-1`, …; registrations 204;
/// the endpoint answered from [answers] (then `{"ok": true}`).
class _FakeProxy extends http.BaseClient {
  final List<_Sent> sent = [];
  var _challenges = 0;

  /// The next endpoint answers, in order.
  final List<FutureOr<http.StreamedResponse> Function()> answers = [];

  /// When set, every request throws this instead.
  Exception? throwOnSend;

  List<_Sent> get registrations =>
      sent.where((r) => r.path == SteadyProxyWire.registerPath).toList();

  List<_Sent> get calls => sent.where((r) => r.path == _path).toList();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = await request.finalize().toBytes();
    sent.add(_Sent(request, body));
    if (throwOnSend case final error?) throw error;
    switch (request.url.path) {
      case SteadyProxyWire.challengePath:
        return json(200, {'challenge': 'challenge-${++_challenges}'});
      case SteadyProxyWire.registerPath:
        return http.StreamedResponse(Stream.value([]), 204);
      case _path:
        if (answers.isNotEmpty) return await answers.removeAt(0)();
        return json(200, {'ok': true});
    }
    return json(404, {});
  }

  static http.StreamedResponse json(
    int status,
    Object body, {
    Map<String, String> headers = const {},
  }) => http.StreamedResponse(
    Stream.value(utf8.encode(jsonEncode(body))),
    status,
    headers: {'content-type': 'application/json', ...headers},
  );

  static http.StreamedResponse error(
    int status,
    Map<String, Object?> error, {
    Map<String, String> headers = const {},
  }) => json(status, {'error': error}, headers: headers);
}

class _FakeSubscriptionProof implements ProxySubscriptionProof {
  _FakeSubscriptionProof(this.jws);

  final String? jws;

  @override
  Future<String?> signedTransaction() async => jws;
}

void main() {
  late _FakeProxy proxy;
  late FakeAppAttest attest;
  late MemoryAppAttestKeyStore keys;

  SteadyProxyClient client({
    SteadyProxyConfig? config,
    ProxySubscriptionProof? subscriptionProof,
    ProxyInstallProof? installProof,
    Duration requestTimeout = const Duration(seconds: 20),
  }) => SteadyProxyClient(
    config: config ?? SteadyProxyConfig(baseUrl: _base),
    appAttest: attest,
    keyStore: keys,
    subscriptionProof: subscriptionProof,
    installProof: installProof,
    client: proxy,
    requestTimeout: requestTimeout,
  );

  Failure? failureOf(Result<Object?> result) => switch (result) {
    Err(:final failure) => failure,
    Ok() => null,
  };

  setUp(() {
    proxy = _FakeProxy();
    attest = FakeAppAttest();
    keys = MemoryAppAttestKeyStore();
  });

  group('postJson', () {
    test('registers a key, then sends the JSON with an assertion over '
        'challenge ‖ the exact body, and returns the answer', () async {
      final result = await client().postJson(_path, {'text': 'two eggs'});

      expect(result, isA<Ok<Map<String, Object?>>>());
      expect((result as Ok<Map<String, Object?>>).value, {'ok': true});
      expect(proxy.registrations.single.json['keyId'], 'key-1');
      final call = proxy.calls.single;
      expect(call.request.method, 'POST');
      expect(call.request.url, Uri.parse('$_base$_path'));
      expect(call.json, {'text': 'two eggs'});
      expect(call.headers['content-type'], 'application/json');
      expect(call.headers['accept'], 'application/json');
      expect(call.headers[SteadyProxyWire.keyIdHeader], 'key-1');
      expect(call.headers[SteadyProxyWire.assertionHeader], 'assertion-1');
      expect(call.headers[SteadyProxyWire.challengeHeader], 'challenge-2');
      expect(
        attest.asserted.single.$2,
        _sha256([...utf8.encode('challenge-2'), ...call.body]),
      );
    });

    test('puts the subscription in the body, where the assertion covers '
        'it, the same way as the coach', () async {
      keys.keyId = 'key-1';
      await client(
        subscriptionProof: _FakeSubscriptionProof('header.payload.signature'),
      ).postJson(_path, {'text': 'toast'});
      final call = proxy.calls.single;
      expect(call.json, {
        'text': 'toast',
        'subscription': {
          'store': 'app_store',
          'signedTransaction': 'header.payload.signature',
        },
      });
      expect(
        attest.asserted.single.$2,
        _sha256([...utf8.encode('challenge-1'), ...call.body]),
      );
    });

    test('an error answer is a ProxyErrorFailure with its code, '
        'retryAfter and scope', () async {
      keys.keyId = 'key-1';
      proxy.answers
        ..add(
          () => _FakeProxy.error(429, {
            'code': 'rate_limited',
            'retryAfter': 60,
            'scope': 'device',
          }),
        )
        ..add(
          () => _FakeProxy.error(
            429,
            {'code': 'rate_limited'},
            headers: {'retry-after': '30'},
          ),
        )
        ..add(() => _FakeProxy.error(402, {'code': 'not_subscribed'}));
      final c = client();

      expect(
        failureOf(await c.postJson(_path, {})),
        const ProxyErrorFailure(
          code: 'rate_limited',
          statusCode: 429,
          retryAfter: Duration(seconds: 60),
          scope: 'device',
        ),
      );
      expect(
        failureOf(await c.postJson(_path, {})),
        const ProxyErrorFailure(
          code: 'rate_limited',
          statusCode: 429,
          retryAfter: Duration(seconds: 30),
        ),
      );
      expect(
        failureOf(await c.postJson(_path, {})),
        const ProxyErrorFailure(code: 'not_subscribed', statusCode: 402),
      );
    });

    test('attestation_failed: forgets the key, attests a new one and '
        'retries once', () async {
      keys.keyId = 'stale-key';
      proxy.answers.add(
        () => _FakeProxy.error(401, {'code': 'attestation_failed'}),
      );
      final result = await client().postJson(_path, {});
      expect(result, isA<Ok<Map<String, Object?>>>());
      expect(keys.clears, 1);
      expect(proxy.calls.map((r) => r.headers[SteadyProxyWire.keyIdHeader]), [
        'stale-key',
        'key-1',
      ]);
    });

    test('attestation_failed twice is a ProxyAttestationRejectedFailure, '
        'after exactly one retry', () async {
      keys.keyId = 'stale-key';
      for (var i = 0; i < 3; i++) {
        proxy.answers.add(
          () => _FakeProxy.error(401, {'code': 'attestation_failed'}),
        );
      }
      expect(
        failureOf(await client().postJson(_path, {})),
        isA<ProxyAttestationRejectedFailure>(),
      );
      expect(proxy.calls, hasLength(2));
    });

    test('a 2xx answer that is not a JSON object is unexpected', () async {
      keys.keyId = 'key-1';
      proxy.answers.add(() => _FakeProxy.json(200, ['not', 'an', 'object']));
      expect(
        failureOf(await client().postJson(_path, {})),
        isA<ProxyUnexpectedFailure>(),
      );
    });

    test('without a proxy URL: nothing is sent', () async {
      final c = client(config: const SteadyProxyConfig());
      expect(c.isConfigured, isFalse);
      expect(
        failureOf(await c.postJson(_path, {})),
        isA<ProxyNotConfiguredFailure>(),
      );
      expect(proxy.sent, isEmpty);
    });

    test('without App Attest or a bypass: this device is not verified, and '
        'nothing is sent', () async {
      attest.supported = false;
      final c = client();
      expect(await c.canVerifyRequests(), isFalse);
      expect(
        failureOf(await c.postJson(_path, {})),
        isA<ProxyDeviceNotVerifiedFailure>(),
      );
      expect(proxy.sent, isEmpty);
    });

    test('debug builds (this test run is one): the dev bypass replaces the '
        'attestation headers', () async {
      attest.supported = false;
      final c = client(
        config: SteadyProxyConfig(baseUrl: _base, devBypassToken: 'dev'),
      );
      expect(await c.canVerifyRequests(), isTrue);
      expect(await c.postJson(_path, {}), isA<Ok<Map<String, Object?>>>());
      final headers = proxy.calls.single.headers;
      expect(headers[SteadyProxyWire.devBypassHeader], 'dev');
      expect(headers.containsKey(SteadyProxyWire.keyIdHeader), isFalse);
      expect(proxy.registrations, isEmpty);
    });

    test('no connection is offline', () async {
      proxy.throwOnSend = const SocketException('Network is unreachable');
      expect(
        failureOf(await client().postJson(_path, {})),
        isA<ProxyOfflineFailure>(),
      );
    });

    test('no answer within its timeout is offline, and the request is '
        'aborted', () async {
      keys.keyId = 'key-1';
      proxy.answers.add(() => Completer<http.StreamedResponse>().future);
      final result = await client().postJson(
        _path,
        {},
        timeout: const Duration(milliseconds: 10),
      );
      expect(failureOf(result), isA<ProxyOfflineFailure>());
      final sent = proxy.calls.single.request as http.Abortable;
      expect(sent.abortTrigger, completes);
    });

    test('cancelled while the challenge is fetched: nothing more is sent, '
        'and the result says so', () async {
      keys.keyId = 'key-1';
      final call = ProxyCall();
      final hold = Completer<void>();
      final c = SteadyProxyClient(
        config: SteadyProxyConfig(baseUrl: _base),
        appAttest: attest,
        keyStore: keys,
        client: _HoldingClient(proxy, hold.future),
      );
      final pending = c.postJson(_path, {}, call: call);
      await pumpEventQueue();
      call.cancel();
      hold.complete();
      expect(failureOf(await pending), isA<ProxyCancelledFailure>());
      expect(proxy.calls, isEmpty);
      expect(attest.asserted, isEmpty);
    });
  });

  test("a test install's app transaction goes in the body (#308)", () async {
    keys.keyId = 'key-1';
    await client(
      installProof: _FakeInstallProof('a.b.c'),
    ).postJson(_path, {'text': 'toast'});
    expect(proxy.calls.single.json, {
      'text': 'toast',
      'appTransaction': 'a.b.c',
    });
  });

  test('an App Store install sends no app transaction', () async {
    keys.keyId = 'key-1';
    await client(
      installProof: _FakeInstallProof(null),
    ).postJson(_path, {'text': 'toast'});
    expect(proxy.calls.single.json, {'text': 'toast'});
  });

  test('callers share one request in flight: a second waits for the first '
      "one's response to be over", () async {
    keys.keyId = 'key-1';
    final c = client();
    final firstAnswered = Completer<void>();
    final releaseFirst = Completer<void>();

    final first = c.send<String>(
      path: _path,
      call: ProxyCall(),
      body: (_, _) => utf8.encode('{}'),
      onResponse: (response) async {
        firstAnswered.complete();
        await releaseFirst.future;
        await response.stream.drain<void>();
        return const ProxyOutcome.done('first');
      },
    );
    await firstAnswered.future;
    final second = c.postJson(_path, {});
    await pumpEventQueue();
    // Not even a challenge: its assertion's counter must come after.
    expect(proxy.sent, hasLength(2)); // the first's challenge and POST

    releaseFirst.complete();
    expect(await first, 'first');
    expect(await second, isA<Ok<Map<String, Object?>>>());
    expect(proxy.calls, hasLength(2));
  });

  test('a call cancelled while waiting for its turn returns at once, and '
      'the next one still waits for the request in flight', () async {
    keys.keyId = 'key-1';
    final c = client();
    final firstAnswered = Completer<void>();
    final releaseFirst = Completer<void>();

    final first = c.send<String>(
      path: _path,
      call: ProxyCall(),
      body: (_, _) => utf8.encode('{}'),
      onResponse: (response) async {
        firstAnswered.complete();
        await releaseFirst.future;
        await response.stream.drain<void>();
        return const ProxyOutcome.done('first');
      },
    );
    await firstAnswered.future;
    final waitingCall = ProxyCall();
    final waiting = c.postJson(_path, {}, call: waitingCall);
    final third = c.postJson(_path, {});
    await pumpEventQueue();
    waitingCall.cancel();
    expect(failureOf(await waiting), isA<ProxyCancelledFailure>());
    await pumpEventQueue();
    expect(proxy.sent, hasLength(2)); // still only the first's

    releaseFirst.complete();
    expect(await first, 'first');
    expect(await third, isA<Ok<Map<String, Object?>>>());
    expect(proxy.calls, hasLength(2));
  });

  test(
    'postJson: the guard runs first and again before the POST; what '
    'it throws stops the request (the cause of an unexpected failure)',
    () async {
      keys.keyId = 'key-1';
      var allowed = 2;
      Future<Result<Map<String, Object?>>> postOnce() => client().postJson(
        _path,
        {},
        guard: () {
          if (allowed-- <= 0) throw StateError('stop');
        },
      );
      expect(await postOnce(), isA<Ok<Map<String, Object?>>>());
      allowed = 1; // the first check passes, the one before the POST doesn't
      expect(
        failureOf(await postOnce()),
        isA<ProxyUnexpectedFailure>().having(
          (f) => f.cause,
          'cause',
          isA<StateError>(),
        ),
      );
      expect(proxy.calls, hasLength(1));
    },
  );

  test('send: the guard runs first and again before the POST, and what it '
      'throws comes through untouched', () async {
    keys.keyId = 'key-1';
    var allowed = 2;
    Future<String> sendOnce() => client().send<String>(
      path: _path,
      call: ProxyCall(),
      body: (_, _) => utf8.encode('{}'),
      guard: () {
        if (allowed-- <= 0) throw StateError('stop');
      },
      onResponse: (response) async {
        await response.stream.drain<void>();
        return const ProxyOutcome.done('sent');
      },
    );
    expect(await sendOnce(), 'sent');
    allowed = 1; // the first check passes, the one before the POST doesn't
    await expectLater(sendOnce(), throwsStateError);
    expect(proxy.calls, hasLength(1));
  });
}

/// Passes requests to [inner] once [hold] completes.
class _HoldingClient extends http.BaseClient {
  _HoldingClient(this.inner, this.hold);

  final http.Client inner;
  final Future<void> hold;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    await hold;
    return await inner.send(request);
  }
}

class _FakeInstallProof implements ProxyInstallProof {
  _FakeInstallProof(this.jws);

  final String? jws;

  @override
  Future<String?> appTransaction() async => jws;
}

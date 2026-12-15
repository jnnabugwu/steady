import 'dart:async';
import 'dart:convert';
import 'dart:io' show HttpException, SocketException, TlsException;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:failures/failures.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/src/app_attest/app_attest.dart';
import 'package:steady_proxy/src/proxy_call.dart';
import 'package:steady_proxy/src/proxy_config.dart';
import 'package:steady_proxy/src/proxy_failures.dart';
import 'package:steady_proxy/src/proxy_wire.dart';
import 'package:steady_proxy/src/subscription_proof.dart';

/// What a caller made of the proxy's answer to its `POST`
/// ([SteadyProxyClient.send]'s `onResponse`).
sealed class ProxyOutcome<T> {
  const ProxyOutcome();

  /// The endpoint answered: [value] is what [SteadyProxyClient.send]
  /// returns.
  const factory ProxyOutcome.done(T value) = ProxyDone<T>;

  /// The proxy answered `attestation_failed` before anything else: the
  /// client forgets the key, attests a new one and sends again, once.
  const factory ProxyOutcome.attestationRejected() =
      ProxyAttestationRejected<T>;
}

/// [ProxyOutcome.done].
final class ProxyDone<T> extends ProxyOutcome<T> {
  /// The outcome [value].
  const ProxyDone(this.value);

  /// What the caller read from the answer.
  final T value;
}

/// [ProxyOutcome.attestationRejected].
final class ProxyAttestationRejected<T> extends ProxyOutcome<T> {
  /// The outcome.
  const ProxyAttestationRejected();
}

/// Signed requests to Steady's proxy (`jnnabugwu/steady-backend`), for
/// every caller: the coach's replies (`HostedCoachModel`, server-sent
/// events) and plain JSON endpoints ([postJson]). iPhone only; the app
/// binds it nowhere else (CLAUDE.md §11). The app keeps **one** per install,
/// shared by every caller: they share the App Attest key, and the proxy
/// checks its counter.
///
/// **Per request** (the proxy's "API contract"):
///
/// 1. Without a proxy URL, refuse at once, sending nothing
///    ([ProxyNotConfiguredFailure]).
/// 2. Read StoreKit's signed transaction for the subscription, if there is
///    one ([ProxySubscriptionProof], #182), and build the body with it once:
///    those exact bytes are hashed and sent, so the assertion covers the
///    subscription too. Without one the request still goes, and the proxy
///    decides.
/// 3. With App Attest: register a key once per install (a fresh challenge,
///    `generateKey`, `attestKey` over SHA-256(challenge), `POST
///    /api/attest/register`, then the key id is stored), then a fresh
///    challenge for this request and an assertion over SHA-256(challenge ‖
///    body). Debug builds where App Attest isn't supported (the Simulator)
///    send the dev bypass token instead, when the build has one; anywhere
///    else, [ProxyDeviceNotVerifiedFailure].
/// 4. `POST` the body to the endpoint and hand the response to the caller.
///
/// **`attestation_failed`** (the caller's [ProxyOutcome.attestationRejected],
/// a rejected registration, or App Attest saying the key is invalid):
/// forget the key, attest a new one, and retry once, with fresh challenges.
/// Failing again is a [ProxyAttestationRejectedFailure].
///
/// **One request in flight at a time.** The proxy rejects an assertion
/// whose counter isn't higher than the last one it accepted, so two
/// concurrent requests could arrive out of order. A request waits for the
/// one before it (whichever caller made it) to finish, fail or be cancelled
/// before it reads the subscription or fetches its challenge, and holds its
/// place until its `onResponse` returns.
///
/// **Cancelling** the [ProxyCall] aborts whichever request is in flight
/// and sends nothing further.
///
/// **Errors**: [send] throws a [SteadyProxyFailure] for its own failures
/// (no connection or a timeout is a [ProxyOfflineFailure]) and lets
/// anything `onResponse` or `guard` throws through untouched; [postJson]
/// returns them. Nothing here logs, and no failure carries a request or
/// response body.
class SteadyProxyClient {
  /// Creates the client.
  ///
  /// `subscriptionProof` is read once per request; without one no
  /// subscription is sent. [client] is for tests; by default the client
  /// owns an [http.Client] ([close] closes it). [requestTimeout] bounds
  /// every request up to its response headers (and a challenge's or
  /// registration's whole body), unless [send] is given a longer one for
  /// its `POST`.
  SteadyProxyClient({
    required this._config,
    required this._appAttest,
    required this._keyStore,
    this._subscriptionProof,
    this._installProof,
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  final SteadyProxyConfig _config;
  final AppAttest _appAttest;
  final AppAttestKeyStore _keyStore;
  final ProxySubscriptionProof? _subscriptionProof;
  final ProxyInstallProof? _installProof;
  final http.Client _client;
  final bool _ownsClient;

  /// The longest wait for a response's headers.
  final Duration requestTimeout;

  /// Completes when the request in flight is over: the next one waits for
  /// it.
  Future<void> _inFlight = Future<void>.value();

  /// Whether this build has a proxy URL. Local only: no request.
  bool get isConfigured => _config.baseUrl != null;

  /// Whether this device can prove a request is the genuine app: App Attest
  /// is supported, or (debug builds only) there's a dev bypass token. Local
  /// only: no request, and no App Attest call beyond `isSupported`.
  Future<bool> canVerifyRequests() async => switch (await _auth()) {
    _NoAuth() => false,
    _AppAttestAuth() || _DevBypassAuth() => true,
  };

  /// Closes the HTTP client this client made. A request in flight is
  /// aborted.
  void close() {
    if (_ownsClient) _client.close();
  }

  /// Sends a signed `POST` to [path] (under the proxy's base URL), once the
  /// request before it is over, and returns what [onResponse] made of the
  /// answer.
  ///
  /// [body] also gets a test install's signed `AppTransaction` (or `null`),
  /// to put under [SteadyProxyWire.appTransactionField].
  ///
  /// [body] builds the request's bytes from the subscription's signed
  /// transaction (or `null`), once: put it under
  /// [SteadyProxyWire.subscriptionField] ([proxySubscriptionJson]). The
  /// request goes with `content-type: application/json`, plus [headers].
  ///
  /// [onResponse] gets the response as soon as its headers arrive, and
  /// reads its body itself (a stream of events, or one JSON object). It
  /// returns [ProxyOutcome.attestationRejected] for the proxy's
  /// `attestation_failed` (retried once, with a new key) and
  /// [ProxyOutcome.done] otherwise, or throws. It should end by tearing the
  /// response down: the next request waits for it.
  ///
  /// Requests go one at a time, in call order. A [call] cancelled while it
  /// waits for its turn stops at once with a [ProxyCancelledFailure]; the
  /// next request still waits for the one in flight.
  ///
  /// [guard], when given, runs once the request's turn comes and again
  /// right before every `POST` of the body; throw from it to stop the
  /// request (consent withdrawn, say). [responseTimeout] bounds the wait for
  /// the `POST`'s response headers, [requestTimeout] by default.
  Future<T> send<T>({
    required String path,
    required ProxyCall call,
    required Uint8List Function(
      String? signedTransaction,
      String? appTransaction,
    )
    body,
    required Future<ProxyOutcome<T>> Function(http.StreamedResponse response)
    onResponse,
    Map<String, String> headers = const {},
    void Function()? guard,
    Duration? responseTimeout,
  }) async {
    final previous = _inFlight;
    final over = Completer<void>();
    _inFlight = over.future;
    try {
      // A call cancelled while it waits for its turn returns at once,
      // without waiting for the request ahead of it.
      final cancelled = Completer<void>();
      call.onCancel(() {
        if (!cancelled.isCompleted) cancelled.complete();
      });
      await Future.any([previous, cancelled.future]);
      call.check();
      guard?.call();
      final base = _config.baseUrl;
      if (base == null) throw const ProxyNotConfiguredFailure();
      final signedTransaction = await _signedTransaction();
      final appTransaction = await _appTransaction();
      call.check();
      final bytes = body(signedTransaction, appTransaction);
      final auth = await _auth();
      call.check();
      Future<ProxyOutcome<T>> post(Map<String, String> authHeaders) async {
        guard?.call();
        final request = _request('POST', base, path, call)
          ..headers.addAll(authHeaders)
          ..headers['content-type'] = 'application/json'
          ..headers.addAll(headers)
          ..bodyBytes = bytes;
        final response = await _headers(
          request,
          call,
          responseTimeout ?? requestTimeout,
        );
        call.check();
        return await onResponse(response);
      }

      switch (auth) {
        case _NoAuth():
          throw const ProxyDeviceNotVerifiedFailure();
        case _DevBypassAuth(:final token):
          return switch (await post({SteadyProxyWire.devBypassHeader: token})) {
            ProxyDone(:final value) => value,
            // No key to renew: a rejected bypass is the proxy refusing it.
            ProxyAttestationRejected() =>
              throw const ProxyAttestationRejectedFailure(),
          };
        case _AppAttestAuth():
          for (var attempt = 0; ; attempt++) {
            try {
              final keyId = await _registeredKey(base, call);
              final challenge = await _challenge(base, call);
              final assertion = _attested(
                await _appAttest.generateAssertion(
                  keyId,
                  _assertionHash(challenge, bytes),
                ),
              );
              call.check();
              final outcome = await post({
                SteadyProxyWire.keyIdHeader: keyId,
                SteadyProxyWire.assertionHeader: assertion,
                SteadyProxyWire.challengeHeader: challenge,
              });
              if (outcome case ProxyDone(:final value)) return value;
              throw const _Rejected();
            } on _Rejected {
              // Once: forget the key, so the retry attests a new one.
              if (attempt > 0) throw const ProxyAttestationRejectedFailure();
              await _keyStore.clear();
              call.check();
            }
          }
      }
    } finally {
      call.abort();
      // The next request still waits for the one ahead of this, even when
      // this one left the queue early: the proxy wants one at a time.
      unawaited(previous.whenComplete(over.complete));
    }
  }

  /// [send] for an endpoint that answers one JSON object: [json] goes as the
  /// body, with the subscription's signed transaction added under
  /// [SteadyProxyWire.subscriptionField] when there is one.
  ///
  /// A 2xx answer's JSON object is `Ok`. An error answer is
  /// `Err(ProxyErrorFailure)` with its code (`attestation_failed` is
  /// retried once first); a 2xx answer that isn't a JSON object is
  /// `Err(ProxyUnexpectedFailure)`; cancelling [call] is
  /// `Err(ProxyCancelledFailure)`. Never throws. [timeout] bounds the wait
  /// for the answer (headers, then body), [requestTimeout] by default: an
  /// endpoint that waits on a model wants longer.
  ///
  /// [guard] runs as for [send]: once the request's turn comes and again
  /// right before the `POST`. Whatever it throws stops the request and comes
  /// back as `Err(ProxyUnexpectedFailure)` with it as the `cause`.
  ResultFuture<Map<String, Object?>> postJson(
    String path,
    Map<String, Object?> json, {
    ProxyCall? call,
    Duration? timeout,
    void Function()? guard,
  }) async {
    final proxyCall = call ?? ProxyCall();
    final wait = timeout ?? requestTimeout;
    try {
      return Ok(
        await send<Map<String, Object?>>(
          path: path,
          call: proxyCall,
          headers: const {'accept': 'application/json'},
          responseTimeout: wait,
          guard: guard,
          body: (signedTransaction, appTransaction) => utf8.encode(
            jsonEncode({
              ...json,
              SteadyProxyWire.appTransactionField: ?appTransaction,
              if (signedTransaction != null)
                SteadyProxyWire.subscriptionField: proxySubscriptionJson(
                  signedTransaction,
                ),
            }),
          ),
          onResponse: (streamed) async {
            final response = await _body(streamed, proxyCall, wait);
            final status = response.statusCode;
            if (status >= 200 && status < 300) {
              final object = decodeProxyJsonObject(response.bodyBytes);
              if (object == null) {
                throw const ProxyUnexpectedFailure(
                  'The proxy answered with something other than a JSON '
                  'object',
                  cause: 'malformed JSON response',
                );
              }
              return ProxyOutcome.done(object);
            }
            final failure = ProxyErrorFailure.fromResponse(
              status,
              response.bodyBytes,
              headers: response.headers,
            );
            if (failure.code == SteadyProxyWire.attestationFailed) {
              return const ProxyOutcome.attestationRejected();
            }
            throw failure;
          },
        ),
      );
    } on Object catch (error) {
      if (proxyCall.isCancelled) return const Err(ProxyCancelledFailure());
      return Err(switch (error) {
        final SteadyProxyFailure failure => failure,
        _ when isProxyConnectionError(error) => ProxyOfflineFailure(
          cause: error,
        ),
        _ => ProxyUnexpectedFailure(
          'The proxy request failed unexpectedly',
          cause: error,
        ),
      });
    }
  }

  /// The subscription's signed transaction, or `null`: none, or it couldn't
  /// be read. Never a failure; the proxy decides.
  Future<String?> _signedTransaction() async {
    try {
      return await _subscriptionProof?.signedTransaction();
    } on Object {
      return null;
    }
  }

  /// A test install's signed app transaction, or `null`. Never a failure.
  Future<String?> _appTransaction() async {
    try {
      return await _installProof?.appTransaction();
    } on Object {
      return null;
    }
  }

  /// How this build proves a request is the genuine app. The dev bypass is
  /// behind [kDebugMode], a compile-time constant: dead code in a profile or
  /// release build, whatever the config holds.
  Future<_Auth> _auth() async {
    bool supported;
    try {
      supported = await _appAttest.isSupported();
    } on Object {
      supported = false;
    }
    if (supported) return const _AppAttestAuth();
    if (kDebugMode) {
      final token = _config.devBypassToken;
      if (token != null) return _DevBypassAuth(token);
    }
    return const _NoAuth();
  }

  /// The stored key id, or a new key attested and registered with the proxy
  /// (then stored).
  Future<String> _registeredKey(Uri base, ProxyCall call) async {
    final stored = await _keyStore.read();
    call.check();
    if (stored case Ok(value: final keyId?) when keyId.isNotEmpty) {
      return keyId;
    }
    // A failed read registers a new key: better than no proxy at all.
    final challenge = await _challenge(base, call);
    final keyId = _attested(await _appAttest.generateKey());
    call.check();
    final attestation = _attested(
      await _appAttest.attestKey(keyId, _sha256(utf8.encode(challenge))),
    );
    call.check();
    final request = _request('POST', base, SteadyProxyWire.registerPath, call)
      ..headers['content-type'] = 'application/json'
      ..bodyBytes = utf8.encode(
        jsonEncode({
          'keyId': keyId,
          'attestation': attestation,
          'challenge': challenge,
        }),
      );
    final response = await _send(request, call);
    if (response.statusCode == 204 || response.statusCode == 200) {
      // A failed write only means attesting again next time.
      await _keyStore.write(keyId);
      call.check();
      return keyId;
    }
    final failure = ProxyErrorFailure.fromResponse(
      response.statusCode,
      response.bodyBytes,
      headers: response.headers,
    );
    if (failure.code == SteadyProxyWire.attestationFailed) {
      throw const _Rejected();
    }
    throw failure;
  }

  /// A fresh one-time challenge. Every attestation, request and retry uses
  /// its own.
  Future<String> _challenge(Uri base, ProxyCall call) async {
    final response = await _send(
      _request('GET', base, SteadyProxyWire.challengePath, call),
      call,
    );
    if (response.statusCode != 200) {
      throw ProxyErrorFailure.fromResponse(
        response.statusCode,
        response.bodyBytes,
        headers: response.headers,
      );
    }
    final challenge = decodeProxyJsonObject(response.bodyBytes)?['challenge'];
    if (challenge is! String || challenge.isEmpty) {
      throw const ProxyUnexpectedFailure(
        'The proxy sent a malformed challenge',
        cause: 'malformed challenge',
      );
    }
    return challenge;
  }

  /// [path] under the proxy's base URL, abortable by [call], with the
  /// Vercel protection bypass in a debug build that has one.
  http.AbortableRequest _request(
    String method,
    Uri base,
    String path,
    ProxyCall call,
  ) {
    final request = http.AbortableRequest(
      method,
      base.replace(path: '${base.path}$path'),
      abortTrigger: call.abortTrigger,
    );
    if (kDebugMode) {
      final bypass = _config.vercelProtectionBypass;
      if (bypass != null) {
        request.headers[SteadyProxyWire.vercelBypassHeader] = bypass;
      }
    }
    return request;
  }

  /// Sends [request] and waits for its response headers, at most
  /// [timeout] ([requestTimeout] by default).
  Future<http.StreamedResponse> _headers(
    http.BaseRequest request,
    ProxyCall call, [
    Duration? timeout,
  ]) async {
    try {
      return await _client.send(request).timeout(timeout ?? requestTimeout);
    } on TimeoutException catch (error) {
      call.abort();
      throw ProxyOfflineFailure(cause: error);
    } on Object catch (error) {
      call.check();
      if (isProxyConnectionError(error)) {
        throw ProxyOfflineFailure(cause: error);
      }
      rethrow;
    }
  }

  /// Sends [request] and reads its whole (small) response.
  Future<http.Response> _send(http.BaseRequest request, ProxyCall call) async {
    final streamed = await _headers(request, call);
    call.check();
    return await _body(streamed, call, requestTimeout);
  }

  /// [streamed]'s whole body, within [timeout].
  Future<http.Response> _body(
    http.StreamedResponse streamed,
    ProxyCall call,
    Duration timeout,
  ) async {
    try {
      return await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException catch (error) {
      call.abort();
      throw ProxyOfflineFailure(cause: error);
    } on Object catch (error) {
      call.check();
      if (isProxyConnectionError(error)) {
        throw ProxyOfflineFailure(cause: error);
      }
      rethrow;
    }
  }

  /// [result]'s value; an App Attest failure becomes what it means here.
  static String _attested(Result<String> result) => switch (result) {
    Ok(:final value) => value,
    Err(failure: AppAttestFailure(reason: AppAttestFailureReason.invalidKey)) =>
      throw const _Rejected(),
    Err(:final AppAttestFailure failure)
        when failure.reason == AppAttestFailureReason.unsupported =>
      throw ProxyDeviceNotVerifiedFailure(cause: failure),
    Err(:final failure) => throw ProxyUnexpectedFailure(
      'App Attest failed',
      cause: failure,
    ),
  };

  static Uint8List _sha256(List<int> bytes) =>
      Uint8List.fromList(sha256.convert(bytes).bytes);

  /// SHA-256 of the challenge's UTF-8 bytes followed directly by the body's.
  static Uint8List _assertionHash(String challenge, Uint8List body) => _sha256(
    (BytesBuilder(copy: false)
          ..add(utf8.encode(challenge))
          ..add(body))
        .takeBytes(),
  );
}

/// Whether [error] means the proxy couldn't be reached: no connection, a
/// TLS or HTTP error, or no answer in time. Callers that read a response
/// body themselves (the coach's event stream) map those errors with it.
bool isProxyConnectionError(Object error) =>
    error is TimeoutException ||
    error is SocketException ||
    error is TlsException ||
    error is HttpException ||
    error is http.ClientException;

sealed class _Auth {
  const _Auth();
}

final class _AppAttestAuth extends _Auth {
  const _AppAttestAuth();
}

final class _DevBypassAuth extends _Auth {
  const _DevBypassAuth(this.token);

  final String token;
}

final class _NoAuth extends _Auth {
  const _NoAuth();
}

/// The proxy or App Attest rejected the key: re-attest once.
final class _Rejected implements Exception {
  const _Rejected();
}

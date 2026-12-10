import 'dart:convert';

import 'package:failures/failures.dart';
import 'package:steady_proxy/src/proxy_wire.dart';

/// Why a request to Steady's proxy failed at the transport: before or
/// around the endpoint's own answer. Typed and hand-written (CLAUDE.md §9).
///
/// Each caller maps these to its own failures (the coach to its
/// `CoachModelFailure`s, in `coach_data`); an endpoint's own errors (the
/// coach's `error` events, say) are the caller's to read.
sealed class SteadyProxyFailure extends Failure {
  const SteadyProxyFailure(super.message, {super.cause});
}

/// This build has no proxy URL (`COACH_PROXY_URL`): nothing was sent.
final class ProxyNotConfiguredFailure extends SteadyProxyFailure {
  /// The failure, with an optional [cause].
  const ProxyNotConfiguredFailure({super.cause})
    : super('This build has no proxy URL');
}

/// This device can't prove it's the genuine app: App Attest isn't
/// supported here, and there's no debug bypass. Nothing was sent.
final class ProxyDeviceNotVerifiedFailure extends SteadyProxyFailure {
  /// The failure, with an optional [cause] (App Attest's own failure).
  const ProxyDeviceNotVerifiedFailure({super.cause})
    : super("This device can't be verified");
}

/// No connection, a TLS or HTTP error, or no answer in time.
final class ProxyOfflineFailure extends SteadyProxyFailure {
  /// The failure for [cause], the exception the connection threw.
  const ProxyOfflineFailure({super.cause}) : super("Couldn't reach the proxy");
}

/// The proxy answered with an error response,
/// `{"error": {"code": ..., "retryAfter"?: ..., "scope"?: ...}}` (or a
/// page that isn't the proxy's, with no [code]).
final class ProxyErrorFailure extends SteadyProxyFailure {
  /// The failure for [code], answered with [statusCode].
  const ProxyErrorFailure({
    required this.code,
    required this.statusCode,
    this.retryAfter,
    this.scope,
  }) : super('The proxy answered with an error');

  /// The failure an error response describes: its body's `error.code`,
  /// `error.retryAfter` (or the `retry-after` header) and `error.scope`.
  factory ProxyErrorFailure.fromResponse(
    int statusCode,
    List<int> body, {
    Map<String, String> headers = const {},
  }) {
    final error = switch (decodeProxyJsonObject(body)) {
      {'error': final Map<String, Object?> error} => error,
      _ => const <String, Object?>{},
    };
    return ProxyErrorFailure(
      code: error['code'] is String ? error['code']! as String : null,
      statusCode: statusCode,
      retryAfter:
          proxyRetryAfter(error['retryAfter']) ??
          proxyRetryAfter(headers['retry-after']),
      scope: error['scope'] is String ? error['scope']! as String : null,
    );
  }

  /// The proxy's error code (`rate_limited`, `not_subscribed`, …), or
  /// `null` when the body had none.
  final String? code;

  /// The response's HTTP status.
  final int statusCode;

  /// For `rate_limited`: how long until the limit resets.
  final Duration? retryAfter;

  /// For `rate_limited`: which limit.
  final String? scope;

  @override
  List<Object?> get props => [message, code, statusCode, retryAfter, scope];
}

/// The proxy kept answering `attestation_failed` after the one re-attest
/// and retry (or rejected a debug bypass token, which can't be renewed).
final class ProxyAttestationRejectedFailure extends SteadyProxyFailure {
  /// The failure.
  const ProxyAttestationRejectedFailure()
    : super(
        'The proxy rejected the attestation',
        cause: 'attestation_failed after one re-attest',
      );
}

/// The request was cancelled through its `ProxyCall`.
final class ProxyCancelledFailure extends SteadyProxyFailure {
  /// The failure.
  const ProxyCancelledFailure() : super('The request was cancelled');
}

/// Anything else: a malformed answer, App Attest failing for a reason other
/// than support or the key, or an error nobody expected. [cause] says which.
final class ProxyUnexpectedFailure extends SteadyProxyFailure {
  /// The failure, with a human-readable [message].
  const ProxyUnexpectedFailure(super.message, {super.cause});
}

/// [bytes] as a JSON object, or `null` if they aren't UTF-8 JSON with an
/// object at the top.
Map<String, Object?>? decodeProxyJsonObject(List<int> bytes) {
  try {
    final value = jsonDecode(utf8.decode(bytes));
    return value is Map<String, Object?> ? value : null;
  } on FormatException {
    return null;
  }
}

import 'dart:convert';

import 'package:food_log_domain/food_log_domain.dart';
import 'package:steady_proxy/steady_proxy.dart';

/// The food estimate's part of the proxy's wire format (`README.md` in
/// `jnnabugwu/steady-backend`, "POST /api/food/estimate"): the request's
/// body and its error codes. App Attest, the subscription field and the
/// error body's shape are every caller's ([SteadyProxyWire], `steady_proxy`).
abstract final class FoodProxyWire {
  /// `POST {"text"?, "photo"?, "locale", "requestId", "subscription"?}`:
  /// one estimate, answered as one JSON object.
  static const String estimatePath = '/api/food/estimate';

  /// How long to wait for an estimate's answer (its headers, then its
  /// body). The proxy gives the model 50 seconds and always answers within
  /// its 60-second function limit; this leaves room for the network.
  static const Duration timeout = Duration(seconds: 60);
}

/// [request] as the estimate endpoint's JSON body, with [locale] (already
/// [foodEstimateLocaleTag]'d) in place of the request's own. No other
/// field: the proxy rejects unknown ones. `SteadyProxyClient.postJson` adds
/// the subscription.
///
/// `requestId` is sent as given: the meal's pending-estimate id, the same on
/// every retry, so the proxy counts the meal once however often it's sent
/// (its README, "Retries: the `requestId`").
///
/// A photo goes as standard, padded base64 with no `data:` prefix; its line
/// of text goes only when it isn't blank. Text is sent as typed: the proxy
/// counts its length before trimming, as `validateFoodEstimateRequest`
/// does.
Map<String, Object?> encodeFoodEstimateRequest(
  FoodEstimateRequest request, {
  required String locale,
}) => switch (request) {
  DescribedFoodEstimateRequest(:final requestId, :final text) => {
    'text': text,
    'locale': locale,
    'requestId': requestId,
  },
  PhotoFoodEstimateRequest(:final requestId, :final jpeg, :final text) => {
    if (text != null && text.trim().isNotEmpty) 'text': text,
    'photo': base64Encode(jpeg),
    'locale': locale,
    'requestId': requestId,
  },
};

final RegExp _language = RegExp(r'^[A-Za-z]{2,3}$');
final RegExp _subtag = RegExp(r'^[A-Za-z0-9]{2,8}$');

/// [locale] as the BCP 47 tag the proxy accepts (a 2–3 letter language and
/// up to three 2–8 character subtags, hyphenated), or `null` when it has
/// no usable language.
///
/// Dart's forms are accepted: `en_US` becomes `en-US`, and a POSIX tail
/// (`.UTF-8`, `@euro`) is dropped. Subtags the proxy wouldn't take (a
/// one-letter extension like `-u-ca-gregory`, and everything after it) are
/// dropped too, so `en-US-u-ca-gregory` is `en-US`.
String? foodEstimateLocaleTag(String locale) {
  final parts = locale.trim().split(RegExp('[.@]')).first.split(RegExp('[-_]'));
  if (!_language.hasMatch(parts.first)) return null;
  final kept = [parts.first];
  for (final part in parts.skip(1)) {
    if (kept.length == 4 || !_subtag.hasMatch(part)) break;
    kept.add(part);
  }
  return kept.join('-');
}

/// The failure for a transport or endpoint failure of an estimate.
/// [now] dates a `rate_limited` failure's `resetsAt`.
///
/// `attestation_failed` only lands here once the one re-attest and retry
/// has been spent ([ProxyAttestationRejectedFailure]), so it's a server
/// error; `bad_request` is a bug in this build, never retried; a 429 with
/// no code (not the proxy answering) is the overall limit.
FoodEstimateFailure foodEstimateFailureFor(
  SteadyProxyFailure failure, {
  required DateTime now,
}) => switch (failure) {
  ProxyNotConfiguredFailure() => const FoodEstimateTurnedOffFailure(
    cause: 'COACH_PROXY_URL is not set for this build',
  ),
  ProxyDeviceNotVerifiedFailure(:final cause) =>
    FoodEstimateDeviceNotVerifiedFailure(cause: cause),
  ProxyOfflineFailure(:final cause) => FoodEstimateOfflineFailure(cause: cause),
  ProxyErrorFailure(:final code, :final statusCode, :final retryAfter) =>
    switch (code) {
      'rate_limited' => FoodEstimateRateLimitedFailure(
        retryAfter: retryAfter,
        resetsAt: retryAfter == null ? null : now.add(retryAfter),
        limit: foodEstimateLimitFromWire(failure.scope),
      ),
      null when statusCode == 429 => FoodEstimateRateLimitedFailure(
        retryAfter: retryAfter,
        resetsAt: retryAfter == null ? null : now.add(retryAfter),
      ),
      'not_subscribed' => const FoodEstimateNotSubscribedFailure(),
      'device_limit' => const FoodEstimateDeviceLimitFailure(),
      'coach_disabled' => const FoodEstimateTurnedOffFailure(
        cause: 'coach_disabled',
      ),
      'refusal' => const FoodEstimateRefusalFailure(),
      'bad_request' => const FoodEstimateBadRequestFailure(
        cause: 'bad_request',
      ),
      'upstream_unavailable' => const FoodEstimateServerFailure(
        message: 'Estimates are busy right now. Try again shortly.',
        cause: 'upstream_unavailable',
      ),
      // The code goes in `cause`, for diagnostics; the message stays plain.
      _ => FoodEstimateServerFailure(
        cause: 'proxy error code: $code (HTTP $statusCode)',
      ),
    },
  ProxyAttestationRejectedFailure(:final cause) => FoodEstimateServerFailure(
    cause: cause,
  ),
  ProxyUnexpectedFailure() => FoodEstimateServerFailure(cause: failure),
  // Estimates are never cancelled through their ProxyCall.
  ProxyCancelledFailure() => FoodEstimateServerFailure(cause: failure),
};

/// A `rate_limited` answer's `scope`: `photo` and `described` are the
/// subscription's own daily limits; `global` (debug builds only) and
/// anything this build doesn't know are the overall limit.
FoodEstimateLimit foodEstimateLimitFromWire(Object? scope) => switch (scope) {
  'photo' => FoodEstimateLimit.photos,
  'described' => FoodEstimateLimit.described,
  _ => FoodEstimateLimit.overall,
};

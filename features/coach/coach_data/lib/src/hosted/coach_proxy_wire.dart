import 'dart:convert';
import 'dart:typed_data';

import 'package:coach_domain/coach_domain.dart';
import 'package:steady_proxy/steady_proxy.dart';

/// The coach's part of the proxy's wire format (`README.md` in
/// `jnnabugwu/steady-backend`, "API contract"): the reply request's body,
/// the server-sent events a reply streams back, and its error codes. App
/// Attest's endpoints and headers, and the subscription field, are every
/// caller's ([SteadyProxyWire], `steady_proxy`).
abstract final class CoachProxyWire {
  /// `POST <CoachRequest body>`: streams a reply as server-sent events.
  static const String replyPath = '/api/coach/reply';

  /// Who the coach speaks as (steady-backend#34): Charles, on every request
  /// from 1.4.0 (#433). Without it the proxy answers as the unnamed coach of
  /// earlier versions. **Proxies older than that change reject the field**
  /// (`bad_request`), so it has to be deployed first. Not the onboarding's
  /// gentle / direct / playful answer, which isn't sent.
  static const String voice = 'charles';

  /// The event carrying the whole reply so far: `{"text": "..."}`.
  static const String snapshotEvent = 'snapshot';

  /// The reply finished: `{"stopReason": "end_turn" | "max_tokens"}`.
  static const String doneEvent = 'done';

  /// The reply failed: `{"code": "<code>"}`, plus `retryAfter` (seconds)
  /// and `scope` for `rate_limited`.
  static const String errorEvent = 'error';
}

/// [request] as the reply endpoint's JSON body, UTF-8 encoded. Serialized
/// once: these exact bytes are hashed into the assertion and sent.
///
/// A summary leaves out the week's context (the proxy ignores it) and any
/// app turns (the proxy allows them only in a weekly request).
///
/// [signedTransaction], when there is one, is StoreKit's signed transaction
/// for the subscription (#182), sent as
/// `{"subscription": {"store": "app_store", "signedTransaction": ...}}`
/// ([proxySubscriptionJson], the same for every proxy caller). It's inside
/// the body, so the App Attest assertion covers it.
Uint8List encodeCoachRequest(
  CoachRequest request, {
  String? signedTransaction,
  String? appTransaction,
}) {
  final summary = request.kind == CoachRequestKind.summary;
  return utf8.encode(
    jsonEncode({
      'kind': request.kind.name,
      'voice': CoachProxyWire.voice,
      if (!summary && request.weekContext != null)
        'weekContext': request.weekContext,
      'turns': [
        for (final turn in request.turns)
          if (!(summary && turn is CoachTopicTurn)) _turnJson(turn),
      ],
      if (signedTransaction != null)
        SteadyProxyWire.subscriptionField: proxySubscriptionJson(
          signedTransaction,
        ),
      SteadyProxyWire.appTransactionField: ?appTransaction,
    }),
  );
}

Map<String, Object> _turnJson(CoachTurn turn) => switch (turn) {
  CoachPersonTurn(:final text) => {'role': 'person', 'text': text},
  CoachReplyTurn(:final text) => {'role': 'coach', 'text': text},
  CoachTopicTurn(:final topic) => {'role': 'app', 'topic': topic.name},
};

/// A `done` event's stop reason. Anything this build doesn't know counts as
/// a finished reply.
CoachStopReason coachStopReasonFromWire(Object? value) => switch (value) {
  'max_tokens' => CoachStopReason.maxTokens,
  _ => CoachStopReason.endTurn,
};

/// The failure for a proxy error [code] (an `error` event's, or an error
/// response's), with [retryAfter] and [scope] for `rate_limited`.
///
/// `attestation_failed` only lands here once the one re-attest and retry
/// has been spent, so it's a server error; `bad_request` is a bug in this
/// build, never retried. [now] (for tests) dates `rate_limited`'s
/// `resetsAt`.
CoachModelFailure coachFailureForCode(
  Object? code, {
  Duration? retryAfter,
  Object? scope,
  DateTime? now,
}) => switch (code) {
  'refusal' => const CoachRefusalFailure(),
  'rate_limited' => CoachRateLimitedFailure(
    retryAfter: retryAfter,
    resetsAt: retryAfter == null
        ? null
        : (now ?? DateTime.now()).add(retryAfter),
    limit: coachLimitFromWire(scope),
  ),
  'not_subscribed' => const CoachNotSubscribedFailure(),
  'device_limit' => const CoachDeviceLimitFailure(),
  'coach_disabled' => const CoachTurnedOffFailure(),
  'upstream_unavailable' => const CoachServerFailure(
    message: 'Charles is busy right now. Try again shortly.',
  ),
  // The code goes in `cause`, for diagnostics; the message stays plain.
  _ => CoachServerFailure(cause: 'proxy error code: $code'),
};

/// A `rate_limited` event's `scope`: `chat` and `weekly` are the
/// subscription's own limits; `device`, `global` and anything this build
/// doesn't know read as the coach being busy.
CoachLimit coachLimitFromWire(Object? scope) => switch (scope) {
  'chat' => CoachLimit.chatMessages,
  'weekly' => CoachLimit.weeklyCheckIn,
  _ => CoachLimit.coachBusy,
};

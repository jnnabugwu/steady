import 'dart:async';
import 'dart:convert';

import 'package:coach_data/src/hosted/coach_proxy_wire.dart';
import 'package:coach_data/src/hosted/coach_sse.dart';
import 'package:coach_domain/coach_domain.dart';
import 'package:failures/failures.dart';
import 'package:http/http.dart' as http;
import 'package:steady_proxy/steady_proxy.dart';

/// [CoachModel] over Steady's proxy (`jnnabugwu/steady-backend`): HTTPS,
/// with replies streamed back as server-sent events. iPhone only; the app
/// binds it nowhere else (CLAUDE.md §11).
///
/// The transport is [SteadyProxyClient] (`steady_proxy`, shared with every
/// other proxy caller): App Attest registration and an assertion over
/// SHA-256(challenge ‖ body) for every reply, the re-attest and retry on
/// `attestation_failed`, StoreKit's signed transaction in the body (#182),
/// one request in flight at a time, cancelling, and the debug-only bypass
/// headers. What's the coach's own:
///
/// 1. **Consent** (#153): without it, refuse at once, sending nothing
///    ([CoachConsentNotGivenFailure]). It's read once the reply's turn
///    comes and again right before its `POST`, so a "no" given while the
///    challenge was fetched still stops it. Without a proxy URL the coach
///    is off ([CoachTurnedOffFailure]).
/// 2. **The body**: the request, serialized once ([encodeCoachRequest]),
///    with the subscription when there is one; without one the request
///    still goes, and the proxy decides (`not_subscribed`, mapped to
///    [CoachNotSubscribedFailure]).
/// 3. **The reply**: `POST /api/coach/reply` and parse its events: each
///    `snapshot` is the whole reply so far; `done` ends it with its stop
///    reason; `error` is mapped to its [CoachModelFailure]
///    ([coachFailureForCode]), except `attestation_failed` before any
///    snapshot, which the transport retries once with a new key. A stream
///    that closes without either is a [CoachServerFailure].
///
/// **Cancelling** the reply's subscription aborts whichever request is in
/// flight (the proxy then stops the model) and sends nothing further.
///
/// **Errors** never leave as exceptions: the transport's
/// [SteadyProxyFailure]s become the coach's (no connection or a timeout is a
/// [CoachOfflineFailure], an attestation that kept failing a
/// [CoachServerFailure]), and anything else unexpected is a
/// [CoachServerFailure] (CLAUDE.md §9). Nothing here logs, and no failure
/// carries a request or response body.
class HostedCoachModel implements CoachModel {
  /// Creates the model.
  ///
  /// `proxy` is the app's one [SteadyProxyClient]. `consentGiven` is read
  /// before every reply and again right before its `POST`, and nothing is
  /// sent unless it says `true` (#153). [replyIdleTimeout] bounds the wait
  /// between a reply's chunks, longer than the proxy's own 110-second
  /// deadline, which ends every stream with an event first.
  HostedCoachModel({
    required this._proxy,
    required this._consentGiven,
    this.replyIdleTimeout = const Duration(seconds: 120),
  });

  final SteadyProxyClient _proxy;
  final bool Function() _consentGiven;

  /// The longest wait between two chunks of a streaming reply.
  final Duration replyIdleTimeout;

  static const _notConfigured = CoachTurnedOffFailure(
    cause: 'COACH_PROXY_URL is not set for this build',
  );

  @override
  ResultFuture<Unit> checkAvailability() async {
    if (!_proxy.isConfigured) return const Err(_notConfigured);
    return await _proxy.canVerifyRequests()
        ? const Ok(unit)
        : const Err(CoachDeviceNotVerifiedFailure());
  }

  @override
  Stream<Result<CoachReplySnapshot>> reply(CoachRequest request) {
    final call = ProxyCall();
    late final StreamController<Result<CoachReplySnapshot>> out;
    out = StreamController<Result<CoachReplySnapshot>>(
      onListen: () => unawaited(_reply(request, call, out)),
      onCancel: call.cancel,
    );
    return out.stream;
  }

  /// Sends [request] through the proxy (which waits for the request before
  /// it), and turns whatever ends it into the stream's last event.
  Future<void> _reply(
    CoachRequest request,
    ProxyCall call,
    StreamController<Result<CoachReplySnapshot>> out,
  ) async {
    try {
      await _proxy.send<void>(
        path: CoachProxyWire.replyPath,
        call: call,
        guard: _requireConsent,
        headers: const {'accept': 'text/event-stream'},
        body: (signedTransaction, appTransaction) => encodeCoachRequest(
          request,
          signedTransaction: signedTransaction,
          appTransaction: appTransaction,
        ),
        onResponse: (response) => _streamReply(response, call, (snapshot) {
          if (!call.isCancelled) out.add(Ok(snapshot));
        }),
      );
    } on ProxyCancelledFailure {
      // Cancelled: the listener is gone, so there's no one to tell.
    } on _Stop catch (stop) {
      if (!call.isCancelled) out.add(Err(stop.failure));
    } on SteadyProxyFailure catch (failure) {
      if (!call.isCancelled) out.add(Err(_coachFailureFor(failure)));
    } on Object catch (error) {
      // An aborted request throws once cancelled; that's not a failure.
      if (!call.isCancelled) out.add(Err(_failureFor(error)));
    } finally {
      unawaited(out.close());
    }
  }

  /// Stops the reply without consent: once its turn comes, and again right
  /// before the conversation leaves the phone (consent may have been
  /// withdrawn while the key or the challenge was fetched).
  void _requireConsent() {
    if (!_hasConsent()) throw const _Stop(CoachConsentNotGivenFailure());
  }

  bool _hasConsent() {
    try {
      return _consentGiven();
    } on Object {
      return false;
    }
  }

  /// Streams the reply's events into [emit]. Returns
  /// [ProxyOutcome.done] after `done`, or
  /// [ProxyOutcome.attestationRejected] for `attestation_failed` before any
  /// snapshot; throws [_Stop] for any other failure.
  Future<ProxyOutcome<void>> _streamReply(
    http.StreamedResponse response,
    ProxyCall call,
    void Function(CoachReplySnapshot) emit,
  ) async {
    final retryAfterHeader = proxyRetryAfter(response.headers['retry-after']);

    final outcome = Completer<ProxyOutcome<void>>();
    var text = '';
    var snapshots = 0;
    void fail(CoachModelFailure failure) {
      if (!outcome.isCompleted) outcome.completeError(_Stop(failure));
    }

    final events = coachSseEvents(response.stream.timeout(replyIdleTimeout))
        .listen(
          (event) {
            if (outcome.isCompleted) return;
            switch (event.event) {
              case CoachProxyWire.snapshotEvent:
                final snapshot = decodeProxyJsonObject(
                  utf8.encode(event.data),
                )?['text'];
                if (snapshot is! String) {
                  return fail(
                    const CoachServerFailure(cause: 'malformed snapshot'),
                  );
                }
                text = snapshot;
                snapshots++;
                emit(CoachReplySnapshot(text: snapshot));
              case CoachProxyWire.doneEvent:
                final data = decodeProxyJsonObject(utf8.encode(event.data));
                emit(
                  CoachReplySnapshot(
                    text: text,
                    stopReason: coachStopReasonFromWire(data?['stopReason']),
                  ),
                );
                outcome.complete(const ProxyOutcome.done(null));
              case CoachProxyWire.errorEvent:
                final data = decodeProxyJsonObject(utf8.encode(event.data));
                final code = data?['code'];
                if (code == SteadyProxyWire.attestationFailed &&
                    snapshots == 0) {
                  outcome.complete(const ProxyOutcome.attestationRejected());
                  return;
                }
                fail(
                  coachFailureForCode(
                    code,
                    retryAfter:
                        proxyRetryAfter(data?['retryAfter']) ??
                        retryAfterHeader,
                    scope: data?['scope'],
                  ),
                );
            }
          },
          onError: (Object error, StackTrace stack) {
            if (!outcome.isCompleted) outcome.completeError(error, stack);
          },
          onDone: () => fail(
            // No `done` or `error`: a broken connection, or not the proxy
            // answering at all (a login page, say). The status is a hint.
            response.statusCode == 429
                ? coachFailureForCode(
                    'rate_limited',
                    retryAfter: retryAfterHeader,
                  )
                : CoachServerFailure(
                    cause:
                        'stream closed without done or error '
                        '(HTTP ${response.statusCode})',
                  ),
          ),
        );
    call.onCancel(() {
      if (!outcome.isCompleted) {
        outcome.completeError(const ProxyCancelledFailure());
      }
    });
    try {
      return await outcome.future;
    } finally {
      // Awaited: the next request waits for this one's response to be torn
      // down, so two requests are never open at once.
      await events.cancel();
    }
  }

  /// The coach's failure for a transport failure. A challenge's or a
  /// registration's error code is read without its `retryAfter`, as before
  /// the transport moved to `steady_proxy`.
  static CoachModelFailure _coachFailureFor(
    SteadyProxyFailure failure,
  ) => switch (failure) {
    ProxyNotConfiguredFailure() => _notConfigured,
    ProxyDeviceNotVerifiedFailure() => const CoachDeviceNotVerifiedFailure(),
    ProxyOfflineFailure(:final cause) => CoachOfflineFailure(cause: cause),
    ProxyErrorFailure(:final code) => coachFailureForCode(code),
    ProxyAttestationRejectedFailure(:final cause) => CoachServerFailure(
      cause: cause,
    ),
    ProxyUnexpectedFailure(:final cause) => CoachServerFailure(cause: cause),
    // Only reached when cancelled, and then nothing is emitted.
    ProxyCancelledFailure() => CoachServerFailure(cause: failure),
  };

  /// The failure for an error the reply's own stream threw.
  static CoachModelFailure _failureFor(Object error) =>
      isProxyConnectionError(error)
      ? CoachOfflineFailure(cause: error)
      : CoachServerFailure(cause: error);
}

/// Ends a reply with [failure].
final class _Stop implements Exception {
  const _Stop(this.failure);

  final CoachModelFailure failure;
}

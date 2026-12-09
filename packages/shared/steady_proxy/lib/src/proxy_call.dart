import 'dart:async';

import 'package:steady_proxy/src/proxy_failures.dart';

/// One request's lifetime: cancelling it aborts whichever HTTP request it
/// has in flight and stops it before the next step. Use one per
/// `SteadyProxyClient.send` or `postJson`: the client aborts it when the
/// request is over.
class ProxyCall {
  final Completer<void> _abort = Completer<void>();
  final List<void Function()> _onCancel = [];
  bool _cancelled = false;

  /// Whether the caller cancelled.
  bool get isCancelled => _cancelled;

  /// Completes to abort every HTTP request this call made.
  Future<void> get abortTrigger => _abort.future;

  /// Cancels the call: aborts its requests and runs every [onCancel]
  /// callback. Calling it again does nothing.
  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    abort();
    for (final callback in [..._onCancel]) {
      callback();
    }
  }

  /// Aborts the call's HTTP requests without cancelling it (a timeout, or
  /// the request being over).
  void abort() {
    if (!_abort.isCompleted) _abort.complete();
  }

  /// Runs [callback] when the call is cancelled, or now if it already is.
  void onCancel(void Function() callback) {
    if (_cancelled) return callback();
    _onCancel.add(callback);
  }

  /// Stops here, with a [ProxyCancelledFailure], if the call was cancelled.
  void check() {
    if (_cancelled) throw const ProxyCancelledFailure();
  }
}

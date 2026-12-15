import 'package:flutter/services.dart';

/// StoreKit's signed transaction for Steady's subscription, which every paid
/// request to the proxy carries in its body so the proxy can check the
/// subscription itself (#182; steady-backend `README.md`, "Subscription
/// check"). `SteadyProxyClient` reads it once per request, for every caller.
///
/// Returns the JWS (`jwsRepresentation`), or `null` when there's no active
/// subscription to prove or it can't be read. `null` is never a failure
/// here: the request goes without one, and the proxy decides.
abstract interface class ProxySubscriptionProof {
  /// The current signed transaction, or `null`.
  Future<String?> signedTransaction();
}

/// [ProxySubscriptionProof] over the `steady/coach_subscription` platform
/// channel: `Transaction.currentEntitlements`, on the iPhone only. The
/// native side is `SteadyCoachSubscriptionChannel` in
/// `app/ios/Runner/AppDelegate.swift`, next to `steady/install`; change
/// both together. (The channel kept the coach's name, since it was the
/// first caller; nothing about it is coach-specific.)
///
/// The channel's one method, `signedTransaction`, takes `{"products":
/// [...]}` and returns the verified, unrevoked entitlement among [products]
/// that expires last, as its JWS, or `null`. A missing handler (macOS, a
/// widget test), a native error or a reply that isn't a non-empty string is
/// `null` too, and so is no answer within [timeout].
class MethodChannelProxySubscriptionProof implements ProxySubscriptionProof {
  /// Creates the reader. [products] are the subscription's product ids
  /// (`SteadySubscriptionIds`). [channel] is for tests.
  MethodChannelProxySubscriptionProof({
    required this.products,
    MethodChannel? channel,
    this.timeout = const Duration(seconds: 2),
  }) : _channel = channel ?? const MethodChannel(channelName);

  /// The channel's name.
  static const String channelName = 'steady/coach_subscription';

  /// The channel's one method.
  static const String signedTransactionMethod = 'signedTransaction';

  /// The product ids whose transactions count.
  final List<String> products;

  /// The longest wait for StoreKit's answer.
  final Duration timeout;

  final MethodChannel _channel;

  @override
  Future<String?> signedTransaction() async {
    try {
      final jws = await _channel
          .invokeMethod<Object?>(signedTransactionMethod, {
            'products': products,
          })
          .timeout(timeout);
      return jws is String && jws.isNotEmpty ? jws : null;
    } on Object {
      return null;
    }
  }
}

/// Apple's signed record of a test install (StoreKit's `AppTransaction`), so
/// the proxy can let TestFlight and App Review through without a subscription
/// (steady-backend#23). `SteadyProxyClient` reads it once per request.
///
/// Returns the JWS only on a sandbox install; an App Store install, or
/// anything unreadable, is `null` and nothing extra is sent.
abstract interface class ProxyInstallProof {
  /// The signed app transaction of a sandbox install, or `null`.
  Future<String?> appTransaction();
}

/// [ProxyInstallProof] over the `steady/install` channel, iPhone only. The
/// native side is `SteadyInstallChannel` in `app/ios/Runner/AppDelegate.swift`,
/// which answers only for a sandbox install; change both together.
class MethodChannelProxyInstallProof implements ProxyInstallProof {
  /// Creates the reader. [channel] is for tests.
  MethodChannelProxyInstallProof({
    MethodChannel? channel,
    this.timeout = const Duration(seconds: 2),
  }) : _channel = channel ?? const MethodChannel(channelName);

  /// The channel's name.
  static const String channelName = 'steady/install';

  /// The method that returns the JWS.
  static const String appTransactionMethod = 'appTransaction';

  /// The longest wait for StoreKit's answer.
  final Duration timeout;

  final MethodChannel _channel;

  @override
  Future<String?> appTransaction() async {
    try {
      final jws = await _channel
          .invokeMethod<Object?>(appTransactionMethod)
          .timeout(timeout);
      return jws is String && jws.isNotEmpty ? jws : null;
    } on Object {
      return null;
    }
  }
}

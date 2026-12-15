/// The parts of the proxy's wire format (`README.md` in
/// `jnnabugwu/steady-backend`, "API contract") that every caller shares:
/// App Attest's endpoints and headers, the debug bypass headers, the
/// subscription field and the error body. Each endpoint's own request and
/// response live with its caller (the coach's in `coach_data`).
abstract final class SteadyProxyWire {
  /// `GET`: a one-time challenge, `{"challenge": "<43 chars>"}`.
  static const String challengePath = '/api/attest/challenge';

  /// `POST {keyId, attestation, challenge}`: registers an attested key.
  static const String registerPath = '/api/attest/register';

  /// The App Attest key id.
  static const String keyIdHeader = 'x-steady-attest-key-id';

  /// The assertion, base64.
  static const String assertionHeader = 'x-steady-attest-assertion';

  /// The challenge the assertion's `clientDataHash` covers.
  static const String challengeHeader = 'x-steady-attest-challenge';

  /// Debug builds where App Attest isn't supported: the dev bypass token,
  /// instead of the three headers above.
  static const String devBypassHeader = 'x-steady-dev-bypass';

  /// Debug builds: Vercel's Deployment Protection bypass, for Preview.
  static const String vercelBypassHeader = 'x-vercel-protection-bypass';

  /// The request body's field for StoreKit's signed transaction
  /// ([proxySubscriptionJson]). Inside the body, so the App Attest
  /// assertion covers it.
  static const String subscriptionField = 'subscription';

  /// The body field for a test install's signed `AppTransaction`
  /// (`ProxyInstallProof`), a plain string.
  static const String appTransactionField = 'appTransaction';

  /// The proxy's `attestation_failed` code: re-attest once and retry.
  static const String attestationFailed = 'attestation_failed';
}

/// The value of a request body's [SteadyProxyWire.subscriptionField] for
/// [signedTransaction]: `{"store": "app_store", "signedTransaction": ...}`.
Map<String, String> proxySubscriptionJson(String signedTransaction) => {
  'store': 'app_store',
  'signedTransaction': signedTransaction,
};

/// A `retryAfter` or `retry-after` value in seconds, as a [Duration], or
/// `null` if it isn't a non-negative number.
Duration? proxyRetryAfter(Object? seconds) {
  final value = switch (seconds) {
    final num n => n,
    final String s => num.tryParse(s.trim()),
    _ => null,
  };
  if (value == null || value < 0 || !value.isFinite) return null;
  return Duration(milliseconds: (value * 1000).round());
}

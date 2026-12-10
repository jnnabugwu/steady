/// Steady's proxy transport (`jnnabugwu/steady-backend`), shared by every
/// feature that calls the proxy: the coach (`coach_data`) and food logging.
/// iPhone only; the app binds it nowhere else (CLAUDE.md §11).
///
/// - `SteadyProxyClient`: signed requests. App Attest registration and an
///   assertion over SHA-256(challenge ‖ body) on every request, a re-attest
///   on `attestation_failed`, one request in flight at a time, StoreKit's
///   signed transaction in the body, and the debug-only bypass headers.
///   `send` hands the response to the caller (the coach reads server-sent
///   events); `postJson` reads one JSON object.
/// - `SteadyProxyConfig`: the proxy's URL and the debug bypass values, from
///   `--dart-define`s.
/// - `MethodChannelAppAttest` (the `steady/app_attest` channel, contract
///   `AppAttestChannel`) and `FileAppAttestKeyStore`, where the attested key
///   id is kept (#150).
/// - `MethodChannelProxySubscriptionProof`: StoreKit's signed transaction
///   (`steady/coach_subscription`, #182).
/// - `SteadyProxyFailure`: the transport's typed failures; each caller maps
///   them to its own.
library;

export 'src/app_attest/app_attest.dart';
export 'src/app_attest/app_attest_wire.dart' show AppAttestChannel;
export 'src/app_attest/file_app_attest_key_store.dart';
export 'src/app_attest/method_channel_app_attest.dart';
export 'src/proxy_call.dart';
export 'src/proxy_client.dart';
export 'src/proxy_config.dart';
export 'src/proxy_failures.dart';
export 'src/proxy_wire.dart';
export 'src/subscription_proof.dart';

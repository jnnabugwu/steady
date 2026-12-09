import 'package:failures/failures.dart';
import 'package:food_log_data/src/food_estimate_dto.dart';
import 'package:food_log_data/src/food_proxy_wire.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:steady_proxy/steady_proxy.dart';

/// [FoodEstimator] over Steady's proxy (`jnnabugwu/steady-backend`,
/// `POST /api/food/estimate`): one JSON answer per estimate. iPhone only;
/// the app binds it nowhere else.
///
/// The transport is [SteadyProxyClient] (`steady_proxy`, shared with the
/// coach): App Attest on every request, the re-attest and retry on
/// `attestation_failed`, StoreKit's signed transaction in the body (the
/// proxy always requires a subscription for an estimate, and decides it
/// itself), and one request in flight at a time across the app. What's the
/// estimator's own:
///
/// 1. **Consent** (App Store 5.1.2; the store is #203): without it, refuse
///    at once, sending nothing ([FoodEstimateConsentNotGivenFailure]). It's
///    read again once the request's turn comes and right before its `POST`
///    (an estimate can wait behind a coach reply), so a "no" given
///    meanwhile still stops it.
/// 2. **The request**: checked against the proxy's rules first
///    ([validateFoodEstimateRequest], [foodEstimateLocaleTag]); a request
///    that breaks them is a [FoodEstimateBadRequestFailure], never sent.
///    Then the body ([encodeFoodEstimateRequest]), with [timeout] for the
///    answer: longer than the client's default, since the proxy gives the
///    model up to 50 seconds.
/// 3. **The answer**: read through [FoodEstimateResponseDto], which drops
///    unusable items and rounds the numbers. An answer with nothing usable
///    (and not `notFood`) is a [FoodEstimateServerFailure].
///
/// **Errors** never leave as exceptions: every proxy error code, socket
/// error and timeout becomes a [FoodEstimateFailure]
/// ([foodEstimateFailureFor], CLAUDE.md §9). Nothing here logs, and no
/// failure carries a request or response body.
class HostedFoodEstimator implements FoodEstimator {
  /// Creates the estimator.
  ///
  /// `proxy` is the app's one [SteadyProxyClient]. `consentGiven` is read
  /// before every estimate and again right before its `POST`; nothing is
  /// sent unless it says `true`. `clock` dates a rate limit's reset.
  HostedFoodEstimator({
    required this._proxy,
    required this._consentGiven,
    this.timeout = FoodProxyWire.timeout,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SteadyProxyClient _proxy;
  final bool Function() _consentGiven;
  final DateTime Function() _clock;

  /// The longest wait for an estimate's answer.
  final Duration timeout;

  @override
  ResultFuture<Unit> checkAvailability() async {
    if (!_proxy.isConfigured) {
      return Err(
        foodEstimateFailureFor(
          const ProxyNotConfiguredFailure(),
          now: _clock(),
        ),
      );
    }
    return await _proxy.canVerifyRequests()
        ? const Ok(unit)
        : const Err(FoodEstimateDeviceNotVerifiedFailure());
  }

  @override
  ResultFuture<FoodEstimate> estimate(FoodEstimateRequest request) async {
    if (!_hasConsent()) {
      return const Err(FoodEstimateConsentNotGivenFailure());
    }
    if (validateFoodEstimateRequest(request) case final invalid?) {
      return Err(FoodEstimateBadRequestFailure(cause: invalid));
    }
    final locale = foodEstimateLocaleTag(request.locale);
    if (locale == null) {
      return const Err(
        FoodEstimateBadRequestFailure(cause: 'no usable locale'),
      );
    }
    final answer = await _proxy.postJson(
      FoodProxyWire.estimatePath,
      encodeFoodEstimateRequest(request, locale: locale),
      timeout: timeout,
      guard: _requireConsent,
    );
    switch (answer) {
      case Ok(:final value):
        return _read(value);
      case Err(failure: ProxyUnexpectedFailure(cause: _ConsentWithdrawn())):
        return const Err(FoodEstimateConsentNotGivenFailure());
      case Err(:final SteadyProxyFailure failure):
        return Err(foodEstimateFailureFor(failure, now: _clock()));
      case Err(:final failure):
        return Err(FoodEstimateServerFailure(cause: failure));
    }
  }

  /// The estimate in [json], or a server failure when it's malformed or has
  /// nothing usable in it.
  static Result<FoodEstimate> _read(Map<String, Object?> json) {
    final FoodEstimateResponseDto dto;
    try {
      dto = FoodEstimateResponseDto.fromJson(json);
    } on Object catch (error) {
      // The generated reader throws a TypeError for a field of the wrong
      // type: an answer that isn't the proxy's shape.
      return Err(FoodEstimateServerFailure(cause: error));
    }
    final estimate = dto.toDomain();
    if (estimate == null) {
      return const Err(
        FoodEstimateServerFailure(cause: 'no usable items in the estimate'),
      );
    }
    return Ok(estimate);
  }

  /// Stops the estimate without consent: once its turn comes, and again
  /// right before the meal leaves the phone.
  void _requireConsent() {
    if (!_hasConsent()) throw const _ConsentWithdrawn();
  }

  bool _hasConsent() {
    try {
      return _consentGiven();
    } on Object {
      return false;
    }
  }
}

/// Consent was withdrawn while the estimate waited its turn.
final class _ConsentWithdrawn implements Exception {
  const _ConsentWithdrawn();
}

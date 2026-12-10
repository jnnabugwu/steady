import 'package:failures/failures.dart';
import 'package:food_log_domain/src/food_estimate.dart';
import 'package:food_log_domain/src/food_estimate_request.dart';

/// Estimates what's in a meal, from words or a photo: Claude, behind
/// Steady's proxy (`HostedFoodEstimator` in `food_log_data`). iPhone only.
///
/// Every failure is a `FoodEstimateFailure`. Nothing is sent without the
/// person's consent, and nothing an estimator returns is ever written to
/// Apple Health on its own: the review screen saves what the person
/// confirms, through `FoodLogRepository`.
abstract class FoodEstimator {
  /// Whether estimates can run here, checked locally (no request): a build
  /// with a proxy, and an iPhone that can prove it's the genuine app. `Ok`
  /// doesn't promise an estimate (consent, the subscription and the day's
  /// limits are checked per request); `Err` is a
  /// `FoodEstimateTurnedOffFailure` or a
  /// `FoodEstimateDeviceNotVerifiedFailure`.
  ResultFuture<Unit> checkAvailability();

  /// One estimate of [request]. Refused before anything is sent without
  /// consent, or when [request] breaks the proxy's rules
  /// (`validateFoodEstimateRequest`). A `notFood` answer is `Ok`.
  ResultFuture<FoodEstimate> estimate(FoodEstimateRequest request);
}

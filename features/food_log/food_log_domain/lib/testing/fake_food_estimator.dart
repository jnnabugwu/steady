import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';

/// A [FoodEstimator] that records every request and answers from
/// [results] (then [fallback]). Checks [validateFoodEstimateRequest] first,
/// like the real one, and refuses without [consentGiven].
class FakeFoodEstimator implements FoodEstimator {
  /// A fake answering [fallback] once [results] runs out.
  FakeFoodEstimator({
    this.fallback = const Ok(
      FoodEstimate(
        items: [
          EstimatedItem(
            name: 'Scrambled eggs',
            amount: '2 large',
            kcal: 180,
            proteinGrams: 12,
            carbsGrams: 2,
            fatGrams: 14,
            confidence: EstimateConfidence.high,
          ),
        ],
      ),
    ),
  });

  /// The next answers, in order.
  final List<Result<FoodEstimate>> results = [];

  /// The answer once [results] is empty.
  Result<FoodEstimate> fallback;

  /// Whether the person agreed; without it nothing is "sent".
  bool consentGiven = true;

  /// What [checkAvailability] answers.
  Result<Unit> availability = const Ok(unit);

  /// Every request that would have been sent.
  final List<FoodEstimateRequest> sent = [];

  @override
  ResultFuture<Unit> checkAvailability() async => availability;

  @override
  ResultFuture<FoodEstimate> estimate(FoodEstimateRequest request) async {
    if (!consentGiven) return const Err(FoodEstimateConsentNotGivenFailure());
    if (validateFoodEstimateRequest(request) case final invalid?) {
      return Err(
        FoodEstimateBadRequestFailure(message: invalid.message, cause: invalid),
      );
    }
    sent.add(request);
    return results.isEmpty ? fallback : results.removeAt(0);
  }
}

/// Food logging's presentation layer (iPhone only): its providers, each
/// typed against `food_log_domain` and bound by the app on iOS only; the
/// food-estimate consent (#203: `FoodEstimateConsentModule`, the
/// `foodEstimateConsentGivenProvider` Notifier and Settings'
/// `FoodEstimatesSettingsCard`); and the limit-reached copy
/// (`foodEstimateLimitReachedCopy`). The log's own screens come with #202
/// (review, Today's food, add by hand).
library;

export 'src/food_estimate_consent_controller.dart';
export 'src/food_estimate_consent_module.dart';
export 'src/food_estimate_limit_copy.dart';
export 'src/food_estimates_settings_card.dart';
export 'src/providers.dart';

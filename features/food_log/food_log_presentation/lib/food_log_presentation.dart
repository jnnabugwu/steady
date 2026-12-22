/// Food logging's presentation layer (iPhone only):
///
/// - **Log food** (`FoodLogModule`, #202): describe a meal (typed, or said
///   on the iPhone), estimate it, check every item and save it to Apple
///   Health; or add it by hand, free. Its flow is `foodLogFlowProvider`
///   (`FoodLogFlow`: `estimateMeal`, `saveMeal`, `addFoodByHand`).
/// - **Today's food card** (`FoodTodayCard`) and one entry's screen
///   (`FoodEntryModule`: `editFoodEntry`, `deleteFoodEntry`).
/// - The feature's providers, each typed against `food_log_domain` and
///   bound by the app on iOS only.
/// - The food-estimate consent (#203: `FoodEstimateConsentModule`, the
///   `foodEstimateConsentGivenProvider` Notifier and Settings'
///   `FoodEstimatesSettingsCard`) and the limit-reached copy
///   (`foodEstimateLimitReachedCopy`).
/// - Saved and recent foods (#237): the Save switch (`SaveFoodField`) on
///   the review screen and Add by hand; the + sheet's `SavedFoodsSection`
///   (one tap at an amount, `QuickLogController`) and its undo banner
///   (`showFoodLoggedBanner`); the saved foods screen (`SavedFoodsModule`)
///   and Settings' `SavedFoodsSettingsCard`.
/// - Estimates in the background (#231): `pendingMealsProvider`
///   (`PendingMeals`: `estimateMealInBackground`, `resumePendingEstimates`,
///   `retryMealEstimate`, `discardPendingMeal`, `markMealReviewed`), their
///   rows on Today's food card, and the in-app banner
///   (`FoodEstimateReadyBanner`, `readyEstimateBannerProvider`), and the
///   one-time line before iOS's notification sheet
///   (`askEstimateNotificationsOnce`).
/// - **Snap a photo** (#230): `FoodPhotoModule` (the camera in Food mode,
///   Photos, the photo with an optional line, Estimate), its flow
///   `foodPhotoFlowProvider` (`FoodPhotoFlow`: `checkFoodCamera`,
///   `allowFoodCamera`, `pickFoodPhoto`, `useFoodPhoto`,
///   `retakeFoodPhoto`, `estimateFoodPhoto`), and `FoodCamera` with the
///   `camera` plugin's `PluginFoodCamera`.
library;

export 'src/add_sheet.dart';
export 'src/create_meal_module.dart';
export 'src/estimate_notifications_prompt.dart';
export 'src/food_camera.dart';
export 'src/food_entries.dart';
export 'src/food_entry_module.dart';
export 'src/food_estimate_consent_controller.dart';
export 'src/food_estimate_consent_module.dart';
export 'src/food_estimate_limit_copy.dart';
export 'src/food_estimate_ready_banner.dart';
export 'src/food_estimates_settings_card.dart';
export 'src/food_format.dart';
export 'src/food_item_form.dart';
export 'src/food_log_copy.dart';
export 'src/food_log_flow.dart';
export 'src/food_log_module.dart';
export 'src/food_logged_banner.dart';
export 'src/food_macros.dart';
export 'src/food_photo_flow.dart';
export 'src/food_photo_module.dart';
export 'src/food_search_step.dart';
export 'src/food_today_card.dart';
export 'src/meal_item_picker.dart';
export 'src/meal_time.dart';
export 'src/meals.dart';
export 'src/pending_meals.dart';
export 'src/plugin_food_camera.dart';
export 'src/providers.dart';
export 'src/save_food_field.dart';
export 'src/saved_foods.dart';
export 'src/saved_foods_module.dart';
export 'src/saved_foods_section.dart';
export 'src/saved_foods_settings_card.dart';

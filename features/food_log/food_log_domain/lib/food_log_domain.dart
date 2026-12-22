/// Food logging (iPhone only; docs/technical_decisions.md, "Steady is the
/// food log, and photo estimates ship in 1.2.0").
///
/// - Estimates: `FoodEstimateRequest` (words, or a photo plus optional
///   words) → `FoodEstimator` → `FoodEstimate` of `EstimatedItem`s, or a
///   typed `FoodEstimateFailure`. `notFood` is an estimate, not a failure.
/// - The log is Apple Health: `FoodLogRepository` saves `FoodItemDraft`s
///   the person confirmed as `FoodEntry`s, and reads them back. Failures:
///   `ValidationFailure` or a `FoodLogFailure`.
/// - Meals waiting for their estimate in the background:
///   `PendingEstimate` and `PendingEstimateRepository`, device-only
///   (`pending_estimates.json`), estimating → ready → reviewed or
///   discarded, gone after `pendingEstimateLifetime`.
/// - While one runs: `FoodBackgroundWork` keeps Steady running briefly
///   after it leaves the screen, and `FoodEstimateNotifications` says it's
///   ready when Steady isn't on screen (#231).
/// - Photos (#230): `FoodPhotoSource` (the camera permission and the
///   system photo picker), `FoodPhotoShrinker` (to `foodPhotoSize`, a
///   JPEG with no metadata) and `FoodPhotoStore` (a photo waits in caches
///   only until its estimate is back); `FoodPhotoFailure`s.
/// - Consent: `FoodEstimateConsent` (the screen's copy and its version) and
///   `FoodEstimateConsentRepository`, device-only
///   (`food_estimate_consent.json`). One consent covers photos and
///   descriptions; nothing is estimated without it (App Store 5.1.2).
/// - Free ways to log (no model call, no consent, no limit): reading a
///   Nutrition Facts panel on the iPhone (`LabelReader`, giving a
///   `NutritionLabel`; #239), then `foodForServings`; and scanning a barcode
///   (`BarcodeScanner`) and looking it up in Open Food Facts
///   (`ProductLookup`, giving a `FoodProduct`; #238), then `productFood`.
///   Camera problems are `FoodCameraFailure`s; lookups fail with a
///   `ProductLookupFailure`. Searching Open Food Facts by name
///   (`FoodSearch`, giving `FoodSearchHit`s, #285) leads to the same
///   lookup; saved and recent foods are matched on the phone
///   (`foodNameMatches`).
///
/// - Saved and recent foods (#237): `SavedFood` and `SavedFoodRepository`,
///   device-only (`saved_foods.json`); `RecentFood`, read back from Health
///   by `ReadRecentFoods` and never stored; logged again in one tap at a
///   `FoodPortion` (`foodPortionOf`).
///
/// - My meals (#367): `Meal` and `MealRepository`, device-only
///   (`meals.json`); logged in one tap at a `FoodPortion`, written to
///   Health with the meal's name and id as metadata
///   (`FoodLogRepository.saveMeal`).
///
/// `package:food_log_domain/testing.dart` has in-memory stand-ins.
library;

export 'src/food_camera.dart';
export 'src/food_entry.dart';
export 'src/food_estimate.dart';
export 'src/food_estimate_consent.dart';
export 'src/food_estimate_failures.dart';
export 'src/food_estimate_notifications.dart';
export 'src/food_estimate_request.dart';
export 'src/food_estimator.dart';
export 'src/food_log_failures.dart';
export 'src/food_log_repository.dart';
export 'src/food_photo.dart';
export 'src/food_portion.dart';
export 'src/food_product.dart';
export 'src/food_search.dart';
export 'src/food_widget.dart';
export 'src/meal.dart';
export 'src/meal_repository.dart';
export 'src/nutrition_label.dart';
export 'src/pending_estimate.dart';
export 'src/pending_estimate_repository.dart';
export 'src/pending_estimate_rules.dart';
export 'src/product_lookup.dart';
export 'src/recent_foods.dart';
export 'src/saved_food.dart';
export 'src/saved_food_repository.dart';

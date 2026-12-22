/// Food logging's data layer (iPhone only).
///
/// - `HostedFoodEstimator`: estimates from Steady's proxy
///   (`jnnabugwu/steady-backend`, `POST /api/food/estimate`) over
///   `steady_proxy`'s `SteadyProxyClient`, shared with the coach. The answer
///   is read through `FoodEstimateResponseDto` (freezed +
///   json_serializable), which drops unusable items.
/// - `HealthFoodLogRepository`: the food log is Apple Health, written and
///   read through `health_sync`'s `HealthKitRepository`.
/// - `FilePendingEstimateRepository`: meals waiting for their estimate, in
///   `pending_estimates.json` on this iPhone only. Never SwiftData or
///   CloudKit, never synced (CLAUDE.md §7).
/// - `FileFoodEstimateConsentRepository`: whether the person agreed to what
///   an estimate sends, in `food_estimate_consent.json` on this iPhone only,
///   like the coach's consent.
/// - `MethodChannelLabelReader`: reads a Nutrition Facts panel (#239) with
///   the camera and Vision on the iPhone (`steady/label_reader`), then
///   `parseNutritionLabel`, pure Dart. The photo never leaves the phone.
/// - `MethodChannelBarcodeScanner`: scans a product's barcode (#238) with
///   VisionKit on the iPhone (`steady/barcode`); only the digits come back.
/// - `OpenFoodFactsProductLookup`: looks the barcode up in Open Food Facts
///   (API v2), straight from the iPhone, read through
///   `OpenFoodFactsReplyDto` (freezed + json_serializable).
/// - `MethodChannelFoodEstimateNotifications` and
///   `MethodChannelBackgroundWork`: the ready notification and the
///   background task an estimate runs under (#231), over the
///   `steady/food_estimates` channel.
/// - Photos (#230): `ImageFoodPhotoShrinker` (Dart, on another isolate:
///   upright, `foodPhotoSize`, a JPEG with no metadata),
///   `FileFoodPhotoStore` (`food_photos/` in caches, excluded from backups)
///   and `MethodChannelFoodPhotoSource` (the camera permission and the
///   system photo picker, over `steady/food_photo`).
///
/// - `FileSavedFoodRepository`: the foods the person saved to log again in
///   one tap (#237), in `saved_foods.json` on this iPhone only. Never
///   SwiftData or CloudKit, never synced (CLAUDE.md §7).
///
/// - `FileMealRepository`: the meals the person saved to log again in one
///   tap (My meals, #367), in `meals.json` on this iPhone only. Never
///   SwiftData or CloudKit, never synced (CLAUDE.md §7).
///
/// `package:food_log_data/testing/...` has the contracts every
/// `FoodLogRepository`, `PendingEstimateRepository` and
/// `SavedFoodRepository` and `MealRepository` share; this package
/// runs them against its implementations and the domain's in-memory ones.
library;

export 'src/file_food_estimate_consent_repository.dart';
export 'src/file_food_photo_store.dart';
export 'src/file_meal_repository.dart';
export 'src/file_pending_estimate_repository.dart';
export 'src/file_saved_food_repository.dart';
export 'src/food_estimate_channel.dart';
export 'src/food_estimate_dto.dart';
export 'src/food_photo_channel.dart';
export 'src/food_proxy_wire.dart';
export 'src/health_food_log_repository.dart';
export 'src/hosted_food_estimator.dart';
export 'src/image_food_photo_shrinker.dart';
export 'src/meals_json.dart'
    show decodeMealsFile, encodeMealsFile, mealsFileVersion;
export 'src/method_channel_barcode_scanner.dart';
export 'src/method_channel_food_widget.dart';
export 'src/method_channel_label_reader.dart';
export 'src/nutrition_label_parser.dart';
export 'src/open_food_facts_dto.dart';
export 'src/open_food_facts_food_search.dart';
export 'src/open_food_facts_product_lookup.dart';
export 'src/open_food_facts_search_dto.dart';
export 'src/pending_estimates_json.dart'
    show
        decodePendingEstimatesFile,
        encodePendingEstimatesFile,
        pendingEstimatesFileVersion;
export 'src/saved_foods_json.dart'
    show decodeSavedFoodsFile, encodeSavedFoodsFile, savedFoodsFileVersion;

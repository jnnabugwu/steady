/// In-memory stand-ins for the food log's interfaces, for tests of anything
/// built on them (`food_log_presentation`, `app/`). Test-only: never import
/// it from `lib/src/`.
///
/// `InMemoryFoodLogRepository`, `InMemoryPendingEstimateRepository`,
/// `InMemoryMealRepository` and `InMemorySavedFoodRepository` run through
/// the same contracts as the real implementations (`package:food_log_data/testing/...`), so they behave
/// like them by construction. `FakeFoodEstimator` answers what a test scripts.
/// `InMemoryFoodEstimateConsentRepository` holds the consent answer and
/// records every call. `FakeLabelReader` answers what a test scripts, in
/// place of the camera, and so do `FakeBarcodeScanner` and
/// `FakeProductLookup` for a barcode (#238), and `FakeFoodSearch` for a
/// search by name (#285). `FakeFoodEstimateNotifications`
/// behaves like iOS's notification center (one permission sheet per install,
/// no posting without permission); `FakeFoodBackgroundWork` records each task.
/// `FakeFoodPhotoSource` behaves like iOS's camera permission (one sheet
/// per install, which may say denied before it's shown) and picker;
/// `InMemoryFoodPhotoStore` keeps photos with a clock.
library;

export 'testing/fake_barcode_lookup.dart';
export 'testing/fake_food_estimate_notifications.dart';
export 'testing/fake_food_estimator.dart';
export 'testing/fake_food_photo_source.dart';
export 'testing/fake_food_search.dart';
export 'testing/fake_food_widget.dart';
export 'testing/fake_label_reader.dart';
export 'testing/in_memory_food_estimate_consent_repository.dart';
export 'testing/in_memory_food_log_repository.dart';
export 'testing/in_memory_food_photo_store.dart';
export 'testing/in_memory_meal_repository.dart';
export 'testing/in_memory_pending_estimate_repository.dart';
export 'testing/in_memory_saved_food_repository.dart';

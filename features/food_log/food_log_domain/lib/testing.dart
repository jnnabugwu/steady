/// In-memory stand-ins for the food log's interfaces, for tests of anything
/// built on them (`food_log_presentation`, `app/`). Test-only: never import
/// it from `lib/src/`.
///
/// `InMemoryFoodLogRepository` and `InMemoryPendingEstimateRepository` run
/// through the same contracts as the real implementations
/// (`package:food_log_data/testing/...`), so they behave like them by
/// construction. `FakeFoodEstimator` answers what a test scripts.
/// `InMemoryFoodEstimateConsentRepository` holds the consent answer and
/// records every call. `FakeLabelReader` answers what a test scripts, in
/// place of the camera, and so do `FakeBarcodeScanner` and
/// `FakeProductLookup` for a barcode (#238).
library;

export 'testing/fake_barcode_lookup.dart';
export 'testing/fake_food_estimator.dart';
export 'testing/fake_label_reader.dart';
export 'testing/in_memory_food_estimate_consent_repository.dart';
export 'testing/in_memory_food_log_repository.dart';
export 'testing/in_memory_pending_estimate_repository.dart';

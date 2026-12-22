// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this device has food logging at all: `true` on iOS only.
///
/// A platform fact, not whether an estimate can run right now (consent, a
/// configured proxy, a verifiable iPhone, the subscription), which the
/// estimator checks itself. `false` by default; `app/lib/providers.dart`
/// sets it from the platform (`appProviderOverridesFor(isIOS: ...)`), so
/// tests can cover both. Where it's `false` (the parked Mac) nothing reads
/// the providers below, which stay unbound.
///
/// `keepAlive`: a constant for the app's lifetime.

@ProviderFor(foodLogSupportAvailable)
final foodLogSupportAvailableProvider = FoodLogSupportAvailableProvider._();

/// Whether this device has food logging at all: `true` on iOS only.
///
/// A platform fact, not whether an estimate can run right now (consent, a
/// configured proxy, a verifiable iPhone, the subscription), which the
/// estimator checks itself. `false` by default; `app/lib/providers.dart`
/// sets it from the platform (`appProviderOverridesFor(isIOS: ...)`), so
/// tests can cover both. Where it's `false` (the parked Mac) nothing reads
/// the providers below, which stay unbound.
///
/// `keepAlive`: a constant for the app's lifetime.

final class FoodLogSupportAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this device has food logging at all: `true` on iOS only.
  ///
  /// A platform fact, not whether an estimate can run right now (consent, a
  /// configured proxy, a verifiable iPhone, the subscription), which the
  /// estimator checks itself. `false` by default; `app/lib/providers.dart`
  /// sets it from the platform (`appProviderOverridesFor(isIOS: ...)`), so
  /// tests can cover both. Where it's `false` (the parked Mac) nothing reads
  /// the providers below, which stay unbound.
  ///
  /// `keepAlive`: a constant for the app's lifetime.
  FoodLogSupportAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodLogSupportAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodLogSupportAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return foodLogSupportAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$foodLogSupportAvailableHash() =>
    r'66f9bd0634db62cc1e9017a67771e08e4e36360d';

/// The food log, which is Apple Health (`HealthFoodLogRepository` in
/// `food_log_data`, over the app's one Health source).
///
/// Typed against the domain interface only: this package never depends on
/// `food_log_data` (CLAUDE.md §3). `app/lib/providers.dart` binds it on iOS
/// only; on macOS it stays unbound, so a Mac path that reads it fails
/// loudly. Tests override it (`InMemoryFoodLogRepository`). Reading it
/// without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(foodLogRepository)
final foodLogRepositoryProvider = FoodLogRepositoryProvider._();

/// The food log, which is Apple Health (`HealthFoodLogRepository` in
/// `food_log_data`, over the app's one Health source).
///
/// Typed against the domain interface only: this package never depends on
/// `food_log_data` (CLAUDE.md §3). `app/lib/providers.dart` binds it on iOS
/// only; on macOS it stays unbound, so a Mac path that reads it fails
/// loudly. Tests override it (`InMemoryFoodLogRepository`). Reading it
/// without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

final class FoodLogRepositoryProvider
    extends
        $FunctionalProvider<
          FoodLogRepository,
          FoodLogRepository,
          FoodLogRepository
        >
    with $Provider<FoodLogRepository> {
  /// The food log, which is Apple Health (`HealthFoodLogRepository` in
  /// `food_log_data`, over the app's one Health source).
  ///
  /// Typed against the domain interface only: this package never depends on
  /// `food_log_data` (CLAUDE.md §3). `app/lib/providers.dart` binds it on iOS
  /// only; on macOS it stays unbound, so a Mac path that reads it fails
  /// loudly. Tests override it (`InMemoryFoodLogRepository`). Reading it
  /// without an override throws.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  FoodLogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodLogRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodLogRepositoryHash();

  @$internal
  @override
  $ProviderElement<FoodLogRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FoodLogRepository create(Ref ref) {
    return foodLogRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodLogRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodLogRepository>(value),
    );
  }
}

String _$foodLogRepositoryHash() => r'85c8f276d85960c2dbd340c2868687cd5439917d';

/// Estimates from words or a photo: Claude, behind Steady's proxy
/// (`HostedFoodEstimator` in `food_log_data`, over the app's one
/// `SteadyProxyClient`).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeFoodEstimator`). Reading it without an override throws.
///
/// `keepAlive`: cheap; the transport it holds is app-scoped already (D6).

@ProviderFor(foodEstimator)
final foodEstimatorProvider = FoodEstimatorProvider._();

/// Estimates from words or a photo: Claude, behind Steady's proxy
/// (`HostedFoodEstimator` in `food_log_data`, over the app's one
/// `SteadyProxyClient`).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeFoodEstimator`). Reading it without an override throws.
///
/// `keepAlive`: cheap; the transport it holds is app-scoped already (D6).

final class FoodEstimatorProvider
    extends $FunctionalProvider<FoodEstimator, FoodEstimator, FoodEstimator>
    with $Provider<FoodEstimator> {
  /// Estimates from words or a photo: Claude, behind Steady's proxy
  /// (`HostedFoodEstimator` in `food_log_data`, over the app's one
  /// `SteadyProxyClient`).
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`FakeFoodEstimator`). Reading it without an override throws.
  ///
  /// `keepAlive`: cheap; the transport it holds is app-scoped already (D6).
  FoodEstimatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodEstimatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodEstimatorHash();

  @$internal
  @override
  $ProviderElement<FoodEstimator> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FoodEstimator create(Ref ref) {
    return foodEstimator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodEstimator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodEstimator>(value),
    );
  }
}

String _$foodEstimatorHash() => r'e5a74c3bec0b2f729d708b122639d4518a393762';

/// Reads a Nutrition Facts label with the iPhone's camera and Vision, on
/// the iPhone (#239; `MethodChannelLabelReader` in `food_log_data`). Free:
/// the photo and its text aren't sent anywhere.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeLabelReader`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(labelReader)
final labelReaderProvider = LabelReaderProvider._();

/// Reads a Nutrition Facts label with the iPhone's camera and Vision, on
/// the iPhone (#239; `MethodChannelLabelReader` in `food_log_data`). Free:
/// the photo and its text aren't sent anywhere.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeLabelReader`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

final class LabelReaderProvider
    extends $FunctionalProvider<LabelReader, LabelReader, LabelReader>
    with $Provider<LabelReader> {
  /// Reads a Nutrition Facts label with the iPhone's camera and Vision, on
  /// the iPhone (#239; `MethodChannelLabelReader` in `food_log_data`). Free:
  /// the photo and its text aren't sent anywhere.
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`FakeLabelReader`). Reading it without an override throws.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  LabelReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'labelReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$labelReaderHash();

  @$internal
  @override
  $ProviderElement<LabelReader> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LabelReader create(Ref ref) {
    return labelReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LabelReader value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LabelReader>(value),
    );
  }
}

String _$labelReaderHash() => r'e9093a8b07884d51d3b654343080db0b89e48029';

/// Scans a product's barcode with VisionKit on the iPhone (#238):
/// `MethodChannelBarcodeScanner` on `steady/barcode`. Only the digits come
/// back.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeBarcodeScanner`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(barcodeScanner)
final barcodeScannerProvider = BarcodeScannerProvider._();

/// Scans a product's barcode with VisionKit on the iPhone (#238):
/// `MethodChannelBarcodeScanner` on `steady/barcode`. Only the digits come
/// back.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeBarcodeScanner`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

final class BarcodeScannerProvider
    extends $FunctionalProvider<BarcodeScanner, BarcodeScanner, BarcodeScanner>
    with $Provider<BarcodeScanner> {
  /// Scans a product's barcode with VisionKit on the iPhone (#238):
  /// `MethodChannelBarcodeScanner` on `steady/barcode`. Only the digits come
  /// back.
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`FakeBarcodeScanner`). Reading it without an override throws.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  BarcodeScannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'barcodeScannerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$barcodeScannerHash();

  @$internal
  @override
  $ProviderElement<BarcodeScanner> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BarcodeScanner create(Ref ref) {
    return barcodeScanner(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BarcodeScanner value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BarcodeScanner>(value),
    );
  }
}

String _$barcodeScannerHash() => r'd8a78eccb726a41f64df75ec53ae57c76071e140';

/// Looks a barcode up in Open Food Facts, straight from the iPhone (#238):
/// `OpenFoodFactsProductLookup`. It sends the barcode's number plus the
/// request's usual metadata (a User-Agent naming Steady, and the IP address
/// any server sees), with no account or identifier.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeProductLookup`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(productLookup)
final productLookupProvider = ProductLookupProvider._();

/// Looks a barcode up in Open Food Facts, straight from the iPhone (#238):
/// `OpenFoodFactsProductLookup`. It sends the barcode's number plus the
/// request's usual metadata (a User-Agent naming Steady, and the IP address
/// any server sees), with no account or identifier.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeProductLookup`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

final class ProductLookupProvider
    extends $FunctionalProvider<ProductLookup, ProductLookup, ProductLookup>
    with $Provider<ProductLookup> {
  /// Looks a barcode up in Open Food Facts, straight from the iPhone (#238):
  /// `OpenFoodFactsProductLookup`. It sends the barcode's number plus the
  /// request's usual metadata (a User-Agent naming Steady, and the IP address
  /// any server sees), with no account or identifier.
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`FakeProductLookup`). Reading it without an override throws.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ProductLookupProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'productLookupProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$productLookupHash();

  @$internal
  @override
  $ProviderElement<ProductLookup> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ProductLookup create(Ref ref) {
    return productLookup(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProductLookup value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProductLookup>(value),
    );
  }
}

String _$productLookupHash() => r'84fab392875edc7aeb39ce6d279d2cdad5f8c65a';

/// Searches Open Food Facts by name, straight from the iPhone (#285):
/// `OpenFoodFactsFoodSearch`. It sends the typed text, only when the person
/// submits it, plus the request's usual metadata (a User-Agent naming
/// Steady, and the IP address any server sees), with no account or
/// identifier.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeFoodSearch`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(foodSearch)
final foodSearchProvider = FoodSearchProvider._();

/// Searches Open Food Facts by name, straight from the iPhone (#285):
/// `OpenFoodFactsFoodSearch`. It sends the typed text, only when the person
/// submits it, plus the request's usual metadata (a User-Agent naming
/// Steady, and the IP address any server sees), with no account or
/// identifier.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeFoodSearch`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).

final class FoodSearchProvider
    extends $FunctionalProvider<FoodSearch, FoodSearch, FoodSearch>
    with $Provider<FoodSearch> {
  /// Searches Open Food Facts by name, straight from the iPhone (#285):
  /// `OpenFoodFactsFoodSearch`. It sends the typed text, only when the person
  /// submits it, plus the request's usual metadata (a User-Agent naming
  /// Steady, and the IP address any server sees), with no account or
  /// identifier.
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`FakeFoodSearch`). Reading it without an override throws.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  FoodSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodSearchHash();

  @$internal
  @override
  $ProviderElement<FoodSearch> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FoodSearch create(Ref ref) {
    return foodSearch(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodSearch value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodSearch>(value),
    );
  }
}

String _$foodSearchHash() => r'8dd1b5f7b42ec08e16b665c4a644d2b20f146450';

/// Meals whose estimates run in the background (#231), kept on this iPhone
/// only (`FilePendingEstimateRepository`, `pending_estimates.json`; never
/// synced, CLAUDE.md §7).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`InMemoryPendingEstimateRepository`). Reading it without an override
/// throws.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

@ProviderFor(pendingEstimateRepository)
final pendingEstimateRepositoryProvider = PendingEstimateRepositoryProvider._();

/// Meals whose estimates run in the background (#231), kept on this iPhone
/// only (`FilePendingEstimateRepository`, `pending_estimates.json`; never
/// synced, CLAUDE.md §7).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`InMemoryPendingEstimateRepository`). Reading it without an override
/// throws.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

final class PendingEstimateRepositoryProvider
    extends
        $FunctionalProvider<
          PendingEstimateRepository,
          PendingEstimateRepository,
          PendingEstimateRepository
        >
    with $Provider<PendingEstimateRepository> {
  /// Meals whose estimates run in the background (#231), kept on this iPhone
  /// only (`FilePendingEstimateRepository`, `pending_estimates.json`; never
  /// synced, CLAUDE.md §7).
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`InMemoryPendingEstimateRepository`). Reading it without an override
  /// throws.
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes
  /// (D6).
  PendingEstimateRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingEstimateRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingEstimateRepositoryHash();

  @$internal
  @override
  $ProviderElement<PendingEstimateRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PendingEstimateRepository create(Ref ref) {
    return pendingEstimateRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PendingEstimateRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PendingEstimateRepository>(value),
    );
  }
}

String _$pendingEstimateRepositoryHash() =>
    r'c203b4ff1eb78bdcdf44eab9d1422cb160f92623';

/// The foods the person saved to log again in one tap (#237), kept on this
/// iPhone only (`FileSavedFoodRepository`, `saved_foods.json`; never
/// synced, CLAUDE.md §7).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`InMemorySavedFoodRepository`). Reading it without an override throws.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

@ProviderFor(savedFoodRepository)
final savedFoodRepositoryProvider = SavedFoodRepositoryProvider._();

/// The foods the person saved to log again in one tap (#237), kept on this
/// iPhone only (`FileSavedFoodRepository`, `saved_foods.json`; never
/// synced, CLAUDE.md §7).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`InMemorySavedFoodRepository`). Reading it without an override throws.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

final class SavedFoodRepositoryProvider
    extends
        $FunctionalProvider<
          SavedFoodRepository,
          SavedFoodRepository,
          SavedFoodRepository
        >
    with $Provider<SavedFoodRepository> {
  /// The foods the person saved to log again in one tap (#237), kept on this
  /// iPhone only (`FileSavedFoodRepository`, `saved_foods.json`; never
  /// synced, CLAUDE.md §7).
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`InMemorySavedFoodRepository`). Reading it without an override throws.
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes
  /// (D6).
  SavedFoodRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedFoodRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedFoodRepositoryHash();

  @$internal
  @override
  $ProviderElement<SavedFoodRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SavedFoodRepository create(Ref ref) {
    return savedFoodRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavedFoodRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavedFoodRepository>(value),
    );
  }
}

String _$savedFoodRepositoryHash() =>
    r'6230331b80ff1cdae117a4d418b80e2477a1bf09';

/// The meals the person saved to log again in one tap (My meals, #367),
/// kept on this iPhone only (`FileMealRepository`, `meals.json`; never
/// synced, CLAUDE.md §7).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`InMemoryMealRepository`). Reading it without an override throws.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

@ProviderFor(mealRepository)
final mealRepositoryProvider = MealRepositoryProvider._();

/// The meals the person saved to log again in one tap (My meals, #367),
/// kept on this iPhone only (`FileMealRepository`, `meals.json`; never
/// synced, CLAUDE.md §7).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`InMemoryMealRepository`). Reading it without an override throws.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

final class MealRepositoryProvider
    extends $FunctionalProvider<MealRepository, MealRepository, MealRepository>
    with $Provider<MealRepository> {
  /// The meals the person saved to log again in one tap (My meals, #367),
  /// kept on this iPhone only (`FileMealRepository`, `meals.json`; never
  /// synced, CLAUDE.md §7).
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only. Tests override it
  /// (`InMemoryMealRepository`). Reading it without an override throws.
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes
  /// (D6).
  MealRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mealRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mealRepositoryHash();

  @$internal
  @override
  $ProviderElement<MealRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MealRepository create(Ref ref) {
    return mealRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MealRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MealRepository>(value),
    );
  }
}

String _$mealRepositoryHash() => r'feda9c73fd4a43303cbe33a80205152e009a3bc4';

/// Where the person's agreement to what an estimate sends is kept
/// (`FoodEstimateConsentRepository`), or `null` where it isn't bound, which
/// reads as "not given" (`foodEstimateConsentGivenProvider`).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only, to the device-only file
/// store (`FileFoodEstimateConsentRepository`,
/// `food_estimate_consent.json`). Never synced (CLAUDE.md §7). Tests
/// override it (`InMemoryFoodEstimateConsentRepository`).
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

@ProviderFor(foodEstimateConsentRepository)
final foodEstimateConsentRepositoryProvider =
    FoodEstimateConsentRepositoryProvider._();

/// Where the person's agreement to what an estimate sends is kept
/// (`FoodEstimateConsentRepository`), or `null` where it isn't bound, which
/// reads as "not given" (`foodEstimateConsentGivenProvider`).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only, to the device-only file
/// store (`FileFoodEstimateConsentRepository`,
/// `food_estimate_consent.json`). Never synced (CLAUDE.md §7). Tests
/// override it (`InMemoryFoodEstimateConsentRepository`).
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

final class FoodEstimateConsentRepositoryProvider
    extends
        $FunctionalProvider<
          FoodEstimateConsentRepository?,
          FoodEstimateConsentRepository?,
          FoodEstimateConsentRepository?
        >
    with $Provider<FoodEstimateConsentRepository?> {
  /// Where the person's agreement to what an estimate sends is kept
  /// (`FoodEstimateConsentRepository`), or `null` where it isn't bound, which
  /// reads as "not given" (`foodEstimateConsentGivenProvider`).
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only, to the device-only file
  /// store (`FileFoodEstimateConsentRepository`,
  /// `food_estimate_consent.json`). Never synced (CLAUDE.md §7). Tests
  /// override it (`InMemoryFoodEstimateConsentRepository`).
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes
  /// (D6).
  FoodEstimateConsentRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodEstimateConsentRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodEstimateConsentRepositoryHash();

  @$internal
  @override
  $ProviderElement<FoodEstimateConsentRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FoodEstimateConsentRepository? create(Ref ref) {
    return foodEstimateConsentRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodEstimateConsentRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodEstimateConsentRepository?>(
        value,
      ),
    );
  }
}

String _$foodEstimateConsentRepositoryHash() =>
    r'fc513b62a9d007a606d9309045fdecfb7ff2a830';

/// On-device speech-to-text for describing a meal (#201), or `null` where
/// there's none (the Mac, and tests that don't override it): then the mic
/// isn't shown and typing works the same.
///
/// Typed against `speech_domain` only. `app/lib/providers.dart` binds it to
/// the app's one `speechRecognizerProvider`, never a second instance: that
/// one holds the only session that may be listening.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

@ProviderFor(foodSpeechRecognizer)
final foodSpeechRecognizerProvider = FoodSpeechRecognizerProvider._();

/// On-device speech-to-text for describing a meal (#201), or `null` where
/// there's none (the Mac, and tests that don't override it): then the mic
/// isn't shown and typing works the same.
///
/// Typed against `speech_domain` only. `app/lib/providers.dart` binds it to
/// the app's one `speechRecognizerProvider`, never a second instance: that
/// one holds the only session that may be listening.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

final class FoodSpeechRecognizerProvider
    extends
        $FunctionalProvider<
          SpeechRecognizer?,
          SpeechRecognizer?,
          SpeechRecognizer?
        >
    with $Provider<SpeechRecognizer?> {
  /// On-device speech-to-text for describing a meal (#201), or `null` where
  /// there's none (the Mac, and tests that don't override it): then the mic
  /// isn't shown and typing works the same.
  ///
  /// Typed against `speech_domain` only. `app/lib/providers.dart` binds it to
  /// the app's one `speechRecognizerProvider`, never a second instance: that
  /// one holds the only session that may be listening.
  ///
  /// `keepAlive`: a constant for the app's lifetime (D6).
  FoodSpeechRecognizerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodSpeechRecognizerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodSpeechRecognizerHash();

  @$internal
  @override
  $ProviderElement<SpeechRecognizer?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SpeechRecognizer? create(Ref ref) {
    return foodSpeechRecognizer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SpeechRecognizer? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SpeechRecognizer?>(value),
    );
  }
}

String _$foodSpeechRecognizerHash() =>
    r'353c92315c8e2af3e5a52b6ddea9ff2c342e6cbf';

/// "Now", for the food screens: the time a meal defaults to, what counts as
/// today and yesterday, and the latest time one may be saved at. Tests
/// override it with a fixed clock.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

@ProviderFor(foodLogClock)
final foodLogClockProvider = FoodLogClockProvider._();

/// "Now", for the food screens: the time a meal defaults to, what counts as
/// today and yesterday, and the latest time one may be saved at. Tests
/// override it with a fixed clock.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

final class FoodLogClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// "Now", for the food screens: the time a meal defaults to, what counts as
  /// today and yesterday, and the latest time one may be saved at. Tests
  /// override it with a fixed clock.
  ///
  /// `keepAlive`: a constant for the app's lifetime (D6).
  FoodLogClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodLogClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodLogClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return foodLogClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$foodLogClockHash() => r'59bb760f1e4d97b161c3d951f3a86635bbaaeda6';

/// The notification that says an estimate is ready while Steady isn't on
/// screen, and the taps on it (#231), or `null` where there's none (the
/// Mac, and tests that don't override it): then a result that comes back
/// in the background just waits in its row.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only
/// (`MethodChannelFoodEstimateNotifications`). Tests override it
/// (`FakeFoodEstimateNotifications`).
///
/// `keepAlive`: it holds the channel's listener for taps (D6).

@ProviderFor(foodEstimateNotifications)
final foodEstimateNotificationsProvider = FoodEstimateNotificationsProvider._();

/// The notification that says an estimate is ready while Steady isn't on
/// screen, and the taps on it (#231), or `null` where there's none (the
/// Mac, and tests that don't override it): then a result that comes back
/// in the background just waits in its row.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only
/// (`MethodChannelFoodEstimateNotifications`). Tests override it
/// (`FakeFoodEstimateNotifications`).
///
/// `keepAlive`: it holds the channel's listener for taps (D6).

final class FoodEstimateNotificationsProvider
    extends
        $FunctionalProvider<
          FoodEstimateNotifications?,
          FoodEstimateNotifications?,
          FoodEstimateNotifications?
        >
    with $Provider<FoodEstimateNotifications?> {
  /// The notification that says an estimate is ready while Steady isn't on
  /// screen, and the taps on it (#231), or `null` where there's none (the
  /// Mac, and tests that don't override it): then a result that comes back
  /// in the background just waits in its row.
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only
  /// (`MethodChannelFoodEstimateNotifications`). Tests override it
  /// (`FakeFoodEstimateNotifications`).
  ///
  /// `keepAlive`: it holds the channel's listener for taps (D6).
  FoodEstimateNotificationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodEstimateNotificationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodEstimateNotificationsHash();

  @$internal
  @override
  $ProviderElement<FoodEstimateNotifications?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FoodEstimateNotifications? create(Ref ref) {
    return foodEstimateNotifications(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodEstimateNotifications? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodEstimateNotifications?>(value),
    );
  }
}

String _$foodEstimateNotificationsHash() =>
    r'b98bae86dc9d50c281560c27471b89c42594af32';

/// The Lock Screen widget's hand-off (#234): today's totals, written for the
/// widget extension to read (`MethodChannelFoodWidget`, `steady/food_widget`),
/// or `null` where there's no widget (the Mac, and tests that don't override
/// it). Typed against the domain interface only (CLAUDE.md §3).

@ProviderFor(foodWidget)
final foodWidgetProvider = FoodWidgetProvider._();

/// The Lock Screen widget's hand-off (#234): today's totals, written for the
/// widget extension to read (`MethodChannelFoodWidget`, `steady/food_widget`),
/// or `null` where there's no widget (the Mac, and tests that don't override
/// it). Typed against the domain interface only (CLAUDE.md §3).

final class FoodWidgetProvider
    extends $FunctionalProvider<FoodWidget?, FoodWidget?, FoodWidget?>
    with $Provider<FoodWidget?> {
  /// The Lock Screen widget's hand-off (#234): today's totals, written for the
  /// widget extension to read (`MethodChannelFoodWidget`, `steady/food_widget`),
  /// or `null` where there's no widget (the Mac, and tests that don't override
  /// it). Typed against the domain interface only (CLAUDE.md §3).
  FoodWidgetProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodWidgetProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodWidgetHash();

  @$internal
  @override
  $ProviderElement<FoodWidget?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FoodWidget? create(Ref ref) {
    return foodWidget(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodWidget? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodWidget?>(value),
    );
  }
}

String _$foodWidgetHash() => r'52726f481b78a795732d1d0a39ce6ea9eddbf412';

/// The background task an estimate's request runs under, so it can come
/// back after Steady leaves the screen (#231), or `null` to run it as is
/// (the Mac, and tests that don't override it).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only
/// (`MethodChannelBackgroundWork`). Tests override it
/// (`FakeFoodBackgroundWork`).
///
/// `keepAlive`: a constant for the app's lifetime (D6).

@ProviderFor(foodBackgroundWork)
final foodBackgroundWorkProvider = FoodBackgroundWorkProvider._();

/// The background task an estimate's request runs under, so it can come
/// back after Steady leaves the screen (#231), or `null` to run it as is
/// (the Mac, and tests that don't override it).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only
/// (`MethodChannelBackgroundWork`). Tests override it
/// (`FakeFoodBackgroundWork`).
///
/// `keepAlive`: a constant for the app's lifetime (D6).

final class FoodBackgroundWorkProvider
    extends
        $FunctionalProvider<
          FoodBackgroundWork?,
          FoodBackgroundWork?,
          FoodBackgroundWork?
        >
    with $Provider<FoodBackgroundWork?> {
  /// The background task an estimate's request runs under, so it can come
  /// back after Steady leaves the screen (#231), or `null` to run it as is
  /// (the Mac, and tests that don't override it).
  ///
  /// Typed against the domain interface only (CLAUDE.md §3).
  /// `app/lib/providers.dart` binds it on iOS only
  /// (`MethodChannelBackgroundWork`). Tests override it
  /// (`FakeFoodBackgroundWork`).
  ///
  /// `keepAlive`: a constant for the app's lifetime (D6).
  FoodBackgroundWorkProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodBackgroundWorkProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodBackgroundWorkHash();

  @$internal
  @override
  $ProviderElement<FoodBackgroundWork?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FoodBackgroundWork? create(Ref ref) {
    return foodBackgroundWork(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodBackgroundWork? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodBackgroundWork?>(value),
    );
  }
}

String _$foodBackgroundWorkHash() =>
    r'890a0807286e4c93bc02e40e1358261c5d63e38e';

/// Whether Steady is on screen right now: an estimate that comes back then
/// gets the in-app banner, and otherwise the notification (#231). Reads
/// the app's lifecycle by default; tests override it.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

@ProviderFor(foodAppOnScreen)
final foodAppOnScreenProvider = FoodAppOnScreenProvider._();

/// Whether Steady is on screen right now: an estimate that comes back then
/// gets the in-app banner, and otherwise the notification (#231). Reads
/// the app's lifecycle by default; tests override it.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

final class FoodAppOnScreenProvider
    extends
        $FunctionalProvider<bool Function(), bool Function(), bool Function()>
    with $Provider<bool Function()> {
  /// Whether Steady is on screen right now: an estimate that comes back then
  /// gets the in-app banner, and otherwise the notification (#231). Reads
  /// the app's lifecycle by default; tests override it.
  ///
  /// `keepAlive`: a constant for the app's lifetime (D6).
  FoodAppOnScreenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodAppOnScreenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodAppOnScreenHash();

  @$internal
  @override
  $ProviderElement<bool Function()> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool Function() create(Ref ref) {
    return foodAppOnScreen(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool Function()>(value),
    );
  }
}

String _$foodAppOnScreenHash() => r'a510edf45529a1dc2a49f29bb10398cea4833312';

/// Snap a photo (#230): the camera permission and the system photo picker.
/// Bound on iOS only (`steady/food_photo`); `null` means no photos here.
///
/// `keepAlive`: stateless and cheap (D6).

@ProviderFor(foodPhotoSource)
final foodPhotoSourceProvider = FoodPhotoSourceProvider._();

/// Snap a photo (#230): the camera permission and the system photo picker.
/// Bound on iOS only (`steady/food_photo`); `null` means no photos here.
///
/// `keepAlive`: stateless and cheap (D6).

final class FoodPhotoSourceProvider
    extends
        $FunctionalProvider<
          FoodPhotoSource?,
          FoodPhotoSource?,
          FoodPhotoSource?
        >
    with $Provider<FoodPhotoSource?> {
  /// Snap a photo (#230): the camera permission and the system photo picker.
  /// Bound on iOS only (`steady/food_photo`); `null` means no photos here.
  ///
  /// `keepAlive`: stateless and cheap (D6).
  FoodPhotoSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodPhotoSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodPhotoSourceHash();

  @$internal
  @override
  $ProviderElement<FoodPhotoSource?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FoodPhotoSource? create(Ref ref) {
    return foodPhotoSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodPhotoSource? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodPhotoSource?>(value),
    );
  }
}

String _$foodPhotoSourceHash() => r'a25402a8a1f6afd0037820732985776f0f47c47b';

/// Shrinks a meal photo before it's kept or sent (#230). Bound on iOS only.
///
/// `keepAlive`: stateless and cheap (D6).

@ProviderFor(foodPhotoShrinker)
final foodPhotoShrinkerProvider = FoodPhotoShrinkerProvider._();

/// Shrinks a meal photo before it's kept or sent (#230). Bound on iOS only.
///
/// `keepAlive`: stateless and cheap (D6).

final class FoodPhotoShrinkerProvider
    extends
        $FunctionalProvider<
          FoodPhotoShrinker?,
          FoodPhotoShrinker?,
          FoodPhotoShrinker?
        >
    with $Provider<FoodPhotoShrinker?> {
  /// Shrinks a meal photo before it's kept or sent (#230). Bound on iOS only.
  ///
  /// `keepAlive`: stateless and cheap (D6).
  FoodPhotoShrinkerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodPhotoShrinkerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodPhotoShrinkerHash();

  @$internal
  @override
  $ProviderElement<FoodPhotoShrinker?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FoodPhotoShrinker? create(Ref ref) {
    return foodPhotoShrinker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodPhotoShrinker? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodPhotoShrinker?>(value),
    );
  }
}

String _$foodPhotoShrinkerHash() => r'486a919b5c29ae4f64bc31161d5ae4b4a49ed273';

/// Where a meal's photo waits for its estimate (#230): the app's caches.
/// Bound on iOS only.
///
/// `keepAlive`: cheap, and one store for the app (D6).

@ProviderFor(foodPhotoStore)
final foodPhotoStoreProvider = FoodPhotoStoreProvider._();

/// Where a meal's photo waits for its estimate (#230): the app's caches.
/// Bound on iOS only.
///
/// `keepAlive`: cheap, and one store for the app (D6).

final class FoodPhotoStoreProvider
    extends
        $FunctionalProvider<FoodPhotoStore?, FoodPhotoStore?, FoodPhotoStore?>
    with $Provider<FoodPhotoStore?> {
  /// Where a meal's photo waits for its estimate (#230): the app's caches.
  /// Bound on iOS only.
  ///
  /// `keepAlive`: cheap, and one store for the app (D6).
  FoodPhotoStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodPhotoStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodPhotoStoreHash();

  @$internal
  @override
  $ProviderElement<FoodPhotoStore?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FoodPhotoStore? create(Ref ref) {
    return foodPhotoStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodPhotoStore? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodPhotoStore?>(value),
    );
  }
}

String _$foodPhotoStoreHash() => r'b9bb2641258fcb0247c02db37eb2455363a81352';

/// Makes the camera for the Snap a photo screen (#230), one per opening.
/// Bound on iOS only to the `camera` plugin (`PluginFoodCamera`); tests
/// give a fake.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

@ProviderFor(foodCameraFactory)
final foodCameraFactoryProvider = FoodCameraFactoryProvider._();

/// Makes the camera for the Snap a photo screen (#230), one per opening.
/// Bound on iOS only to the `camera` plugin (`PluginFoodCamera`); tests
/// give a fake.
///
/// `keepAlive`: a constant for the app's lifetime (D6).

final class FoodCameraFactoryProvider
    extends
        $FunctionalProvider<
          FoodCamera Function()?,
          FoodCamera Function()?,
          FoodCamera Function()?
        >
    with $Provider<FoodCamera Function()?> {
  /// Makes the camera for the Snap a photo screen (#230), one per opening.
  /// Bound on iOS only to the `camera` plugin (`PluginFoodCamera`); tests
  /// give a fake.
  ///
  /// `keepAlive`: a constant for the app's lifetime (D6).
  FoodCameraFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodCameraFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodCameraFactoryHash();

  @$internal
  @override
  $ProviderElement<FoodCamera Function()?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  FoodCamera Function()? create(Ref ref) {
    return foodCameraFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FoodCamera Function()? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FoodCamera Function()?>(value),
    );
  }
}

String _$foodCameraFactoryHash() => r'4bbfb8301ebfed543551fb1eaae9f652fbb5f581';

/// Whether Snap a photo exists here (#230): food logging, and everything a
/// photo needs, bound (the iPhone).
///
/// `keepAlive`: a constant for the app's lifetime (D6).

@ProviderFor(foodPhotosAvailable)
final foodPhotosAvailableProvider = FoodPhotosAvailableProvider._();

/// Whether Snap a photo exists here (#230): food logging, and everything a
/// photo needs, bound (the iPhone).
///
/// `keepAlive`: a constant for the app's lifetime (D6).

final class FoodPhotosAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Snap a photo exists here (#230): food logging, and everything a
  /// photo needs, bound (the iPhone).
  ///
  /// `keepAlive`: a constant for the app's lifetime (D6).
  FoodPhotosAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foodPhotosAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodPhotosAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return foodPhotosAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$foodPhotosAvailableHash() =>
    r'e3436b42b98420f7d85d7a16e44739b22539bd05';

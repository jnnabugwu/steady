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

import 'package:flutter/widgets.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/food_camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:speech_domain/speech_domain.dart';

part 'providers.g.dart';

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
@Riverpod(keepAlive: true)
bool foodLogSupportAvailable(Ref ref) => false;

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
@Riverpod(keepAlive: true)
FoodLogRepository foodLogRepository(Ref ref) => throw UnimplementedError(
  'Override foodLogRepositoryProvider in app/ (iOS only)',
);

/// Estimates from words or a photo: Claude, behind Steady's proxy
/// (`HostedFoodEstimator` in `food_log_data`, over the app's one
/// `SteadyProxyClient`).
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeFoodEstimator`). Reading it without an override throws.
///
/// `keepAlive`: cheap; the transport it holds is app-scoped already (D6).
@Riverpod(keepAlive: true)
FoodEstimator foodEstimator(Ref ref) => throw UnimplementedError(
  'Override foodEstimatorProvider in app/ (iOS only)',
);

/// Reads a Nutrition Facts label with the iPhone's camera and Vision, on
/// the iPhone (#239; `MethodChannelLabelReader` in `food_log_data`). Free:
/// the photo and its text aren't sent anywhere.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeLabelReader`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
LabelReader labelReader(Ref ref) =>
    throw UnimplementedError('Override labelReaderProvider in app/ (iOS only)');

/// Scans a product's barcode with VisionKit on the iPhone (#238):
/// `MethodChannelBarcodeScanner` on `steady/barcode`. Only the digits come
/// back.
///
/// Typed against the domain interface only (CLAUDE.md §3).
/// `app/lib/providers.dart` binds it on iOS only. Tests override it
/// (`FakeBarcodeScanner`). Reading it without an override throws.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
BarcodeScanner barcodeScanner(Ref ref) => throw UnimplementedError(
  'Override barcodeScannerProvider in app/ (iOS only)',
);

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
@Riverpod(keepAlive: true)
ProductLookup productLookup(Ref ref) => throw UnimplementedError(
  'Override productLookupProvider in app/ (iOS only)',
);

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
@Riverpod(keepAlive: true)
FoodSearch foodSearch(Ref ref) =>
    throw UnimplementedError('Override foodSearchProvider in app/ (iOS only)');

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
@Riverpod(keepAlive: true)
PendingEstimateRepository pendingEstimateRepository(Ref ref) =>
    throw UnimplementedError(
      'Override pendingEstimateRepositoryProvider in app/ (iOS only)',
    );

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
@Riverpod(keepAlive: true)
SavedFoodRepository savedFoodRepository(Ref ref) => throw UnimplementedError(
  'Override savedFoodRepositoryProvider in app/ (iOS only)',
);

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
@Riverpod(keepAlive: true)
MealRepository mealRepository(Ref ref) => throw UnimplementedError(
  'Override mealRepositoryProvider in app/ (iOS only)',
);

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
@Riverpod(keepAlive: true)
FoodEstimateConsentRepository? foodEstimateConsentRepository(Ref ref) => null;

/// On-device speech-to-text for describing a meal (#201), or `null` where
/// there's none (the Mac, and tests that don't override it): then the mic
/// isn't shown and typing works the same.
///
/// Typed against `speech_domain` only. `app/lib/providers.dart` binds it to
/// the app's one `speechRecognizerProvider`, never a second instance: that
/// one holds the only session that may be listening.
///
/// `keepAlive`: a constant for the app's lifetime (D6).
@Riverpod(keepAlive: true)
SpeechRecognizer? foodSpeechRecognizer(Ref ref) => null;

/// "Now", for the food screens: the time a meal defaults to, what counts as
/// today and yesterday, and the latest time one may be saved at. Tests
/// override it with a fixed clock.
///
/// `keepAlive`: a constant for the app's lifetime (D6).
@Riverpod(keepAlive: true)
DateTime Function() foodLogClock(Ref ref) => DateTime.now;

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
@Riverpod(keepAlive: true)
FoodEstimateNotifications? foodEstimateNotifications(Ref ref) => null;

/// The Lock Screen widget's hand-off (#234): today's totals, written for the
/// widget extension to read (`MethodChannelFoodWidget`, `steady/food_widget`),
/// or `null` where there's no widget (the Mac, and tests that don't override
/// it). Typed against the domain interface only (CLAUDE.md §3).
@Riverpod(keepAlive: true)
FoodWidget? foodWidget(Ref ref) => null;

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
@Riverpod(keepAlive: true)
FoodBackgroundWork? foodBackgroundWork(Ref ref) => null;

/// Whether Steady is on screen right now: an estimate that comes back then
/// gets the in-app banner, and otherwise the notification (#231). Reads
/// the app's lifecycle by default; tests override it.
///
/// `keepAlive`: a constant for the app's lifetime (D6).
@Riverpod(keepAlive: true)
bool Function() foodAppOnScreen(Ref ref) =>
    () => switch (WidgetsBinding.instance.lifecycleState) {
      null || AppLifecycleState.resumed => true,
      _ => false,
    };

/// Snap a photo (#230): the camera permission and the system photo picker.
/// Bound on iOS only (`steady/food_photo`); `null` means no photos here.
///
/// `keepAlive`: stateless and cheap (D6).
@Riverpod(keepAlive: true)
FoodPhotoSource? foodPhotoSource(Ref ref) => null;

/// Shrinks a meal photo before it's kept or sent (#230). Bound on iOS only.
///
/// `keepAlive`: stateless and cheap (D6).
@Riverpod(keepAlive: true)
FoodPhotoShrinker? foodPhotoShrinker(Ref ref) => null;

/// Where a meal's photo waits for its estimate (#230): the app's caches.
/// Bound on iOS only.
///
/// `keepAlive`: cheap, and one store for the app (D6).
@Riverpod(keepAlive: true)
FoodPhotoStore? foodPhotoStore(Ref ref) => null;

/// Makes the camera for the Snap a photo screen (#230), one per opening.
/// Bound on iOS only to the `camera` plugin (`PluginFoodCamera`); tests
/// give a fake.
///
/// `keepAlive`: a constant for the app's lifetime (D6).
@Riverpod(keepAlive: true)
FoodCamera Function()? foodCameraFactory(Ref ref) => null;

/// Whether Snap a photo exists here (#230): food logging, and everything a
/// photo needs, bound (the iPhone).
///
/// `keepAlive`: a constant for the app's lifetime (D6).
@Riverpod(keepAlive: true)
bool foodPhotosAvailable(Ref ref) =>
    ref.watch(foodLogSupportAvailableProvider) &&
    ref.watch(foodPhotoSourceProvider) != null &&
    ref.watch(foodPhotoShrinkerProvider) != null &&
    ref.watch(foodPhotoStoreProvider) != null &&
    ref.watch(foodCameraFactoryProvider) != null;

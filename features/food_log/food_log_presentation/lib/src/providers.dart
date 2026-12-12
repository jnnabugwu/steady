import 'package:flutter/widgets.dart';
import 'package:food_log_domain/food_log_domain.dart';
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

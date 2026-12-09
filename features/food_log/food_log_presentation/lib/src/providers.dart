import 'package:food_log_domain/food_log_domain.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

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

/// Whether the person agreed to what an estimate sends (App Store 5.1.2):
/// the estimator reads it before every estimate and again right before its
/// request leaves the phone, and nothing is sent unless it's `true`.
///
/// **Not built yet (#203):** the food-estimate consent (its screen, the
/// Settings switch and the device-only `food_estimate_consent.json`, with
/// its own version). Until it is, this is `false` everywhere and the app
/// doesn't override it, so no estimate is ever sent; #203 replaces it with
/// a keepAlive AsyncNotifier over a consent repository, like the coach's
/// `coachConsentGivenProvider`.
///
/// `keepAlive`: one answer for the app (D6).
@Riverpod(keepAlive: true)
// TODO(jnnabugwu): the consent store, https://github.com/jnnabugwu/steady/issues/203
bool foodEstimateConsentGiven(Ref ref) => false;

import 'package:failures/failures.dart';
import 'package:food_log_domain/food_log_domain.dart';
import 'package:food_log_presentation/src/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'food_estimate_consent_controller.g.dart';

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// Whether the person has agreed to what a food estimate sends, to whom and
/// for what, in the **current** version of the consent text
/// ([FoodEstimateConsent.currentVersion]; App Store 5.1.2). An agreement to
/// an earlier version doesn't count, so a bumped version asks again. One
/// answer covers photos and descriptions.
///
/// **Nothing reaches the proxy unless this is a settled `true`**
/// ([isFoodEstimateConsentGiven]): the estimator reads it before every
/// estimate and again right before its request leaves the phone
/// (`app/lib/providers.dart` binds `HostedFoodEstimator`'s `consentGiven`
/// to this provider), and every way into an estimate asks through the
/// consent screen until it's given (`unlockFoodEstimate` in the app).
///
/// Read from [foodEstimateConsentRepositoryProvider], the device-only
/// store; with none bound (the Mac, a test), not given.
///
/// `keepAlive`: the one answer for the whole app, which the screens and the
/// estimator read.
@Riverpod(keepAlive: true, retry: _retryUnlessFailure)
class FoodEstimateConsentGiven extends _$FoodEstimateConsentGiven {
  @override
  Future<bool> build() async {
    final repository = ref.watch(foodEstimateConsentRepositoryProvider);
    if (repository == null) return false;
    return switch (await repository.readAgreedVersion()) {
      Ok(:final value) => value == FoodEstimateConsent.currentVersion,
      Err(:final failure) => throw failure,
    };
  }

  /// Domain event: FoodEstimateConsentGiven.
  ///
  /// "Allow and continue" on the consent screen (or the Settings switch
  /// turned on, through it): records agreement to
  /// [FoodEstimateConsent.currentVersion]. Ignored while loading or once
  /// disposed.
  Future<void> giveFoodEstimateConsent() => _write(
    (repository) => repository.giveConsent(FoodEstimateConsent.currentVersion),
    given: true,
  );

  /// Domain event: FoodEstimateConsentWithdrawn.
  ///
  /// Settings → Food estimates turned off. Estimates stop at once: the
  /// state is loading (so not given, [isFoodEstimateConsentGiven]) from
  /// this method's first line, before the store is written, so an estimate
  /// waiting its turn is refused before it's sent. Adding by hand is
  /// unaffected. Ignored while loading or once disposed.
  Future<void> withdrawFoodEstimateConsent() =>
      _write((repository) => repository.withdrawConsent(), given: false);

  Future<void> _write(
    ResultFuture<Unit> Function(FoodEstimateConsentRepository repository)
    write, {
    required bool given,
  }) async {
    if (!ref.mounted || state.isLoading) return;
    final repository = ref.read(foodEstimateConsentRepositoryProvider);
    state = const AsyncLoading();
    final result = repository == null
        ? const Err<Unit>(
            FoodEstimateConsentStorageFailure(
              'No food estimate consent store on this device',
            ),
          )
        : await write(repository);
    if (!ref.mounted) return;
    state = switch (result) {
      Ok() => AsyncData(given),
      Err(:final failure) => AsyncError(failure, StackTrace.current),
    };
  }
}

/// Whether [consent] (`foodEstimateConsentGivenProvider`'s state) lets an
/// estimate send anything: only a settled `true`. Loading (including a
/// withdrawal being written) and an error are both "no".
bool isFoodEstimateConsentGiven(AsyncValue<bool> consent) => switch (consent) {
  AsyncData(value: true) => true,
  _ => false,
};

/// The consent answer once it's read: `true` only for a yes. A store that
/// can't be read is "no".
Future<bool> readFoodEstimateConsent(Future<bool> consent) async {
  try {
    return await consent;
  } on Object {
    return false;
  }
}

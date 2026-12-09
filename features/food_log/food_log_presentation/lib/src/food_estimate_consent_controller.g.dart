// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_estimate_consent_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(FoodEstimateConsentGiven)
final foodEstimateConsentGivenProvider = FoodEstimateConsentGivenProvider._();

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
final class FoodEstimateConsentGivenProvider
    extends $AsyncNotifierProvider<FoodEstimateConsentGiven, bool> {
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
  FoodEstimateConsentGivenProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'foodEstimateConsentGivenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foodEstimateConsentGivenHash();

  @$internal
  @override
  FoodEstimateConsentGiven create() => FoodEstimateConsentGiven();
}

String _$foodEstimateConsentGivenHash() =>
    r'22f8902cb2b424a364d8b1801963ba2cd867a5bf';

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

abstract class _$FoodEstimateConsentGiven extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

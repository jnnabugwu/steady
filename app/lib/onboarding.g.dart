// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// How the person tracks food, from onboarding screen 2 or Settings → About
/// me, or `null`: not answered, no onboarding on this device, or the record
/// couldn't be read.
///
/// **The one source** for everything on Today that follows the answer
/// ([todayMetricsEmptyHintProvider], [todayFoodCardCompactProvider] and
/// `todayHealthPromptProvider`):
/// whoever writes the record invalidates this, and they all follow. The
/// onboarding route does on the way out, and Settings → About me after
/// every edit (`AboutMeRoute`), so Today changes straight away, without a
/// relaunch.
///
/// Auto-dispose: read again whenever Today is built afresh too.

@ProviderFor(onboardingFoodTracking)
final onboardingFoodTrackingProvider = OnboardingFoodTrackingProvider._();

/// How the person tracks food, from onboarding screen 2 or Settings → About
/// me, or `null`: not answered, no onboarding on this device, or the record
/// couldn't be read.
///
/// **The one source** for everything on Today that follows the answer
/// ([todayMetricsEmptyHintProvider], [todayFoodCardCompactProvider] and
/// `todayHealthPromptProvider`):
/// whoever writes the record invalidates this, and they all follow. The
/// onboarding route does on the way out, and Settings → About me after
/// every edit (`AboutMeRoute`), so Today changes straight away, without a
/// relaunch.
///
/// Auto-dispose: read again whenever Today is built afresh too.

final class OnboardingFoodTrackingProvider
    extends
        $FunctionalProvider<
          AsyncValue<FoodTracking?>,
          FoodTracking?,
          FutureOr<FoodTracking?>
        >
    with $FutureModifier<FoodTracking?>, $FutureProvider<FoodTracking?> {
  /// How the person tracks food, from onboarding screen 2 or Settings → About
  /// me, or `null`: not answered, no onboarding on this device, or the record
  /// couldn't be read.
  ///
  /// **The one source** for everything on Today that follows the answer
  /// ([todayMetricsEmptyHintProvider], [todayFoodCardCompactProvider] and
  /// `todayHealthPromptProvider`):
  /// whoever writes the record invalidates this, and they all follow. The
  /// onboarding route does on the way out, and Settings → About me after
  /// every edit (`AboutMeRoute`), so Today changes straight away, without a
  /// relaunch.
  ///
  /// Auto-dispose: read again whenever Today is built afresh too.
  OnboardingFoodTrackingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingFoodTrackingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingFoodTrackingHash();

  @$internal
  @override
  $FutureProviderElement<FoodTracking?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<FoodTracking?> create(Ref ref) {
    return onboardingFoodTracking(ref);
  }
}

String _$onboardingFoodTrackingHash() =>
    r'59e97e87a80fab78acdc0e95ef1d1fcee7d9eb24';

/// The activities the person said they do (onboarding's screen 5, or About
/// me), as "Log a workout" names them (#341): `Other` left out, since it
/// names nothing. Empty with no answer, no onboarding on this device, or an
/// unreadable record.

@ProviderFor(onboardingActivityNames)
final onboardingActivityNamesProvider = OnboardingActivityNamesProvider._();

/// The activities the person said they do (onboarding's screen 5, or About
/// me), as "Log a workout" names them (#341): `Other` left out, since it
/// names nothing. Empty with no answer, no onboarding on this device, or an
/// unreadable record.

final class OnboardingActivityNamesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// The activities the person said they do (onboarding's screen 5, or About
  /// me), as "Log a workout" names them (#341): `Other` left out, since it
  /// names nothing. Empty with no answer, no onboarding on this device, or an
  /// unreadable record.
  OnboardingActivityNamesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingActivityNamesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingActivityNamesHash();

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    return onboardingActivityNames(ref);
  }
}

String _$onboardingActivityNamesHash() =>
    r'9a7437f276b35796db50c01387f98dbd5fa080fe';

/// Whether Today's food card is the compact (Cal AI) form (#202): for
/// `calAi`, which shows only the meals logged in Steady. The full card
/// for "I'm just starting", another Health app and no answer (also while
/// loading, or unreadable).

@ProviderFor(todayFoodCardCompact)
final todayFoodCardCompactProvider = TodayFoodCardCompactProvider._();

/// Whether Today's food card is the compact (Cal AI) form (#202): for
/// `calAi`, which shows only the meals logged in Steady. The full card
/// for "I'm just starting", another Health app and no answer (also while
/// loading, or unreadable).

final class TodayFoodCardCompactProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Today's food card is the compact (Cal AI) form (#202): for
  /// `calAi`, which shows only the meals logged in Steady. The full card
  /// for "I'm just starting", another Health app and no answer (also while
  /// loading, or unreadable).
  TodayFoodCardCompactProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayFoodCardCompactProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayFoodCardCompactHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return todayFoodCardCompact(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$todayFoodCardCompactHash() =>
    r'085c137ee58fcd549182ac067b2db40cacb656b7';

/// What Today's empty-metrics card says, from screen 2's answer: the Cal AI
/// import for `calAi` and no answer (also while loading, or unreadable), a
/// note that another food app's calories come through Apple Health for
/// `otherHealthApp`, and no ask at all for `justStarting`.

@ProviderFor(todayMetricsEmptyHint)
final todayMetricsEmptyHintProvider = TodayMetricsEmptyHintProvider._();

/// What Today's empty-metrics card says, from screen 2's answer: the Cal AI
/// import for `calAi` and no answer (also while loading, or unreadable), a
/// note that another food app's calories come through Apple Health for
/// `otherHealthApp`, and no ask at all for `justStarting`.

final class TodayMetricsEmptyHintProvider
    extends
        $FunctionalProvider<
          TodayMetricsEmptyHint,
          TodayMetricsEmptyHint,
          TodayMetricsEmptyHint
        >
    with $Provider<TodayMetricsEmptyHint> {
  /// What Today's empty-metrics card says, from screen 2's answer: the Cal AI
  /// import for `calAi` and no answer (also while loading, or unreadable), a
  /// note that another food app's calories come through Apple Health for
  /// `otherHealthApp`, and no ask at all for `justStarting`.
  TodayMetricsEmptyHintProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayMetricsEmptyHintProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayMetricsEmptyHintHash();

  @$internal
  @override
  $ProviderElement<TodayMetricsEmptyHint> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TodayMetricsEmptyHint create(Ref ref) {
    return todayMetricsEmptyHint(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TodayMetricsEmptyHint value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TodayMetricsEmptyHint>(value),
    );
  }
}

String _$todayMetricsEmptyHintHash() =>
    r'ec53be6f713bc9b4d56cabf92c505c91b7f2b29a';

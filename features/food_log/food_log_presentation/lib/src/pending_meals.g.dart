// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_meals.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The meals waiting in Today's food (#231; docs/technical_decisions.md,
/// "Steady is the food log", item 11): saved at once on this iPhone
/// (`pending_estimates.json`), estimated in the background, and counted
/// nowhere until the person reviews them and Log it saves them to Apple
/// Health.
///
/// - **Sent under a background task** ([foodBackgroundWorkProvider]), so an
///   estimate already sent can come back after Steady leaves the screen.
///   The request is always the meal's own ([PendingEstimate.estimateRequest],
///   its id as the `requestId`), so sending it again is never counted twice.
/// - **When it's back:** on screen, the in-app banner
///   ([readyEstimateBannerProvider]); off screen, a local notification
///   ([foodEstimateNotificationsProvider]). Only for an estimate with
///   items: one with nothing to log just says so in its row.
/// - **A failure** shows in the row, except a dropped connection or a
///   server error while Steady is off screen (iOS may have stopped the
///   request when it suspended Steady): that meal stays estimating and is
///   sent again when Steady comes back ([resumePendingEstimates]).
/// - **Resumed at launch and on every return to the foreground**
///   ([resumePendingEstimates]): every meal still estimating that isn't
///   being sent and hasn't failed this run is sent again.
///
/// One public method per domain event (CLAUDE.md §4). `keepAlive`: the
/// requests outlive every screen, and the app reads it from launch to the
/// last result.

@ProviderFor(PendingMeals)
final pendingMealsProvider = PendingMealsProvider._();

/// The meals waiting in Today's food (#231; docs/technical_decisions.md,
/// "Steady is the food log", item 11): saved at once on this iPhone
/// (`pending_estimates.json`), estimated in the background, and counted
/// nowhere until the person reviews them and Log it saves them to Apple
/// Health.
///
/// - **Sent under a background task** ([foodBackgroundWorkProvider]), so an
///   estimate already sent can come back after Steady leaves the screen.
///   The request is always the meal's own ([PendingEstimate.estimateRequest],
///   its id as the `requestId`), so sending it again is never counted twice.
/// - **When it's back:** on screen, the in-app banner
///   ([readyEstimateBannerProvider]); off screen, a local notification
///   ([foodEstimateNotificationsProvider]). Only for an estimate with
///   items: one with nothing to log just says so in its row.
/// - **A failure** shows in the row, except a dropped connection or a
///   server error while Steady is off screen (iOS may have stopped the
///   request when it suspended Steady): that meal stays estimating and is
///   sent again when Steady comes back ([resumePendingEstimates]).
/// - **Resumed at launch and on every return to the foreground**
///   ([resumePendingEstimates]): every meal still estimating that isn't
///   being sent and hasn't failed this run is sent again.
///
/// One public method per domain event (CLAUDE.md §4). `keepAlive`: the
/// requests outlive every screen, and the app reads it from launch to the
/// last result.
final class PendingMealsProvider
    extends $AsyncNotifierProvider<PendingMeals, List<PendingMeal>> {
  /// The meals waiting in Today's food (#231; docs/technical_decisions.md,
  /// "Steady is the food log", item 11): saved at once on this iPhone
  /// (`pending_estimates.json`), estimated in the background, and counted
  /// nowhere until the person reviews them and Log it saves them to Apple
  /// Health.
  ///
  /// - **Sent under a background task** ([foodBackgroundWorkProvider]), so an
  ///   estimate already sent can come back after Steady leaves the screen.
  ///   The request is always the meal's own ([PendingEstimate.estimateRequest],
  ///   its id as the `requestId`), so sending it again is never counted twice.
  /// - **When it's back:** on screen, the in-app banner
  ///   ([readyEstimateBannerProvider]); off screen, a local notification
  ///   ([foodEstimateNotificationsProvider]). Only for an estimate with
  ///   items: one with nothing to log just says so in its row.
  /// - **A failure** shows in the row, except a dropped connection or a
  ///   server error while Steady is off screen (iOS may have stopped the
  ///   request when it suspended Steady): that meal stays estimating and is
  ///   sent again when Steady comes back ([resumePendingEstimates]).
  /// - **Resumed at launch and on every return to the foreground**
  ///   ([resumePendingEstimates]): every meal still estimating that isn't
  ///   being sent and hasn't failed this run is sent again.
  ///
  /// One public method per domain event (CLAUDE.md §4). `keepAlive`: the
  /// requests outlive every screen, and the app reads it from launch to the
  /// last result.
  PendingMealsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'pendingMealsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingMealsHash();

  @$internal
  @override
  PendingMeals create() => PendingMeals();
}

String _$pendingMealsHash() => r'19e4552dac2e95540f6598991ee3ab474b1fe750';

/// The meals waiting in Today's food (#231; docs/technical_decisions.md,
/// "Steady is the food log", item 11): saved at once on this iPhone
/// (`pending_estimates.json`), estimated in the background, and counted
/// nowhere until the person reviews them and Log it saves them to Apple
/// Health.
///
/// - **Sent under a background task** ([foodBackgroundWorkProvider]), so an
///   estimate already sent can come back after Steady leaves the screen.
///   The request is always the meal's own ([PendingEstimate.estimateRequest],
///   its id as the `requestId`), so sending it again is never counted twice.
/// - **When it's back:** on screen, the in-app banner
///   ([readyEstimateBannerProvider]); off screen, a local notification
///   ([foodEstimateNotificationsProvider]). Only for an estimate with
///   items: one with nothing to log just says so in its row.
/// - **A failure** shows in the row, except a dropped connection or a
///   server error while Steady is off screen (iOS may have stopped the
///   request when it suspended Steady): that meal stays estimating and is
///   sent again when Steady comes back ([resumePendingEstimates]).
/// - **Resumed at launch and on every return to the foreground**
///   ([resumePendingEstimates]): every meal still estimating that isn't
///   being sent and hasn't failed this run is sent again.
///
/// One public method per domain event (CLAUDE.md §4). `keepAlive`: the
/// requests outlive every screen, and the app reads it from launch to the
/// last result.

abstract class _$PendingMeals extends $AsyncNotifier<List<PendingMeal>> {
  FutureOr<List<PendingMeal>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<PendingMeal>>, List<PendingMeal>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<PendingMeal>>, List<PendingMeal>>,
              AsyncValue<List<PendingMeal>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The meal whose estimate came back while Steady was on screen, for the
/// in-app banner (#231), or `null` for no banner. Set by [PendingMeals];
/// cleared by the banner's close, by Review, or when the meal leaves.
///
/// `keepAlive`: the banner sits over every screen.

@ProviderFor(ReadyEstimateBanner)
final readyEstimateBannerProvider = ReadyEstimateBannerProvider._();

/// The meal whose estimate came back while Steady was on screen, for the
/// in-app banner (#231), or `null` for no banner. Set by [PendingMeals];
/// cleared by the banner's close, by Review, or when the meal leaves.
///
/// `keepAlive`: the banner sits over every screen.
final class ReadyEstimateBannerProvider
    extends $NotifierProvider<ReadyEstimateBanner, String?> {
  /// The meal whose estimate came back while Steady was on screen, for the
  /// in-app banner (#231), or `null` for no banner. Set by [PendingMeals];
  /// cleared by the banner's close, by Review, or when the meal leaves.
  ///
  /// `keepAlive`: the banner sits over every screen.
  ReadyEstimateBannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'readyEstimateBannerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$readyEstimateBannerHash();

  @$internal
  @override
  ReadyEstimateBanner create() => ReadyEstimateBanner();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$readyEstimateBannerHash() =>
    r'7d41c4daf20d0dd4f55fe457f9909d4437a9c373';

/// The meal whose estimate came back while Steady was on screen, for the
/// in-app banner (#231), or `null` for no banner. Set by [PendingMeals];
/// cleared by the banner's close, by Review, or when the meal leaves.
///
/// `keepAlive`: the banner sits over every screen.

abstract class _$ReadyEstimateBanner extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_foods.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The saved foods (#237), A to Z: the + sheet, the saved foods screen and
/// Settings all read it. A change on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a saved food
/// never changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.

@ProviderFor(SavedFoods)
final savedFoodsProvider = SavedFoodsProvider._();

/// The saved foods (#237), A to Z: the + sheet, the saved foods screen and
/// Settings all read it. A change on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a saved food
/// never changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.
final class SavedFoodsProvider
    extends $AsyncNotifierProvider<SavedFoods, List<SavedFood>> {
  /// The saved foods (#237), A to Z: the + sheet, the saved foods screen and
  /// Settings all read it. A change on one shows on the others at once.
  ///
  /// A failed write returns its [Failure] and leaves the list as it was, so
  /// the screen that made it says why; a failed read is `AsyncError`.
  ///
  /// Nothing here touches Apple Health: editing or deleting a saved food
  /// never changes what's already logged.
  ///
  /// Auto-dispose: re-read whenever a screen showing it opens.
  SavedFoodsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'savedFoodsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedFoodsHash();

  @$internal
  @override
  SavedFoods create() => SavedFoods();
}

String _$savedFoodsHash() => r'c8c314f1e0acb4aab35f2ed9fe81270117cac84b';

/// The saved foods (#237), A to Z: the + sheet, the saved foods screen and
/// Settings all read it. A change on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a saved food
/// never changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.

abstract class _$SavedFoods extends $AsyncNotifier<List<SavedFood>> {
  FutureOr<List<SavedFood>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<SavedFood>>, List<SavedFood>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<SavedFood>>, List<SavedFood>>,
              AsyncValue<List<SavedFood>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The meals Steady wrote to Apple Health lately, merged by meal
/// (`ReadRecentMeals`, #369): read back from Health, never stored.
///
/// Auto-dispose, like [recentFoods]; invalidated with it.

@ProviderFor(recentMeals)
final recentMealsProvider = RecentMealsProvider._();

/// The meals Steady wrote to Apple Health lately, merged by meal
/// (`ReadRecentMeals`, #369): read back from Health, never stored.
///
/// Auto-dispose, like [recentFoods]; invalidated with it.

final class RecentMealsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecentMeal>>,
          List<RecentMeal>,
          FutureOr<List<RecentMeal>>
        >
    with $FutureModifier<List<RecentMeal>>, $FutureProvider<List<RecentMeal>> {
  /// The meals Steady wrote to Apple Health lately, merged by meal
  /// (`ReadRecentMeals`, #369): read back from Health, never stored.
  ///
  /// Auto-dispose, like [recentFoods]; invalidated with it.
  RecentMealsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'recentMealsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentMealsHash();

  @$internal
  @override
  $FutureProviderElement<List<RecentMeal>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RecentMeal>> create(Ref ref) {
    return recentMeals(ref);
  }
}

String _$recentMealsHash() => r'eff70e4c7355d1d2fa1f4a4ff418d6d20168f985';

/// The foods Steady wrote to Apple Health lately, merged by name and amount
/// (`ReadRecentFoods`, #237): read back from Health, never stored. A
/// Health error throws its [Failure] into `AsyncError`.
///
/// Auto-dispose: read again whenever the + sheet opens. Saving, editing and
/// deleting food invalidates it with the day's entries.

@ProviderFor(recentFoods)
final recentFoodsProvider = RecentFoodsProvider._();

/// The foods Steady wrote to Apple Health lately, merged by name and amount
/// (`ReadRecentFoods`, #237): read back from Health, never stored. A
/// Health error throws its [Failure] into `AsyncError`.
///
/// Auto-dispose: read again whenever the + sheet opens. Saving, editing and
/// deleting food invalidates it with the day's entries.

final class RecentFoodsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecentFood>>,
          List<RecentFood>,
          FutureOr<List<RecentFood>>
        >
    with $FutureModifier<List<RecentFood>>, $FutureProvider<List<RecentFood>> {
  /// The foods Steady wrote to Apple Health lately, merged by name and amount
  /// (`ReadRecentFoods`, #237): read back from Health, never stored. A
  /// Health error throws its [Failure] into `AsyncError`.
  ///
  /// Auto-dispose: read again whenever the + sheet opens. Saving, editing and
  /// deleting food invalidates it with the day's entries.
  RecentFoodsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'recentFoodsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentFoodsHash();

  @$internal
  @override
  $FutureProviderElement<List<RecentFood>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RecentFood>> create(Ref ref) {
    return recentFoods(ref);
  }
}

String _$recentFoodsHash() => r'cb78e7c4f4e91f6284ce9e89a2f114db323d2653';

/// Logging a saved or recent food in one tap, from the + sheet (#237), and
/// undoing it from the banner. `AsyncData(null)` until something happens,
/// `AsyncLoading` while Apple Health is written, `AsyncError` with a typed
/// [Failure] when it couldn't be.
///
/// **No second review:** the numbers were confirmed when the food was
/// first logged (or saved), so they're written straight away, multiplied
/// by the portion ([foodPortionOf]); "only confirmed numbers are written"
/// still holds. Free: nothing is estimated or sent anywhere but Health
/// (and the anonymous `food_logged` usage event, if sharing is on).
///
/// Auto-dispose: it belongs to the sheet and the banner. Each write holds a
/// `KeepAliveLink` until it ends, so the sheet closing mid-write still
/// refreshes Today.

@ProviderFor(QuickLogController)
final quickLogControllerProvider = QuickLogControllerProvider._();

/// Logging a saved or recent food in one tap, from the + sheet (#237), and
/// undoing it from the banner. `AsyncData(null)` until something happens,
/// `AsyncLoading` while Apple Health is written, `AsyncError` with a typed
/// [Failure] when it couldn't be.
///
/// **No second review:** the numbers were confirmed when the food was
/// first logged (or saved), so they're written straight away, multiplied
/// by the portion ([foodPortionOf]); "only confirmed numbers are written"
/// still holds. Free: nothing is estimated or sent anywhere but Health
/// (and the anonymous `food_logged` usage event, if sharing is on).
///
/// Auto-dispose: it belongs to the sheet and the banner. Each write holds a
/// `KeepAliveLink` until it ends, so the sheet closing mid-write still
/// refreshes Today.
final class QuickLogControllerProvider
    extends $AsyncNotifierProvider<QuickLogController, void> {
  /// Logging a saved or recent food in one tap, from the + sheet (#237), and
  /// undoing it from the banner. `AsyncData(null)` until something happens,
  /// `AsyncLoading` while Apple Health is written, `AsyncError` with a typed
  /// [Failure] when it couldn't be.
  ///
  /// **No second review:** the numbers were confirmed when the food was
  /// first logged (or saved), so they're written straight away, multiplied
  /// by the portion ([foodPortionOf]); "only confirmed numbers are written"
  /// still holds. Free: nothing is estimated or sent anywhere but Health
  /// (and the anonymous `food_logged` usage event, if sharing is on).
  ///
  /// Auto-dispose: it belongs to the sheet and the banner. Each write holds a
  /// `KeepAliveLink` until it ends, so the sheet closing mid-write still
  /// refreshes Today.
  QuickLogControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickLogControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickLogControllerHash();

  @$internal
  @override
  QuickLogController create() => QuickLogController();
}

String _$quickLogControllerHash() =>
    r'bf32e47da87f57d2edf847c27d66981227b25f12';

/// Logging a saved or recent food in one tap, from the + sheet (#237), and
/// undoing it from the banner. `AsyncData(null)` until something happens,
/// `AsyncLoading` while Apple Health is written, `AsyncError` with a typed
/// [Failure] when it couldn't be.
///
/// **No second review:** the numbers were confirmed when the food was
/// first logged (or saved), so they're written straight away, multiplied
/// by the portion ([foodPortionOf]); "only confirmed numbers are written"
/// still holds. Free: nothing is estimated or sent anywhere but Health
/// (and the anonymous `food_logged` usage event, if sharing is on).
///
/// Auto-dispose: it belongs to the sheet and the banner. Each write holds a
/// `KeepAliveLink` until it ends, so the sheet closing mid-write still
/// refreshes Today.

abstract class _$QuickLogController extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

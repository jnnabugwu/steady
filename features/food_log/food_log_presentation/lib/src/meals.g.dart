// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'meals.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The meals the person saved (My meals, #367), A to Z: the Create a meal
/// screen and, later, the + sheet and the Log food screen read it. A change
/// on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a meal never
/// changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.

@ProviderFor(Meals)
final mealsProvider = MealsProvider._();

/// The meals the person saved (My meals, #367), A to Z: the Create a meal
/// screen and, later, the + sheet and the Log food screen read it. A change
/// on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a meal never
/// changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.
final class MealsProvider extends $AsyncNotifierProvider<Meals, List<Meal>> {
  /// The meals the person saved (My meals, #367), A to Z: the Create a meal
  /// screen and, later, the + sheet and the Log food screen read it. A change
  /// on one shows on the others at once.
  ///
  /// A failed write returns its [Failure] and leaves the list as it was, so
  /// the screen that made it says why; a failed read is `AsyncError`.
  ///
  /// Nothing here touches Apple Health: editing or deleting a meal never
  /// changes what's already logged.
  ///
  /// Auto-dispose: re-read whenever a screen showing it opens.
  MealsProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'mealsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mealsHash();

  @$internal
  @override
  Meals create() => Meals();
}

String _$mealsHash() => r'e9af2e4ffd150348c682d8944c3c2e93c3c4be51';

/// The meals the person saved (My meals, #367), A to Z: the Create a meal
/// screen and, later, the + sheet and the Log food screen read it. A change
/// on one shows on the others at once.
///
/// A failed write returns its [Failure] and leaves the list as it was, so
/// the screen that made it says why; a failed read is `AsyncError`.
///
/// Nothing here touches Apple Health: editing or deleting a meal never
/// changes what's already logged.
///
/// Auto-dispose: re-read whenever a screen showing it opens.

abstract class _$Meals extends $AsyncNotifier<List<Meal>> {
  FutureOr<List<Meal>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Meal>>, List<Meal>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<Meal>>, List<Meal>>,
              AsyncValue<List<Meal>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'food_entries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The food Steady saved on [day]'s local calendar day, read back from
/// Apple Health, oldest first. Normalize [day] to midnight first
/// ([foodDay]), so one day is one provider. A Health error throws its
/// [Failure] into `AsyncError`.
///
/// Auto-dispose family: one per day shown, freed with the screen. Saving,
/// editing and deleting invalidate the whole family, so Today's card
/// follows at once.

@ProviderFor(foodEntriesForDay)
final foodEntriesForDayProvider = FoodEntriesForDayFamily._();

/// The food Steady saved on [day]'s local calendar day, read back from
/// Apple Health, oldest first. Normalize [day] to midnight first
/// ([foodDay]), so one day is one provider. A Health error throws its
/// [Failure] into `AsyncError`.
///
/// Auto-dispose family: one per day shown, freed with the screen. Saving,
/// editing and deleting invalidate the whole family, so Today's card
/// follows at once.

final class FoodEntriesForDayProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<FoodEntry>>,
          List<FoodEntry>,
          FutureOr<List<FoodEntry>>
        >
    with $FutureModifier<List<FoodEntry>>, $FutureProvider<List<FoodEntry>> {
  /// The food Steady saved on [day]'s local calendar day, read back from
  /// Apple Health, oldest first. Normalize [day] to midnight first
  /// ([foodDay]), so one day is one provider. A Health error throws its
  /// [Failure] into `AsyncError`.
  ///
  /// Auto-dispose family: one per day shown, freed with the screen. Saving,
  /// editing and deleting invalidate the whole family, so Today's card
  /// follows at once.
  FoodEntriesForDayProvider._({
    required FoodEntriesForDayFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: _retryUnlessFailure,
         name: r'foodEntriesForDayProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$foodEntriesForDayHash();

  @override
  String toString() {
    return r'foodEntriesForDayProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<FoodEntry>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<FoodEntry>> create(Ref ref) {
    final argument = this.argument as DateTime;
    return foodEntriesForDay(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FoodEntriesForDayProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$foodEntriesForDayHash() => r'3b4b4465d72fe6381ef0f7403f32b93b31a4f10c';

/// The food Steady saved on [day]'s local calendar day, read back from
/// Apple Health, oldest first. Normalize [day] to midnight first
/// ([foodDay]), so one day is one provider. A Health error throws its
/// [Failure] into `AsyncError`.
///
/// Auto-dispose family: one per day shown, freed with the screen. Saving,
/// editing and deleting invalidate the whole family, so Today's card
/// follows at once.

final class FoodEntriesForDayFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<FoodEntry>>, DateTime> {
  FoodEntriesForDayFamily._()
    : super(
        retry: _retryUnlessFailure,
        name: r'foodEntriesForDayProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The food Steady saved on [day]'s local calendar day, read back from
  /// Apple Health, oldest first. Normalize [day] to midnight first
  /// ([foodDay]), so one day is one provider. A Health error throws its
  /// [Failure] into `AsyncError`.
  ///
  /// Auto-dispose family: one per day shown, freed with the screen. Saving,
  /// editing and deleting invalidate the whole family, so Today's card
  /// follows at once.

  FoodEntriesForDayProvider call(DateTime day) =>
      FoodEntriesForDayProvider._(argument: day, from: this);

  @override
  String toString() => r'foodEntriesForDayProvider';
}

/// The entry [entryId], looked up among today's and yesterday's food (the
/// days an entry can still be changed in: [validateFoodTime]), or `null`
/// when it isn't there: deleted in the Health app, or older. A Health
/// error throws its [Failure] into `AsyncError`.
///
/// Auto-dispose family, keyed by the entry's id.

@ProviderFor(foodEntry)
final foodEntryProvider = FoodEntryFamily._();

/// The entry [entryId], looked up among today's and yesterday's food (the
/// days an entry can still be changed in: [validateFoodTime]), or `null`
/// when it isn't there: deleted in the Health app, or older. A Health
/// error throws its [Failure] into `AsyncError`.
///
/// Auto-dispose family, keyed by the entry's id.

final class FoodEntryProvider
    extends
        $FunctionalProvider<
          AsyncValue<FoodEntry?>,
          FoodEntry?,
          FutureOr<FoodEntry?>
        >
    with $FutureModifier<FoodEntry?>, $FutureProvider<FoodEntry?> {
  /// The entry [entryId], looked up among today's and yesterday's food (the
  /// days an entry can still be changed in: [validateFoodTime]), or `null`
  /// when it isn't there: deleted in the Health app, or older. A Health
  /// error throws its [Failure] into `AsyncError`.
  ///
  /// Auto-dispose family, keyed by the entry's id.
  FoodEntryProvider._({
    required FoodEntryFamily super.from,
    required String super.argument,
  }) : super(
         retry: _retryUnlessFailure,
         name: r'foodEntryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$foodEntryHash();

  @override
  String toString() {
    return r'foodEntryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<FoodEntry?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<FoodEntry?> create(Ref ref) {
    final argument = this.argument as String;
    return foodEntry(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FoodEntryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$foodEntryHash() => r'e3652dd7a15c35cd59ad056e38088dd2d538a87e';

/// The entry [entryId], looked up among today's and yesterday's food (the
/// days an entry can still be changed in: [validateFoodTime]), or `null`
/// when it isn't there: deleted in the Health app, or older. A Health
/// error throws its [Failure] into `AsyncError`.
///
/// Auto-dispose family, keyed by the entry's id.

final class FoodEntryFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<FoodEntry?>, String> {
  FoodEntryFamily._()
    : super(
        retry: _retryUnlessFailure,
        name: r'foodEntryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The entry [entryId], looked up among today's and yesterday's food (the
  /// days an entry can still be changed in: [validateFoodTime]), or `null`
  /// when it isn't there: deleted in the Health app, or older. A Health
  /// error throws its [Failure] into `AsyncError`.
  ///
  /// Auto-dispose family, keyed by the entry's id.

  FoodEntryProvider call(String entryId) =>
      FoodEntryProvider._(argument: entryId, from: this);

  @override
  String toString() => r'foodEntryProvider';
}

/// Changing or deleting one saved entry: `AsyncData(null)` until something
/// happens, `AsyncLoading` while Apple Health is written, `AsyncError` with
/// a typed [Failure] when it couldn't be (a [FoodLogWriteDeniedFailure]
/// when Steady may not write food).
///
/// Auto-dispose family, keyed by the entry's id: it belongs to the screen.
/// Each write holds a `KeepAliveLink` until it ends, so closing the screen
/// mid-write still refreshes Today.

@ProviderFor(FoodEntryController)
final foodEntryControllerProvider = FoodEntryControllerFamily._();

/// Changing or deleting one saved entry: `AsyncData(null)` until something
/// happens, `AsyncLoading` while Apple Health is written, `AsyncError` with
/// a typed [Failure] when it couldn't be (a [FoodLogWriteDeniedFailure]
/// when Steady may not write food).
///
/// Auto-dispose family, keyed by the entry's id: it belongs to the screen.
/// Each write holds a `KeepAliveLink` until it ends, so closing the screen
/// mid-write still refreshes Today.
final class FoodEntryControllerProvider
    extends $AsyncNotifierProvider<FoodEntryController, void> {
  /// Changing or deleting one saved entry: `AsyncData(null)` until something
  /// happens, `AsyncLoading` while Apple Health is written, `AsyncError` with
  /// a typed [Failure] when it couldn't be (a [FoodLogWriteDeniedFailure]
  /// when Steady may not write food).
  ///
  /// Auto-dispose family, keyed by the entry's id: it belongs to the screen.
  /// Each write holds a `KeepAliveLink` until it ends, so closing the screen
  /// mid-write still refreshes Today.
  FoodEntryControllerProvider._({
    required FoodEntryControllerFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'foodEntryControllerProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$foodEntryControllerHash();

  @override
  String toString() {
    return r'foodEntryControllerProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  FoodEntryController create() => FoodEntryController();

  @override
  bool operator ==(Object other) {
    return other is FoodEntryControllerProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$foodEntryControllerHash() =>
    r'0ae89b5e3b1394d1c35a33484168c6be484817eb';

/// Changing or deleting one saved entry: `AsyncData(null)` until something
/// happens, `AsyncLoading` while Apple Health is written, `AsyncError` with
/// a typed [Failure] when it couldn't be (a [FoodLogWriteDeniedFailure]
/// when Steady may not write food).
///
/// Auto-dispose family, keyed by the entry's id: it belongs to the screen.
/// Each write holds a `KeepAliveLink` until it ends, so closing the screen
/// mid-write still refreshes Today.

final class FoodEntryControllerFamily extends $Family
    with
        $ClassFamilyOverride<
          FoodEntryController,
          AsyncValue<void>,
          void,
          FutureOr<void>,
          String
        > {
  FoodEntryControllerFamily._()
    : super(
        retry: null,
        name: r'foodEntryControllerProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Changing or deleting one saved entry: `AsyncData(null)` until something
  /// happens, `AsyncLoading` while Apple Health is written, `AsyncError` with
  /// a typed [Failure] when it couldn't be (a [FoodLogWriteDeniedFailure]
  /// when Steady may not write food).
  ///
  /// Auto-dispose family, keyed by the entry's id: it belongs to the screen.
  /// Each write holds a `KeepAliveLink` until it ends, so closing the screen
  /// mid-write still refreshes Today.

  FoodEntryControllerProvider call(String entryId) =>
      FoodEntryControllerProvider._(argument: entryId, from: this);

  @override
  String toString() => r'foodEntryControllerProvider';
}

/// Changing or deleting one saved entry: `AsyncData(null)` until something
/// happens, `AsyncLoading` while Apple Health is written, `AsyncError` with
/// a typed [Failure] when it couldn't be (a [FoodLogWriteDeniedFailure]
/// when Steady may not write food).
///
/// Auto-dispose family, keyed by the entry's id: it belongs to the screen.
/// Each write holds a `KeepAliveLink` until it ends, so closing the screen
/// mid-write still refreshes Today.

abstract class _$FoodEntryController extends $AsyncNotifier<void> {
  late final _$args = ref.$arg as String;
  String get entryId => _$args;

  FutureOr<void> build(String entryId);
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
    return element.handleCreate(ref, () => build(_$args));
  }
}

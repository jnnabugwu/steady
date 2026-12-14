// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this device has the workout week: `false` by default, so the
/// parked Mac and tests that don't opt in never show it or touch the
/// providers below. `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.

@ProviderFor(workoutsSupportAvailable)
final workoutsSupportAvailableProvider = WorkoutsSupportAvailableProvider._();

/// Whether this device has the workout week: `false` by default, so the
/// parked Mac and tests that don't opt in never show it or touch the
/// providers below. `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.

final class WorkoutsSupportAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this device has the workout week: `false` by default, so the
  /// parked Mac and tests that don't opt in never show it or touch the
  /// providers below. `app/lib/providers.dart` sets it on iOS only.
  ///
  /// `keepAlive`: a constant for the app's lifetime.
  WorkoutsSupportAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutsSupportAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutsSupportAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return workoutsSupportAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$workoutsSupportAvailableHash() =>
    r'94cc909f2b92214c2a2d85c9aabb9588fd42a48f';

/// Where the plan, links and "yes" answers are kept (`workouts.json`,
/// device-only). Bound on iOS only.
///
/// `keepAlive`: cheap; the file store owns the queue that serialises its
/// writes.

@ProviderFor(workoutsRepository)
final workoutsRepositoryProvider = WorkoutsRepositoryProvider._();

/// Where the plan, links and "yes" answers are kept (`workouts.json`,
/// device-only). Bound on iOS only.
///
/// `keepAlive`: cheap; the file store owns the queue that serialises its
/// writes.

final class WorkoutsRepositoryProvider
    extends
        $FunctionalProvider<
          WorkoutsRepository,
          WorkoutsRepository,
          WorkoutsRepository
        >
    with $Provider<WorkoutsRepository> {
  /// Where the plan, links and "yes" answers are kept (`workouts.json`,
  /// device-only). Bound on iOS only.
  ///
  /// `keepAlive`: cheap; the file store owns the queue that serialises its
  /// writes.
  WorkoutsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutsRepositoryHash();

  @$internal
  @override
  $ProviderElement<WorkoutsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutsRepository create(Ref ref) {
    return workoutsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutsRepository>(value),
    );
  }
}

String _$workoutsRepositoryHash() =>
    r'76881e8b50e34627ece1b0f79e3b5d32eb11bb05';

/// The clock the workout week reads "today" from. Tests pin it.
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(workoutsClock)
final workoutsClockProvider = WorkoutsClockProvider._();

/// The clock the workout week reads "today" from. Tests pin it.
///
/// `keepAlive`: cheap and stateless.

final class WorkoutsClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// The clock the workout week reads "today" from. Tests pin it.
  ///
  /// `keepAlive`: cheap and stateless.
  WorkoutsClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutsClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutsClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return workoutsClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$workoutsClockHash() => r'0e70ba310d7b4e1f81a000b622bc26c8951cc87f';

/// Where the workout week reads Apple Health's workouts from, or `null`
/// where there's no Health (macOS, and tests that don't bind it).
///
/// Typed against `health_sync_domain` only. `app/lib/providers.dart` binds
/// it to the app's one `healthKitRepositoryProvider`.
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(workoutsHealthKitRepository)
final workoutsHealthKitRepositoryProvider =
    WorkoutsHealthKitRepositoryProvider._();

/// Where the workout week reads Apple Health's workouts from, or `null`
/// where there's no Health (macOS, and tests that don't bind it).
///
/// Typed against `health_sync_domain` only. `app/lib/providers.dart` binds
/// it to the app's one `healthKitRepositoryProvider`.
///
/// `keepAlive`: cheap and stateless.

final class WorkoutsHealthKitRepositoryProvider
    extends
        $FunctionalProvider<
          HealthKitRepository?,
          HealthKitRepository?,
          HealthKitRepository?
        >
    with $Provider<HealthKitRepository?> {
  /// Where the workout week reads Apple Health's workouts from, or `null`
  /// where there's no Health (macOS, and tests that don't bind it).
  ///
  /// Typed against `health_sync_domain` only. `app/lib/providers.dart` binds
  /// it to the app's one `healthKitRepositoryProvider`.
  ///
  /// `keepAlive`: cheap and stateless.
  WorkoutsHealthKitRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutsHealthKitRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutsHealthKitRepositoryHash();

  @$internal
  @override
  $ProviderElement<HealthKitRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HealthKitRepository? create(Ref ref) {
    return workoutsHealthKitRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HealthKitRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HealthKitRepository?>(value),
    );
  }
}

String _$workoutsHealthKitRepositoryHash() =>
    r'bd20aebbe251410a44fe463843861d03d6fe4fba';

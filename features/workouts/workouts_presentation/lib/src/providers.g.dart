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

/// Where the recorded workout types come from: the workout week's one Health
/// source, [workoutsHealthKitRepositoryProvider], so `null` where there's no
/// Health (the Mac, and tests that don't bind it) and the screens fall back
/// to Apple's list. Tests may override it alone.
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(workoutTypesReader)
final workoutTypesReaderProvider = WorkoutTypesReaderProvider._();

/// Where the recorded workout types come from: the workout week's one Health
/// source, [workoutsHealthKitRepositoryProvider], so `null` where there's no
/// Health (the Mac, and tests that don't bind it) and the screens fall back
/// to Apple's list. Tests may override it alone.
///
/// `keepAlive`: cheap and stateless.

final class WorkoutTypesReaderProvider
    extends
        $FunctionalProvider<
          RecordedWorkoutTypesReader?,
          RecordedWorkoutTypesReader?,
          RecordedWorkoutTypesReader?
        >
    with $Provider<RecordedWorkoutTypesReader?> {
  /// Where the recorded workout types come from: the workout week's one Health
  /// source, [workoutsHealthKitRepositoryProvider], so `null` where there's no
  /// Health (the Mac, and tests that don't bind it) and the screens fall back
  /// to Apple's list. Tests may override it alone.
  ///
  /// `keepAlive`: cheap and stateless.
  WorkoutTypesReaderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutTypesReaderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutTypesReaderHash();

  @$internal
  @override
  $ProviderElement<RecordedWorkoutTypesReader?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RecordedWorkoutTypesReader? create(Ref ref) {
    return workoutTypesReader(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecordedWorkoutTypesReader? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecordedWorkoutTypesReader?>(value),
    );
  }
}

String _$workoutTypesReaderHash() =>
    r'81179ebd9becd8dc04f18b659ecd7fcec448689e';

/// The workout types Apple Health has for the person from the last 90 days,
/// most recorded first. Empty when there's none, when Health isn't bound or
/// when it can't be read: the plan and links screens then offer Apple's
/// list instead (`appleWorkoutTypes`).
///
/// Auto-dispose: read again each time a screen opens, so a type that showed
/// up since is found.

@ProviderFor(recordedWorkoutTypes)
final recordedWorkoutTypesProvider = RecordedWorkoutTypesProvider._();

/// The workout types Apple Health has for the person from the last 90 days,
/// most recorded first. Empty when there's none, when Health isn't bound or
/// when it can't be read: the plan and links screens then offer Apple's
/// list instead (`appleWorkoutTypes`).
///
/// Auto-dispose: read again each time a screen opens, so a type that showed
/// up since is found.

final class RecordedWorkoutTypesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RecordedWorkoutType>>,
          List<RecordedWorkoutType>,
          FutureOr<List<RecordedWorkoutType>>
        >
    with
        $FutureModifier<List<RecordedWorkoutType>>,
        $FutureProvider<List<RecordedWorkoutType>> {
  /// The workout types Apple Health has for the person from the last 90 days,
  /// most recorded first. Empty when there's none, when Health isn't bound or
  /// when it can't be read: the plan and links screens then offer Apple's
  /// list instead (`appleWorkoutTypes`).
  ///
  /// Auto-dispose: read again each time a screen opens, so a type that showed
  /// up since is found.
  RecordedWorkoutTypesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recordedWorkoutTypesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recordedWorkoutTypesHash();

  @$internal
  @override
  $FutureProviderElement<List<RecordedWorkoutType>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RecordedWorkoutType>> create(Ref ref) {
    return recordedWorkoutTypes(ref);
  }
}

String _$recordedWorkoutTypesHash() =>
    r'eea0c27d56b41cbb11e15be7cf4dcd545cb22d23';

/// Recorded types with no choice yet ("Pickleball showed up"): asked once,
/// since a type the person chose for, "Not in the plan" included, is linked.
/// Only once some link exists: before that the links screen lists every type
/// to choose for, so a first visit isn't a string of questions.

@ProviderFor(unlinkedWorkoutTypes)
final unlinkedWorkoutTypesProvider = UnlinkedWorkoutTypesProvider._();

/// Recorded types with no choice yet ("Pickleball showed up"): asked once,
/// since a type the person chose for, "Not in the plan" included, is linked.
/// Only once some link exists: before that the links screen lists every type
/// to choose for, so a first visit isn't a string of questions.

final class UnlinkedWorkoutTypesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// Recorded types with no choice yet ("Pickleball showed up"): asked once,
  /// since a type the person chose for, "Not in the plan" included, is linked.
  /// Only once some link exists: before that the links screen lists every type
  /// to choose for, so a first visit isn't a string of questions.
  UnlinkedWorkoutTypesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unlinkedWorkoutTypesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unlinkedWorkoutTypesHash();

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    return unlinkedWorkoutTypes(ref);
  }
}

String _$unlinkedWorkoutTypesHash() =>
    r'6b67ac756167041fada94fad387628c5f9815ef7';

/// Whether Today's "Plan your workout week" card was answered "Not now".
/// In memory only, so a relaunch offers it again; it holds the person's
/// choice only until the plan exists.
///
/// `keepAlive`: has to outlive Today's rebuilds.

@ProviderFor(WorkoutSetupDismissal)
final workoutSetupDismissalProvider = WorkoutSetupDismissalProvider._();

/// Whether Today's "Plan your workout week" card was answered "Not now".
/// In memory only, so a relaunch offers it again; it holds the person's
/// choice only until the plan exists.
///
/// `keepAlive`: has to outlive Today's rebuilds.
final class WorkoutSetupDismissalProvider
    extends $NotifierProvider<WorkoutSetupDismissal, bool> {
  /// Whether Today's "Plan your workout week" card was answered "Not now".
  /// In memory only, so a relaunch offers it again; it holds the person's
  /// choice only until the plan exists.
  ///
  /// `keepAlive`: has to outlive Today's rebuilds.
  WorkoutSetupDismissalProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutSetupDismissalProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutSetupDismissalHash();

  @$internal
  @override
  WorkoutSetupDismissal create() => WorkoutSetupDismissal();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$workoutSetupDismissalHash() =>
    r'24d616457a9920f373332453ed880eb25e30b750';

/// Whether Today's "Plan your workout week" card was answered "Not now".
/// In memory only, so a relaunch offers it again; it holds the person's
/// choice only until the plan exists.
///
/// `keepAlive`: has to outlive Today's rebuilds.

abstract class _$WorkoutSetupDismissal extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether Today shows the "Plan your workout week" card: the workout week
/// is on this device, the plan has been read and is empty, and the person
/// hasn't said "Not now".

@ProviderFor(workoutSetupOffered)
final workoutSetupOfferedProvider = WorkoutSetupOfferedProvider._();

/// Whether Today shows the "Plan your workout week" card: the workout week
/// is on this device, the plan has been read and is empty, and the person
/// hasn't said "Not now".

final class WorkoutSetupOfferedProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Today shows the "Plan your workout week" card: the workout week
  /// is on this device, the plan has been read and is empty, and the person
  /// hasn't said "Not now".
  WorkoutSetupOfferedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutSetupOfferedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutSetupOfferedHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return workoutSetupOffered(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$workoutSetupOfferedHash() =>
    r'e32aeb357bc73ef34031ec3f95d61097707ddd99';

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

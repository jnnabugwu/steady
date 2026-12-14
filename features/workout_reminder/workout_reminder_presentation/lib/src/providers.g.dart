// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this device has the workout reminders: `false` by default, so the
/// parked Mac and tests that don't opt in never touch the providers below.
/// `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.

@ProviderFor(workoutReminderSupportAvailable)
final workoutReminderSupportAvailableProvider =
    WorkoutReminderSupportAvailableProvider._();

/// Whether this device has the workout reminders: `false` by default, so the
/// parked Mac and tests that don't opt in never touch the providers below.
/// `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.

final class WorkoutReminderSupportAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this device has the workout reminders: `false` by default, so the
  /// parked Mac and tests that don't opt in never touch the providers below.
  /// `app/lib/providers.dart` sets it on iOS only.
  ///
  /// `keepAlive`: a constant for the app's lifetime.
  WorkoutReminderSupportAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderSupportAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutReminderSupportAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return workoutReminderSupportAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$workoutReminderSupportAvailableHash() =>
    r'073b0a05c81e43bb7818f8bc2ca438af01de9eb8';

/// The phone's notifications for the workout reminders. Bound on iOS only,
/// to the `steady/workout_reminder` channel; tests use
/// `FakeWorkoutReminderScheduler`.
///
/// `keepAlive`: it holds the channel's listener for answers.

@ProviderFor(workoutReminderScheduler)
final workoutReminderSchedulerProvider = WorkoutReminderSchedulerProvider._();

/// The phone's notifications for the workout reminders. Bound on iOS only,
/// to the `steady/workout_reminder` channel; tests use
/// `FakeWorkoutReminderScheduler`.
///
/// `keepAlive`: it holds the channel's listener for answers.

final class WorkoutReminderSchedulerProvider
    extends
        $FunctionalProvider<
          WorkoutReminderScheduler,
          WorkoutReminderScheduler,
          WorkoutReminderScheduler
        >
    with $Provider<WorkoutReminderScheduler> {
  /// The phone's notifications for the workout reminders. Bound on iOS only,
  /// to the `steady/workout_reminder` channel; tests use
  /// `FakeWorkoutReminderScheduler`.
  ///
  /// `keepAlive`: it holds the channel's listener for answers.
  WorkoutReminderSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutReminderSchedulerHash();

  @$internal
  @override
  $ProviderElement<WorkoutReminderScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutReminderScheduler create(Ref ref) {
    return workoutReminderScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutReminderScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutReminderScheduler>(value),
    );
  }
}

String _$workoutReminderSchedulerHash() =>
    r'9ac05dfe53593e30ed6e5fbab1bd085056404c82';

/// Where the settings are kept (`workout_reminders.json`, device-only).
///
/// `keepAlive`: cheap; the file is the state.

@ProviderFor(workoutReminderSettingsRepository)
final workoutReminderSettingsRepositoryProvider =
    WorkoutReminderSettingsRepositoryProvider._();

/// Where the settings are kept (`workout_reminders.json`, device-only).
///
/// `keepAlive`: cheap; the file is the state.

final class WorkoutReminderSettingsRepositoryProvider
    extends
        $FunctionalProvider<
          WorkoutReminderSettingsRepository,
          WorkoutReminderSettingsRepository,
          WorkoutReminderSettingsRepository
        >
    with $Provider<WorkoutReminderSettingsRepository> {
  /// Where the settings are kept (`workout_reminders.json`, device-only).
  ///
  /// `keepAlive`: cheap; the file is the state.
  WorkoutReminderSettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderSettingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$workoutReminderSettingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<WorkoutReminderSettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutReminderSettingsRepository create(Ref ref) {
    return workoutReminderSettingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutReminderSettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutReminderSettingsRepository>(
        value,
      ),
    );
  }
}

String _$workoutReminderSettingsRepositoryHash() =>
    r'4c0e135cd56cc1049cc3598390427f7aaa3947f1';

/// The plan, links and answers the reminders read. The app binds it to the
/// workout week's store (CLAUDE.md §9).
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(workoutReminderReadWorkoutsData)
final workoutReminderReadWorkoutsDataProvider =
    WorkoutReminderReadWorkoutsDataProvider._();

/// The plan, links and answers the reminders read. The app binds it to the
/// workout week's store (CLAUDE.md §9).
///
/// `keepAlive`: cheap and stateless.

final class WorkoutReminderReadWorkoutsDataProvider
    extends
        $FunctionalProvider<
          WorkoutReminderReadWorkoutsData,
          WorkoutReminderReadWorkoutsData,
          WorkoutReminderReadWorkoutsData
        >
    with $Provider<WorkoutReminderReadWorkoutsData> {
  /// The plan, links and answers the reminders read. The app binds it to the
  /// workout week's store (CLAUDE.md §9).
  ///
  /// `keepAlive`: cheap and stateless.
  WorkoutReminderReadWorkoutsDataProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderReadWorkoutsDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutReminderReadWorkoutsDataHash();

  @$internal
  @override
  $ProviderElement<WorkoutReminderReadWorkoutsData> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutReminderReadWorkoutsData create(Ref ref) {
    return workoutReminderReadWorkoutsData(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutReminderReadWorkoutsData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutReminderReadWorkoutsData>(
        value,
      ),
    );
  }
}

String _$workoutReminderReadWorkoutsDataHash() =>
    r'b2b8223537fa7d3c4e8cf05aa87d4e8cde80e748';

/// Apple Health's workouts, read live. Unbound, it reads none.
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(workoutReminderReadHealthWorkouts)
final workoutReminderReadHealthWorkoutsProvider =
    WorkoutReminderReadHealthWorkoutsProvider._();

/// Apple Health's workouts, read live. Unbound, it reads none.
///
/// `keepAlive`: cheap and stateless.

final class WorkoutReminderReadHealthWorkoutsProvider
    extends
        $FunctionalProvider<
          WorkoutReminderReadHealthWorkouts,
          WorkoutReminderReadHealthWorkouts,
          WorkoutReminderReadHealthWorkouts
        >
    with $Provider<WorkoutReminderReadHealthWorkouts> {
  /// Apple Health's workouts, read live. Unbound, it reads none.
  ///
  /// `keepAlive`: cheap and stateless.
  WorkoutReminderReadHealthWorkoutsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderReadHealthWorkoutsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$workoutReminderReadHealthWorkoutsHash();

  @$internal
  @override
  $ProviderElement<WorkoutReminderReadHealthWorkouts> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutReminderReadHealthWorkouts create(Ref ref) {
    return workoutReminderReadHealthWorkouts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutReminderReadHealthWorkouts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutReminderReadHealthWorkouts>(
        value,
      ),
    );
  }
}

String _$workoutReminderReadHealthWorkoutsHash() =>
    r'79b84338ff574326439a7738f037dc28e7c53b71';

/// Where a "yes" given on the lock screen is saved.
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(workoutReminderSaveYes)
final workoutReminderSaveYesProvider = WorkoutReminderSaveYesProvider._();

/// Where a "yes" given on the lock screen is saved.
///
/// `keepAlive`: cheap and stateless.

final class WorkoutReminderSaveYesProvider
    extends
        $FunctionalProvider<
          WorkoutReminderSaveYes,
          WorkoutReminderSaveYes,
          WorkoutReminderSaveYes
        >
    with $Provider<WorkoutReminderSaveYes> {
  /// Where a "yes" given on the lock screen is saved.
  ///
  /// `keepAlive`: cheap and stateless.
  WorkoutReminderSaveYesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderSaveYesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutReminderSaveYesHash();

  @$internal
  @override
  $ProviderElement<WorkoutReminderSaveYes> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutReminderSaveYes create(Ref ref) {
    return workoutReminderSaveYes(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutReminderSaveYes value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutReminderSaveYes>(value),
    );
  }
}

String _$workoutReminderSaveYesHash() =>
    r'e26ca3f952e48aa7ed992f5fc14dd7bac320e619';

/// The clock the reminders schedule from. Tests pin it.
///
/// `keepAlive`: cheap and stateless.

@ProviderFor(workoutReminderClock)
final workoutReminderClockProvider = WorkoutReminderClockProvider._();

/// The clock the reminders schedule from. Tests pin it.
///
/// `keepAlive`: cheap and stateless.

final class WorkoutReminderClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// The clock the reminders schedule from. Tests pin it.
  ///
  /// `keepAlive`: cheap and stateless.
  WorkoutReminderClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutReminderClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutReminderClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return workoutReminderClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$workoutReminderClockHash() =>
    r'49ee37ad56b87a2c0525647d5b1099add1114aa5';

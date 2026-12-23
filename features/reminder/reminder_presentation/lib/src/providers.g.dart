// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether this device has the check-in reminder: `false` by default, so
/// the parked Mac and tests that don't opt in never show it or touch the
/// providers below. `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.

@ProviderFor(reminderSupportAvailable)
final reminderSupportAvailableProvider = ReminderSupportAvailableProvider._();

/// Whether this device has the check-in reminder: `false` by default, so
/// the parked Mac and tests that don't opt in never show it or touch the
/// providers below. `app/lib/providers.dart` sets it on iOS only.
///
/// `keepAlive`: a constant for the app's lifetime.

final class ReminderSupportAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this device has the check-in reminder: `false` by default, so
  /// the parked Mac and tests that don't opt in never show it or touch the
  /// providers below. `app/lib/providers.dart` sets it on iOS only.
  ///
  /// `keepAlive`: a constant for the app's lifetime.
  ReminderSupportAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSupportAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSupportAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return reminderSupportAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$reminderSupportAvailableHash() =>
    r'e15c99e79e3498140b0eedc4b3e2a958c9168e0d';

/// The phone's notifications. Bound on iOS only, to the
/// `steady/checkin_reminder` channel; tests use `FakeReminderScheduler`.
///
/// `keepAlive`: it holds the channel's listener for answers.

@ProviderFor(reminderScheduler)
final reminderSchedulerProvider = ReminderSchedulerProvider._();

/// The phone's notifications. Bound on iOS only, to the
/// `steady/checkin_reminder` channel; tests use `FakeReminderScheduler`.
///
/// `keepAlive`: it holds the channel's listener for answers.

final class ReminderSchedulerProvider
    extends
        $FunctionalProvider<
          ReminderScheduler,
          ReminderScheduler,
          ReminderScheduler
        >
    with $Provider<ReminderScheduler> {
  /// The phone's notifications. Bound on iOS only, to the
  /// `steady/checkin_reminder` channel; tests use `FakeReminderScheduler`.
  ///
  /// `keepAlive`: it holds the channel's listener for answers.
  ReminderSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSchedulerHash();

  @$internal
  @override
  $ProviderElement<ReminderScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReminderScheduler create(Ref ref) {
    return reminderScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderScheduler>(value),
    );
  }
}

String _$reminderSchedulerHash() => r'3924d1eb0ad15e08e3c08ace2841619da65a3cd3';

/// Where the reminder's setting is kept (`reminder.json`, device-only).
///
/// `keepAlive`: cheap; the file is the state.

@ProviderFor(reminderSettingsRepository)
final reminderSettingsRepositoryProvider =
    ReminderSettingsRepositoryProvider._();

/// Where the reminder's setting is kept (`reminder.json`, device-only).
///
/// `keepAlive`: cheap; the file is the state.

final class ReminderSettingsRepositoryProvider
    extends
        $FunctionalProvider<
          ReminderSettingsRepository,
          ReminderSettingsRepository,
          ReminderSettingsRepository
        >
    with $Provider<ReminderSettingsRepository> {
  /// Where the reminder's setting is kept (`reminder.json`, device-only).
  ///
  /// `keepAlive`: cheap; the file is the state.
  ReminderSettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSettingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSettingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReminderSettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReminderSettingsRepository create(Ref ref) {
    return reminderSettingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderSettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderSettingsRepository>(value),
    );
  }
}

String _$reminderSettingsRepositoryHash() =>
    r'4c1cc3d65b17515469e3d080d90b64afc85c87fc';

/// The check-ins the reminder reads (which days are answered) and writes
/// (answers given on the notification). The app binds it to the shared
/// store's check-in repository (CLAUDE.md §9).
///
/// `keepAlive`: repositories are cheap and stateless (D6).

@ProviderFor(reminderCheckInRepository)
final reminderCheckInRepositoryProvider = ReminderCheckInRepositoryProvider._();

/// The check-ins the reminder reads (which days are answered) and writes
/// (answers given on the notification). The app binds it to the shared
/// store's check-in repository (CLAUDE.md §9).
///
/// `keepAlive`: repositories are cheap and stateless (D6).

final class ReminderCheckInRepositoryProvider
    extends
        $FunctionalProvider<
          CheckInRepository,
          CheckInRepository,
          CheckInRepository
        >
    with $Provider<CheckInRepository> {
  /// The check-ins the reminder reads (which days are answered) and writes
  /// (answers given on the notification). The app binds it to the shared
  /// store's check-in repository (CLAUDE.md §9).
  ///
  /// `keepAlive`: repositories are cheap and stateless (D6).
  ReminderCheckInRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderCheckInRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderCheckInRepositoryHash();

  @$internal
  @override
  $ProviderElement<CheckInRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CheckInRepository create(Ref ref) {
    return reminderCheckInRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckInRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckInRepository>(value),
    );
  }
}

String _$reminderCheckInRepositoryHash() =>
    r'0de5a9a6aaace7716622994355343c35d227941a';

/// The clock the reminder schedules from. Tests pin it.
///
/// `keepAlive`: cheap and stateless (D6).
/// This device's weekly promises (#398), or `null` where there are none:
/// the notification then asks about logging.

@ProviderFor(reminderPromiseRepository)
final reminderPromiseRepositoryProvider = ReminderPromiseRepositoryProvider._();

/// The clock the reminder schedules from. Tests pin it.
///
/// `keepAlive`: cheap and stateless (D6).
/// This device's weekly promises (#398), or `null` where there are none:
/// the notification then asks about logging.

final class ReminderPromiseRepositoryProvider
    extends
        $FunctionalProvider<
          PromiseRepository?,
          PromiseRepository?,
          PromiseRepository?
        >
    with $Provider<PromiseRepository?> {
  /// The clock the reminder schedules from. Tests pin it.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  /// This device's weekly promises (#398), or `null` where there are none:
  /// the notification then asks about logging.
  ReminderPromiseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderPromiseRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderPromiseRepositoryHash();

  @$internal
  @override
  $ProviderElement<PromiseRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PromiseRepository? create(Ref ref) {
    return reminderPromiseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PromiseRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PromiseRepository?>(value),
    );
  }
}

String _$reminderPromiseRepositoryHash() =>
    r'f623efb1d8ed0cf8760657f5fd66a273c4b9ade8';

@ProviderFor(reminderClock)
final reminderClockProvider = ReminderClockProvider._();

final class ReminderClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  ReminderClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return reminderClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$reminderClockHash() => r'487cf70baca1d734c2674f9fafa77f1f394b1bcf';

/// Called after the setting is changed in Settings (on, off, the time),
/// once it's saved and the schedule follows, so the app can re-read
/// whatever depends on it (Today's announcement). A no-op unless the app
/// binds it.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(reminderSettingsChanged)
final reminderSettingsChangedProvider = ReminderSettingsChangedProvider._();

/// Called after the setting is changed in Settings (on, off, the time),
/// once it's saved and the schedule follows, so the app can re-read
/// whatever depends on it (Today's announcement). A no-op unless the app
/// binds it.
///
/// `keepAlive`: cheap and stateless (D6).

final class ReminderSettingsChangedProvider
    extends
        $FunctionalProvider<void Function(), void Function(), void Function()>
    with $Provider<void Function()> {
  /// Called after the setting is changed in Settings (on, off, the time),
  /// once it's saved and the schedule follows, so the app can re-read
  /// whatever depends on it (Today's announcement). A no-op unless the app
  /// binds it.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ReminderSettingsChangedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSettingsChangedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSettingsChangedHash();

  @$internal
  @override
  $ProviderElement<void Function()> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void Function() create(Ref ref) {
    return reminderSettingsChanged(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void Function()>(value),
    );
  }
}

String _$reminderSettingsChangedHash() =>
    r'9067def90367ec85a5e6113c9567aadc356ffa74';

/// Called after answers given on the notification are saved, with the days
/// they were for, so the app can re-read whatever shows check-ins. A no-op
/// unless the app binds it.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(reminderAnswersSaved)
final reminderAnswersSavedProvider = ReminderAnswersSavedProvider._();

/// Called after answers given on the notification are saved, with the days
/// they were for, so the app can re-read whatever shows check-ins. A no-op
/// unless the app binds it.
///
/// `keepAlive`: cheap and stateless (D6).

final class ReminderAnswersSavedProvider
    extends
        $FunctionalProvider<
          void Function(List<DateTime> days),
          void Function(List<DateTime> days),
          void Function(List<DateTime> days)
        >
    with $Provider<void Function(List<DateTime> days)> {
  /// Called after answers given on the notification are saved, with the days
  /// they were for, so the app can re-read whatever shows check-ins. A no-op
  /// unless the app binds it.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ReminderAnswersSavedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderAnswersSavedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderAnswersSavedHash();

  @$internal
  @override
  $ProviderElement<void Function(List<DateTime> days)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  void Function(List<DateTime> days) create(Ref ref) {
    return reminderAnswersSaved(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void Function(List<DateTime> days) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void Function(List<DateTime> days)>(
        value,
      ),
    );
  }
}

String _$reminderAnswersSavedHash() =>
    r'171a61e4d14fa7a81ccbd409bade2e9c450622ba';

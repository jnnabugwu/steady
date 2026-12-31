// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The `CheckInRepository` this feature reads and writes through.
///
/// Typed against the domain interface only: this package never depends on
/// `checkin_data` (CLAUDE.md §3). `app/lib/providers.dart` overrides it with
/// the real implementation in `appProviderOverrides` (CLAUDE.md §9); tests
/// override it with a fake. Reading it without an override throws.
///
/// `keepAlive`: repositories are cheap and stateless, so recreating one
/// gains nothing (D6).

@ProviderFor(checkInRepository)
final checkInRepositoryProvider = CheckInRepositoryProvider._();

/// The `CheckInRepository` this feature reads and writes through.
///
/// Typed against the domain interface only: this package never depends on
/// `checkin_data` (CLAUDE.md §3). `app/lib/providers.dart` overrides it with
/// the real implementation in `appProviderOverrides` (CLAUDE.md §9); tests
/// override it with a fake. Reading it without an override throws.
///
/// `keepAlive`: repositories are cheap and stateless, so recreating one
/// gains nothing (D6).

final class CheckInRepositoryProvider
    extends
        $FunctionalProvider<
          CheckInRepository,
          CheckInRepository,
          CheckInRepository
        >
    with $Provider<CheckInRepository> {
  /// The `CheckInRepository` this feature reads and writes through.
  ///
  /// Typed against the domain interface only: this package never depends on
  /// `checkin_data` (CLAUDE.md §3). `app/lib/providers.dart` overrides it with
  /// the real implementation in `appProviderOverrides` (CLAUDE.md §9); tests
  /// override it with a fake. Reading it without an override throws.
  ///
  /// `keepAlive`: repositories are cheap and stateless, so recreating one
  /// gains nothing (D6).
  CheckInRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkInRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkInRepositoryHash();

  @$internal
  @override
  $ProviderElement<CheckInRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CheckInRepository create(Ref ref) {
    return checkInRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckInRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckInRepository>(value),
    );
  }
}

String _$checkInRepositoryHash() => r'0b972afee6d70d759b605ec3bc781363f55dd82b';

/// The read-only `MetricsRepository` the week share card reads through.
///
/// One range read covers the whole week: each `DailyMetric` row carries the
/// day's logging status plus the opt-in calories and steps. Typed against
/// `metrics_domain` only, never `metrics_data` or `metrics_presentation`
/// (CLAUDE.md §2–§3). `app/lib/providers.dart` overrides it so it reads the
/// shared `DailyMetricRepository`; tests override it with a fake. Reading it
/// without an override throws.
///
/// `keepAlive`: repositories are cheap and stateless (D6).

@ProviderFor(weekMetricsRepository)
final weekMetricsRepositoryProvider = WeekMetricsRepositoryProvider._();

/// The read-only `MetricsRepository` the week share card reads through.
///
/// One range read covers the whole week: each `DailyMetric` row carries the
/// day's logging status plus the opt-in calories and steps. Typed against
/// `metrics_domain` only, never `metrics_data` or `metrics_presentation`
/// (CLAUDE.md §2–§3). `app/lib/providers.dart` overrides it so it reads the
/// shared `DailyMetricRepository`; tests override it with a fake. Reading it
/// without an override throws.
///
/// `keepAlive`: repositories are cheap and stateless (D6).

final class WeekMetricsRepositoryProvider
    extends
        $FunctionalProvider<
          MetricsRepository,
          MetricsRepository,
          MetricsRepository
        >
    with $Provider<MetricsRepository> {
  /// The read-only `MetricsRepository` the week share card reads through.
  ///
  /// One range read covers the whole week: each `DailyMetric` row carries the
  /// day's logging status plus the opt-in calories and steps. Typed against
  /// `metrics_domain` only, never `metrics_data` or `metrics_presentation`
  /// (CLAUDE.md §2–§3). `app/lib/providers.dart` overrides it so it reads the
  /// shared `DailyMetricRepository`; tests override it with a fake. Reading it
  /// without an override throws.
  ///
  /// `keepAlive`: repositories are cheap and stateless (D6).
  WeekMetricsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weekMetricsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weekMetricsRepositoryHash();

  @$internal
  @override
  $ProviderElement<MetricsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MetricsRepository create(Ref ref) {
    return weekMetricsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MetricsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MetricsRepository>(value),
    );
  }
}

String _$weekMetricsRepositoryHash() =>
    r'1dacaf00efbbb200564fe8c0de87ad7715693297';

/// How a rendered week card leaves the app. Defaults to the system share
/// sheet ([shareViaSystemSheet]); tests override it so they never reach the
/// share_plus plugin.
///
/// `keepAlive`: a stateless function, so recreating it gains nothing. It
/// never holds the PNG; bytes are passed per call and dropped after.

@ProviderFor(weekCardSharer)
final weekCardSharerProvider = WeekCardSharerProvider._();

/// How a rendered week card leaves the app. Defaults to the system share
/// sheet ([shareViaSystemSheet]); tests override it so they never reach the
/// share_plus plugin.
///
/// `keepAlive`: a stateless function, so recreating it gains nothing. It
/// never holds the PNG; bytes are passed per call and dropped after.

final class WeekCardSharerProvider
    extends $FunctionalProvider<WeekCardSharer, WeekCardSharer, WeekCardSharer>
    with $Provider<WeekCardSharer> {
  /// How a rendered week card leaves the app. Defaults to the system share
  /// sheet ([shareViaSystemSheet]); tests override it so they never reach the
  /// share_plus plugin.
  ///
  /// `keepAlive`: a stateless function, so recreating it gains nothing. It
  /// never holds the PNG; bytes are passed per call and dropped after.
  WeekCardSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weekCardSharerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weekCardSharerHash();

  @$internal
  @override
  $ProviderElement<WeekCardSharer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WeekCardSharer create(Ref ref) {
    return weekCardSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WeekCardSharer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WeekCardSharer>(value),
    );
  }
}

String _$weekCardSharerHash() => r'f541e8cf01b63a21af285437c74963169e2162ba';

/// The clock the check-in screen reads "now" from, to tell which day of the
/// week's cairn is today (and so which days are still to come). Defaults to
/// [DateTime.now]; tests pin it.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(checkInClock)
final checkInClockProvider = CheckInClockProvider._();

/// The clock the check-in screen reads "now" from, to tell which day of the
/// week's cairn is today (and so which days are still to come). Defaults to
/// [DateTime.now]; tests pin it.
///
/// `keepAlive`: cheap and stateless (D6).

final class CheckInClockProvider
    extends $FunctionalProvider<CheckInClock, CheckInClock, CheckInClock>
    with $Provider<CheckInClock> {
  /// The clock the check-in screen reads "now" from, to tell which day of the
  /// week's cairn is today (and so which days are still to come). Defaults to
  /// [DateTime.now]; tests pin it.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  CheckInClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkInClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkInClockHash();

  @$internal
  @override
  $ProviderElement<CheckInClock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CheckInClock create(Ref ref) {
    return checkInClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CheckInClock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CheckInClock>(value),
    );
  }
}

String _$checkInClockHash() => r'0e8e9089716c792c9e7aeab6f7ee8efd6817c2fd';

/// Today's date (local midnight), as the check-in and cairn cards and the
/// app's Today screen read it. Built from [checkInClockProvider], so tests
/// pin it through the clock. The clock's value is read in local time, so a
/// UTC clock still gives the local calendar date.
///
/// **Rolls over at midnight** through [refreshToday]: the app root calls it
/// from a timer set for the next local midnight ([untilNextMidnight]) and on
/// every return to the foreground (a timer can fire late while the device
/// sleeps). A screen left open overnight then moves to the new day, and the
/// date-keyed families its watchers key on (`checkInControllerProvider`,
/// `weekCardControllerProvider`, ...) move with it. The timer lives in the
/// widget tree, not here, so it ends with the app's root widget.
///
/// `keepAlive`: one value for the whole app.

@ProviderFor(CheckInToday)
final checkInTodayProvider = CheckInTodayProvider._();

/// Today's date (local midnight), as the check-in and cairn cards and the
/// app's Today screen read it. Built from [checkInClockProvider], so tests
/// pin it through the clock. The clock's value is read in local time, so a
/// UTC clock still gives the local calendar date.
///
/// **Rolls over at midnight** through [refreshToday]: the app root calls it
/// from a timer set for the next local midnight ([untilNextMidnight]) and on
/// every return to the foreground (a timer can fire late while the device
/// sleeps). A screen left open overnight then moves to the new day, and the
/// date-keyed families its watchers key on (`checkInControllerProvider`,
/// `weekCardControllerProvider`, ...) move with it. The timer lives in the
/// widget tree, not here, so it ends with the app's root widget.
///
/// `keepAlive`: one value for the whole app.
final class CheckInTodayProvider
    extends $NotifierProvider<CheckInToday, DateTime> {
  /// Today's date (local midnight), as the check-in and cairn cards and the
  /// app's Today screen read it. Built from [checkInClockProvider], so tests
  /// pin it through the clock. The clock's value is read in local time, so a
  /// UTC clock still gives the local calendar date.
  ///
  /// **Rolls over at midnight** through [refreshToday]: the app root calls it
  /// from a timer set for the next local midnight ([untilNextMidnight]) and on
  /// every return to the foreground (a timer can fire late while the device
  /// sleeps). A screen left open overnight then moves to the new day, and the
  /// date-keyed families its watchers key on (`checkInControllerProvider`,
  /// `weekCardControllerProvider`, ...) move with it. The timer lives in the
  /// widget tree, not here, so it ends with the app's root widget.
  ///
  /// `keepAlive`: one value for the whole app.
  CheckInTodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'checkInTodayProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$checkInTodayHash();

  @$internal
  @override
  CheckInToday create() => CheckInToday();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$checkInTodayHash() => r'b327da59413234c941e99468ba9b71d09f0c5deb';

/// Today's date (local midnight), as the check-in and cairn cards and the
/// app's Today screen read it. Built from [checkInClockProvider], so tests
/// pin it through the clock. The clock's value is read in local time, so a
/// UTC clock still gives the local calendar date.
///
/// **Rolls over at midnight** through [refreshToday]: the app root calls it
/// from a timer set for the next local midnight ([untilNextMidnight]) and on
/// every return to the foreground (a timer can fire late while the device
/// sleeps). A screen left open overnight then moves to the new day, and the
/// date-keyed families its watchers key on (`checkInControllerProvider`,
/// `weekCardControllerProvider`, ...) move with it. The timer lives in the
/// widget tree, not here, so it ends with the app's root widget.
///
/// `keepAlive`: one value for the whole app.

abstract class _$CheckInToday extends $Notifier<DateTime> {
  DateTime build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateTime, DateTime>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateTime, DateTime>,
              DateTime,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether this device has the weekly promise (#398): `false` by default, so
/// the parked Mac and tests that don't bind it keep the logging check-in.

@ProviderFor(promiseSupportAvailable)
final promiseSupportAvailableProvider = PromiseSupportAvailableProvider._();

/// Whether this device has the weekly promise (#398): `false` by default, so
/// the parked Mac and tests that don't bind it keep the logging check-in.

final class PromiseSupportAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether this device has the weekly promise (#398): `false` by default, so
  /// the parked Mac and tests that don't bind it keep the logging check-in.
  PromiseSupportAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'promiseSupportAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$promiseSupportAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return promiseSupportAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$promiseSupportAvailableHash() =>
    r'f0af7b9c0a92d61b3dc77c19bb640ffb13497ba9';

/// Where promises are kept. Bound on iOS only.

@ProviderFor(promiseRepository)
final promiseRepositoryProvider = PromiseRepositoryProvider._();

/// Where promises are kept. Bound on iOS only.

final class PromiseRepositoryProvider
    extends
        $FunctionalProvider<
          PromiseRepository,
          PromiseRepository,
          PromiseRepository
        >
    with $Provider<PromiseRepository> {
  /// Where promises are kept. Bound on iOS only.
  PromiseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'promiseRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$promiseRepositoryHash();

  @$internal
  @override
  $ProviderElement<PromiseRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PromiseRepository create(Ref ref) {
    return promiseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PromiseRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PromiseRepository>(value),
    );
  }
}

String _$promiseRepositoryHash() => r'3c7b4f7574425bf0db6abc626a6ff89d03c13b7f';

/// Called after a promise is saved, so the app can reschedule the reminder.

@ProviderFor(promisesChanged)
final promisesChangedProvider = PromisesChangedProvider._();

/// Called after a promise is saved, so the app can reschedule the reminder.

final class PromisesChangedProvider
    extends
        $FunctionalProvider<void Function(), void Function(), void Function()>
    with $Provider<void Function()> {
  /// Called after a promise is saved, so the app can reschedule the reminder.
  PromisesChangedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'promisesChangedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$promisesChangedHash();

  @$internal
  @override
  $ProviderElement<void Function()> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void Function() create(Ref ref) {
    return promisesChanged(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void Function()>(value),
    );
  }
}

String _$promisesChangedHash() => r'abe312fc3e1c9a20edf3bfd2d473eae6466f07f8';

/// Whether Charles moves by himself (#518): breathing, blinking, z's, dozing
/// off and the morning stretch. `main.dart` turns it on. Off by default, since
/// a screen that never stops moving never settles, and tests wait for that.
/// What the person starts (a check-in, a tap) plays either way.

@ProviderFor(charlesIdles)
final charlesIdlesProvider = CharlesIdlesProvider._();

/// Whether Charles moves by himself (#518): breathing, blinking, z's, dozing
/// off and the morning stretch. `main.dart` turns it on. Off by default, since
/// a screen that never stops moving never settles, and tests wait for that.
/// What the person starts (a check-in, a tap) plays either way.

final class CharlesIdlesProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Charles moves by himself (#518): breathing, blinking, z's, dozing
  /// off and the morning stretch. `main.dart` turns it on. Off by default, since
  /// a screen that never stops moving never settles, and tests wait for that.
  /// What the person starts (a check-in, a tap) plays either way.
  CharlesIdlesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'charlesIdlesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$charlesIdlesHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return charlesIdles(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$charlesIdlesHash() => r'bd2387a5461155e1746f6223c5de949c1d9f0d6d';

/// The day Charles last had his morning stretch, or `null` for not since
/// Steady was opened. In memory only: a relaunch the same morning may show it
/// again.

@ProviderFor(MorningStretch)
final morningStretchProvider = MorningStretchProvider._();

/// The day Charles last had his morning stretch, or `null` for not since
/// Steady was opened. In memory only: a relaunch the same morning may show it
/// again.
final class MorningStretchProvider
    extends $NotifierProvider<MorningStretch, DateTime?> {
  /// The day Charles last had his morning stretch, or `null` for not since
  /// Steady was opened. In memory only: a relaunch the same morning may show it
  /// again.
  MorningStretchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'morningStretchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$morningStretchHash();

  @$internal
  @override
  MorningStretch create() => MorningStretch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime?>(value),
    );
  }
}

String _$morningStretchHash() => r'510154f140025faecd8d7994839d7d1c41ea9e73';

/// The day Charles last had his morning stretch, or `null` for not since
/// Steady was opened. In memory only: a relaunch the same morning may show it
/// again.

abstract class _$MorningStretch extends $Notifier<DateTime?> {
  DateTime? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateTime?, DateTime?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateTime?, DateTime?>,
              DateTime?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The `DailyMetricRepository` the export reads every row from.
///
/// Typed against the shared domain interface only: this package never
/// depends on a `*_data` package (CLAUDE.md §3). `app/lib/providers.dart`
/// overrides it with `ref.watch(dailyMetricRepositoryProvider)`, the single
/// shared store (CLAUDE.md §9), so the export sees exactly what checkin and
/// pdf_import wrote. Reading it without an override throws.
///
/// `keepAlive`: the shared store must not be disposed (D6).

@ProviderFor(exportDailyMetricRepository)
final exportDailyMetricRepositoryProvider =
    ExportDailyMetricRepositoryProvider._();

/// The `DailyMetricRepository` the export reads every row from.
///
/// Typed against the shared domain interface only: this package never
/// depends on a `*_data` package (CLAUDE.md §3). `app/lib/providers.dart`
/// overrides it with `ref.watch(dailyMetricRepositoryProvider)`, the single
/// shared store (CLAUDE.md §9), so the export sees exactly what checkin and
/// pdf_import wrote. Reading it without an override throws.
///
/// `keepAlive`: the shared store must not be disposed (D6).

final class ExportDailyMetricRepositoryProvider
    extends
        $FunctionalProvider<
          DailyMetricRepository,
          DailyMetricRepository,
          DailyMetricRepository
        >
    with $Provider<DailyMetricRepository> {
  /// The `DailyMetricRepository` the export reads every row from.
  ///
  /// Typed against the shared domain interface only: this package never
  /// depends on a `*_data` package (CLAUDE.md §3). `app/lib/providers.dart`
  /// overrides it with `ref.watch(dailyMetricRepositoryProvider)`, the single
  /// shared store (CLAUDE.md §9), so the export sees exactly what checkin and
  /// pdf_import wrote. Reading it without an override throws.
  ///
  /// `keepAlive`: the shared store must not be disposed (D6).
  ExportDailyMetricRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportDailyMetricRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportDailyMetricRepositoryHash();

  @$internal
  @override
  $ProviderElement<DailyMetricRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DailyMetricRepository create(Ref ref) {
    return exportDailyMetricRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DailyMetricRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DailyMetricRepository>(value),
    );
  }
}

String _$exportDailyMetricRepositoryHash() =>
    r'ee986f305e2fad42b87d4083785b7e165f1bc34c';

/// The `CoachRepository` the export reads coach sessions from, or `null`
/// where this device has no coach (the Mac).
///
/// Typed against `coach_domain` only, never `coach_data` (CLAUDE.md §3).
/// `null` by default; `app/lib/providers.dart` binds it on iOS only, to the
/// coach's own `coachRepositoryProvider`. While it's `null` the export has
/// no `coachSessions` and the screen doesn't mention them. Only each
/// session's date, kind and summary are exported, never the transcript.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(exportCoachRepository)
final exportCoachRepositoryProvider = ExportCoachRepositoryProvider._();

/// The `CoachRepository` the export reads coach sessions from, or `null`
/// where this device has no coach (the Mac).
///
/// Typed against `coach_domain` only, never `coach_data` (CLAUDE.md §3).
/// `null` by default; `app/lib/providers.dart` binds it on iOS only, to the
/// coach's own `coachRepositoryProvider`. While it's `null` the export has
/// no `coachSessions` and the screen doesn't mention them. Only each
/// session's date, kind and summary are exported, never the transcript.
///
/// `keepAlive`: cheap and stateless (D6).

final class ExportCoachRepositoryProvider
    extends
        $FunctionalProvider<
          CoachRepository?,
          CoachRepository?,
          CoachRepository?
        >
    with $Provider<CoachRepository?> {
  /// The `CoachRepository` the export reads coach sessions from, or `null`
  /// where this device has no coach (the Mac).
  ///
  /// Typed against `coach_domain` only, never `coach_data` (CLAUDE.md §3).
  /// `null` by default; `app/lib/providers.dart` binds it on iOS only, to the
  /// coach's own `coachRepositoryProvider`. While it's `null` the export has
  /// no `coachSessions` and the screen doesn't mention them. Only each
  /// session's date, kind and summary are exported, never the transcript.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ExportCoachRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportCoachRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportCoachRepositoryHash();

  @$internal
  @override
  $ProviderElement<CoachRepository?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CoachRepository? create(Ref ref) {
    return exportCoachRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CoachRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CoachRepository?>(value),
    );
  }
}

String _$exportCoachRepositoryHash() =>
    r'30196d3851a8cc059679cf0174f630f30322e271';

/// The `SavedFoodRepository` the export reads saved foods from (#237), or
/// `null` where this device has no food logging (the Mac).
///
/// Typed against `food_log_domain` only, never `food_log_data` (CLAUDE.md
/// §3). `null` by default; `app/lib/providers.dart` binds it on iOS only,
/// to food logging's own `savedFoodRepositoryProvider`. While it's `null`
/// the export has no `savedFoods`.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(exportSavedFoodRepository)
final exportSavedFoodRepositoryProvider = ExportSavedFoodRepositoryProvider._();

/// The `SavedFoodRepository` the export reads saved foods from (#237), or
/// `null` where this device has no food logging (the Mac).
///
/// Typed against `food_log_domain` only, never `food_log_data` (CLAUDE.md
/// §3). `null` by default; `app/lib/providers.dart` binds it on iOS only,
/// to food logging's own `savedFoodRepositoryProvider`. While it's `null`
/// the export has no `savedFoods`.
///
/// `keepAlive`: cheap and stateless (D6).

final class ExportSavedFoodRepositoryProvider
    extends
        $FunctionalProvider<
          SavedFoodRepository?,
          SavedFoodRepository?,
          SavedFoodRepository?
        >
    with $Provider<SavedFoodRepository?> {
  /// The `SavedFoodRepository` the export reads saved foods from (#237), or
  /// `null` where this device has no food logging (the Mac).
  ///
  /// Typed against `food_log_domain` only, never `food_log_data` (CLAUDE.md
  /// §3). `null` by default; `app/lib/providers.dart` binds it on iOS only,
  /// to food logging's own `savedFoodRepositoryProvider`. While it's `null`
  /// the export has no `savedFoods`.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ExportSavedFoodRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportSavedFoodRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportSavedFoodRepositoryHash();

  @$internal
  @override
  $ProviderElement<SavedFoodRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SavedFoodRepository? create(Ref ref) {
    return exportSavedFoodRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SavedFoodRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SavedFoodRepository?>(value),
    );
  }
}

String _$exportSavedFoodRepositoryHash() =>
    r'356f16006f40ff195fe3cd04d4881dff0e007669';

/// The `MealRepository` the export reads saved meals from (My meals,
/// #371), or `null` where this device has no food logging (the Mac).
/// Bound on iOS only, like [exportSavedFoodRepositoryProvider]; typed
/// against `food_log_domain` only.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(exportMealRepository)
final exportMealRepositoryProvider = ExportMealRepositoryProvider._();

/// The `MealRepository` the export reads saved meals from (My meals,
/// #371), or `null` where this device has no food logging (the Mac).
/// Bound on iOS only, like [exportSavedFoodRepositoryProvider]; typed
/// against `food_log_domain` only.
///
/// `keepAlive`: cheap and stateless (D6).

final class ExportMealRepositoryProvider
    extends
        $FunctionalProvider<MealRepository?, MealRepository?, MealRepository?>
    with $Provider<MealRepository?> {
  /// The `MealRepository` the export reads saved meals from (My meals,
  /// #371), or `null` where this device has no food logging (the Mac).
  /// Bound on iOS only, like [exportSavedFoodRepositoryProvider]; typed
  /// against `food_log_domain` only.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ExportMealRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportMealRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportMealRepositoryHash();

  @$internal
  @override
  $ProviderElement<MealRepository?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  MealRepository? create(Ref ref) {
    return exportMealRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MealRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MealRepository?>(value),
    );
  }
}

String _$exportMealRepositoryHash() =>
    r'394256deec0fd0b6db5f8435f72c57faf3e3bda1';

/// The `PromiseRepository` the export reads weekly promises from (#401), or
/// `null` where this device has none (the Mac). Bound on iOS only; typed
/// against `checkin_domain` only.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(exportPromiseRepository)
final exportPromiseRepositoryProvider = ExportPromiseRepositoryProvider._();

/// The `PromiseRepository` the export reads weekly promises from (#401), or
/// `null` where this device has none (the Mac). Bound on iOS only; typed
/// against `checkin_domain` only.
///
/// `keepAlive`: cheap and stateless (D6).

final class ExportPromiseRepositoryProvider
    extends
        $FunctionalProvider<
          PromiseRepository?,
          PromiseRepository?,
          PromiseRepository?
        >
    with $Provider<PromiseRepository?> {
  /// The `PromiseRepository` the export reads weekly promises from (#401), or
  /// `null` where this device has none (the Mac). Bound on iOS only; typed
  /// against `checkin_domain` only.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ExportPromiseRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportPromiseRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportPromiseRepositoryHash();

  @$internal
  @override
  $ProviderElement<PromiseRepository?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PromiseRepository? create(Ref ref) {
    return exportPromiseRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PromiseRepository? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PromiseRepository?>(value),
    );
  }
}

String _$exportPromiseRepositoryHash() =>
    r'f424f5d9479b4719cdd340938b9a23c07e154b9b';

/// Hands the finished export file to the system share sheet.
///
/// Defaults to the real `share_plus` implementation, which needs no
/// app-level binding. Tests override it so they never reach the plugin.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(exportFileSharer)
final exportFileSharerProvider = ExportFileSharerProvider._();

/// Hands the finished export file to the system share sheet.
///
/// Defaults to the real `share_plus` implementation, which needs no
/// app-level binding. Tests override it so they never reach the plugin.
///
/// `keepAlive`: cheap and stateless (D6).

final class ExportFileSharerProvider
    extends
        $FunctionalProvider<
          ExportFileSharer,
          ExportFileSharer,
          ExportFileSharer
        >
    with $Provider<ExportFileSharer> {
  /// Hands the finished export file to the system share sheet.
  ///
  /// Defaults to the real `share_plus` implementation, which needs no
  /// app-level binding. Tests override it so they never reach the plugin.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ExportFileSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportFileSharerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportFileSharerHash();

  @$internal
  @override
  $ProviderElement<ExportFileSharer> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExportFileSharer create(Ref ref) {
    return exportFileSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExportFileSharer value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExportFileSharer>(value),
    );
  }
}

String _$exportFileSharerHash() => r'354a7be18b202d40c608c1669d1d934df433e40c';

/// The clock the export reads "now" from. Defaults to [DateTime.now].
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(exportClock)
final exportClockProvider = ExportClockProvider._();

/// The clock the export reads "now" from. Defaults to [DateTime.now].
///
/// `keepAlive`: cheap and stateless (D6).

final class ExportClockProvider
    extends $FunctionalProvider<ExportClock, ExportClock, ExportClock>
    with $Provider<ExportClock> {
  /// The clock the export reads "now" from. Defaults to [DateTime.now].
  ///
  /// `keepAlive`: cheap and stateless (D6).
  ExportClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportClockHash();

  @$internal
  @override
  $ProviderElement<ExportClock> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExportClock create(Ref ref) {
    return exportClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExportClock value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExportClock>(value),
    );
  }
}

String _$exportClockHash() => r'379d7a27c3f1abe0e43159a40b5d9d522d50c216';

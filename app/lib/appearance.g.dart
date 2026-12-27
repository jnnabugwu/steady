// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The settings' store: in memory until `main.dart` binds
/// [FileAppearanceStore].
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(appearanceStore)
final appearanceStoreProvider = AppearanceStoreProvider._();

/// The settings' store: in memory until `main.dart` binds
/// [FileAppearanceStore].
///
/// `keepAlive`: cheap and stateless (D6).

final class AppearanceStoreProvider
    extends
        $FunctionalProvider<AppearanceStore, AppearanceStore, AppearanceStore>
    with $Provider<AppearanceStore> {
  /// The settings' store: in memory until `main.dart` binds
  /// [FileAppearanceStore].
  ///
  /// `keepAlive`: cheap and stateless (D6).
  AppearanceStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceStoreHash();

  @$internal
  @override
  $ProviderElement<AppearanceStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppearanceStore create(Ref ref) {
    return appearanceStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceStore>(value),
    );
  }
}

String _$appearanceStoreHash() => r'a9e3d6c17f58e77638f13466fa0d83e10833f5e3';

/// The settings the app opened with. `main.dart` reads them before the first
/// frame. Always dark unless bound, so a test looks the same at any hour.
///
/// `keepAlive`: a constant for the app's lifetime.

@ProviderFor(launchAppearance)
final launchAppearanceProvider = LaunchAppearanceProvider._();

/// The settings the app opened with. `main.dart` reads them before the first
/// frame. Always dark unless bound, so a test looks the same at any hour.
///
/// `keepAlive`: a constant for the app's lifetime.

final class LaunchAppearanceProvider
    extends
        $FunctionalProvider<
          AppearanceSettings,
          AppearanceSettings,
          AppearanceSettings
        >
    with $Provider<AppearanceSettings> {
  /// The settings the app opened with. `main.dart` reads them before the first
  /// frame. Always dark unless bound, so a test looks the same at any hour.
  ///
  /// `keepAlive`: a constant for the app's lifetime.
  LaunchAppearanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'launchAppearanceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$launchAppearanceHash();

  @$internal
  @override
  $ProviderElement<AppearanceSettings> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AppearanceSettings create(Ref ref) {
    return launchAppearance(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceSettings>(value),
    );
  }
}

String _$launchAppearanceHash() => r'e56f0e1184f04048d101efec33600a95066fa362';

/// The time, for tests to pin.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(appearanceClock)
final appearanceClockProvider = AppearanceClockProvider._();

/// The time, for tests to pin.
///
/// `keepAlive`: cheap and stateless (D6).

final class AppearanceClockProvider
    extends
        $FunctionalProvider<
          DateTime Function(),
          DateTime Function(),
          DateTime Function()
        >
    with $Provider<DateTime Function()> {
  /// The time, for tests to pin.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  AppearanceClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceClockProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceClockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return appearanceClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$appearanceClockHash() => r'3ceb639b7311ec664ad6e04e7c366982e0dcb16c';

/// The iPhone's own light or dark setting, for tests to pin.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(iPhoneBrightness)
final iPhoneBrightnessProvider = IPhoneBrightnessProvider._();

/// The iPhone's own light or dark setting, for tests to pin.
///
/// `keepAlive`: cheap and stateless (D6).

final class IPhoneBrightnessProvider
    extends
        $FunctionalProvider<
          Brightness Function(),
          Brightness Function(),
          Brightness Function()
        >
    with $Provider<Brightness Function()> {
  /// The iPhone's own light or dark setting, for tests to pin.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  IPhoneBrightnessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'iPhoneBrightnessProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$iPhoneBrightnessHash();

  @$internal
  @override
  $ProviderElement<Brightness Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Brightness Function() create(Ref ref) {
    return iPhoneBrightness(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Brightness Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Brightness Function()>(value),
    );
  }
}

String _$iPhoneBrightnessHash() => r'c8c1befe4bf1594bd998588fcd98ad4e920bc296';

/// Settings → Appearance.
///
/// `keepAlive`: the app root follows it.

@ProviderFor(AppearanceController)
final appearanceControllerProvider = AppearanceControllerProvider._();

/// Settings → Appearance.
///
/// `keepAlive`: the app root follows it.
final class AppearanceControllerProvider
    extends $NotifierProvider<AppearanceController, AppearanceSettings> {
  /// Settings → Appearance.
  ///
  /// `keepAlive`: the app root follows it.
  AppearanceControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceControllerHash();

  @$internal
  @override
  AppearanceController create() => AppearanceController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppearanceSettings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppearanceSettings>(value),
    );
  }
}

String _$appearanceControllerHash() =>
    r'34b2ad294440e3eac0467e2faf179532616c3020';

/// Settings → Appearance.
///
/// `keepAlive`: the app root follows it.

abstract class _$AppearanceController extends $Notifier<AppearanceSettings> {
  AppearanceSettings build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppearanceSettings, AppearanceSettings>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppearanceSettings, AppearanceSettings>,
              AppearanceSettings,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Follows the settings, the clock and the iPhone.
///
/// `keepAlive`: it owns the timer for the next change.

@ProviderFor(AppLook)
final appLookProvider = AppLookProvider._();

/// Follows the settings, the clock and the iPhone.
///
/// `keepAlive`: it owns the timer for the next change.
final class AppLookProvider extends $NotifierProvider<AppLook, Look> {
  /// Follows the settings, the clock and the iPhone.
  ///
  /// `keepAlive`: it owns the timer for the next change.
  AppLookProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLookProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLookHash();

  @$internal
  @override
  AppLook create() => AppLook();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Look value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Look>(value),
    );
  }
}

String _$appLookHash() => r'2a9436d18360fccf7c72dc5a59d1023f92980c4a';

/// Follows the settings, the clock and the iPhone.
///
/// `keepAlive`: it owns the timer for the next change.

abstract class _$AppLook extends $Notifier<Look> {
  Look build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Look, Look>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Look, Look>,
              Look,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the app shows its light or dark colors (#488).
///
/// `keepAlive`: app-scoped, read by the app root.

@ProviderFor(appBrightness)
final appBrightnessProvider = AppBrightnessProvider._();

/// Whether the app shows its light or dark colors (#488).
///
/// `keepAlive`: app-scoped, read by the app root.

final class AppBrightnessProvider
    extends $FunctionalProvider<Brightness, Brightness, Brightness>
    with $Provider<Brightness> {
  /// Whether the app shows its light or dark colors (#488).
  ///
  /// `keepAlive`: app-scoped, read by the app root.
  AppBrightnessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appBrightnessProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appBrightnessHash();

  @$internal
  @override
  $ProviderElement<Brightness> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Brightness create(Ref ref) {
    return appBrightness(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Brightness value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Brightness>(value),
    );
  }
}

String _$appBrightnessHash() => r'f6665d722de3e8806dc6c57b8e3e6eae8b74cc98';

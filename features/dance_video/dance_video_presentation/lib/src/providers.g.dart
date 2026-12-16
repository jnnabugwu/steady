// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The permissions. `null` where there's no filming (bound on iOS only).

@ProviderFor(danceCameraPermissions)
final danceCameraPermissionsProvider = DanceCameraPermissionsProvider._();

/// The permissions. `null` where there's no filming (bound on iOS only).

final class DanceCameraPermissionsProvider
    extends
        $FunctionalProvider<
          DanceCameraPermissions?,
          DanceCameraPermissions?,
          DanceCameraPermissions?
        >
    with $Provider<DanceCameraPermissions?> {
  /// The permissions. `null` where there's no filming (bound on iOS only).
  DanceCameraPermissionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceCameraPermissionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceCameraPermissionsHash();

  @$internal
  @override
  $ProviderElement<DanceCameraPermissions?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DanceCameraPermissions? create(Ref ref) {
    return danceCameraPermissions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanceCameraPermissions? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanceCameraPermissions?>(value),
    );
  }
}

String _$danceCameraPermissionsHash() =>
    r'f2120b38700f50d4416bc9e67bf52d4fdc262766';

/// Makes a camera. `null` where there's no filming (bound on iOS only).

@ProviderFor(danceCameraFactory)
final danceCameraFactoryProvider = DanceCameraFactoryProvider._();

/// Makes a camera. `null` where there's no filming (bound on iOS only).

final class DanceCameraFactoryProvider
    extends
        $FunctionalProvider<
          DanceCamera Function()?,
          DanceCamera Function()?,
          DanceCamera Function()?
        >
    with $Provider<DanceCamera Function()?> {
  /// Makes a camera. `null` where there's no filming (bound on iOS only).
  DanceCameraFactoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceCameraFactoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceCameraFactoryHash();

  @$internal
  @override
  $ProviderElement<DanceCamera Function()?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DanceCamera Function()? create(Ref ref) {
    return danceCameraFactory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanceCamera Function()? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanceCamera Function()?>(value),
    );
  }
}

String _$danceCameraFactoryHash() =>
    r'22b9713152343cbc065701df12979152318baffd';

/// Deletes a recording's temporary file.

@ProviderFor(danceRecordingDeleter)
final danceRecordingDeleterProvider = DanceRecordingDeleterProvider._();

/// Deletes a recording's temporary file.

final class DanceRecordingDeleterProvider
    extends
        $FunctionalProvider<
          Future<void> Function(String path),
          Future<void> Function(String path),
          Future<void> Function(String path)
        >
    with $Provider<Future<void> Function(String path)> {
  /// Deletes a recording's temporary file.
  DanceRecordingDeleterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceRecordingDeleterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceRecordingDeleterHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function(String path)> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function(String path) create(Ref ref) {
    return danceRecordingDeleter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function(String path) value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<void> Function(String path)>(
        value,
      ),
    );
  }
}

String _$danceRecordingDeleterHash() =>
    r'8c6a00907b9ffe23287542879d32de699aa3feb9';

/// Whether Film with Charles exists here.

@ProviderFor(danceVideoAvailable)
final danceVideoAvailableProvider = DanceVideoAvailableProvider._();

/// Whether Film with Charles exists here.

final class DanceVideoAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether Film with Charles exists here.
  DanceVideoAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceVideoAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceVideoAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return danceVideoAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$danceVideoAvailableHash() =>
    r'307bce16bb750f3f5cd8148a57d7d8b6cde2e3aa';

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

/// The system video picker. `null` where there's no filming.

@ProviderFor(danceVideoPicker)
final danceVideoPickerProvider = DanceVideoPickerProvider._();

/// The system video picker. `null` where there's no filming.

final class DanceVideoPickerProvider
    extends
        $FunctionalProvider<
          DanceVideoPicker?,
          DanceVideoPicker?,
          DanceVideoPicker?
        >
    with $Provider<DanceVideoPicker?> {
  /// The system video picker. `null` where there's no filming.
  DanceVideoPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceVideoPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceVideoPickerHash();

  @$internal
  @override
  $ProviderElement<DanceVideoPicker?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DanceVideoPicker? create(Ref ref) {
    return danceVideoPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanceVideoPicker? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanceVideoPicker?>(value),
    );
  }
}

String _$danceVideoPickerHash() => r'ae607ddf4215e71a0a00cd72b820eefd1a0ea1f8';

/// Saves to Photos. `null` where there's no filming.

@ProviderFor(danceVideoSaver)
final danceVideoSaverProvider = DanceVideoSaverProvider._();

/// Saves to Photos. `null` where there's no filming.

final class DanceVideoSaverProvider
    extends
        $FunctionalProvider<
          DanceVideoSaver?,
          DanceVideoSaver?,
          DanceVideoSaver?
        >
    with $Provider<DanceVideoSaver?> {
  /// Saves to Photos. `null` where there's no filming.
  DanceVideoSaverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceVideoSaverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceVideoSaverHash();

  @$internal
  @override
  $ProviderElement<DanceVideoSaver?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DanceVideoSaver? create(Ref ref) {
    return danceVideoSaver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanceVideoSaver? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanceVideoSaver?>(value),
    );
  }
}

String _$danceVideoSaverHash() => r'1a296cadc62fad5860b94cebae8f43e7cc00c01f';

/// Makes the finished video. `null` where there's no filming.

@ProviderFor(danceVideoComposer)
final danceVideoComposerProvider = DanceVideoComposerProvider._();

/// Makes the finished video. `null` where there's no filming.

final class DanceVideoComposerProvider
    extends
        $FunctionalProvider<
          DanceVideoComposer?,
          DanceVideoComposer?,
          DanceVideoComposer?
        >
    with $Provider<DanceVideoComposer?> {
  /// Makes the finished video. `null` where there's no filming.
  DanceVideoComposerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceVideoComposerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceVideoComposerHash();

  @$internal
  @override
  $ProviderElement<DanceVideoComposer?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DanceVideoComposer? create(Ref ref) {
    return danceVideoComposer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanceVideoComposer? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanceVideoComposer?>(value),
    );
  }
}

String _$danceVideoComposerHash() =>
    r'77b16e1f20a408a87ac8f2ec0f7422b29d6ee313';

/// Draws a dance's frames (tests bind a quick one).

@ProviderFor(danceFramesRenderer)
final danceFramesRendererProvider = DanceFramesRendererProvider._();

/// Draws a dance's frames (tests bind a quick one).

final class DanceFramesRendererProvider
    extends
        $FunctionalProvider<
          Future<List<Uint8List>> Function(
            TortoiseDance, {
            required double height,
          }),
          Future<List<Uint8List>> Function(
            TortoiseDance, {
            required double height,
          }),
          Future<List<Uint8List>> Function(
            TortoiseDance, {
            required double height,
          })
        >
    with
        $Provider<
          Future<List<Uint8List>> Function(
            TortoiseDance, {
            required double height,
          })
        > {
  /// Draws a dance's frames (tests bind a quick one).
  DanceFramesRendererProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceFramesRendererProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceFramesRendererHash();

  @$internal
  @override
  $ProviderElement<
    Future<List<Uint8List>> Function(TortoiseDance, {required double height})
  >
  $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  Future<List<Uint8List>> Function(TortoiseDance, {required double height})
  create(Ref ref) {
    return danceFramesRenderer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    Future<List<Uint8List>> Function(TortoiseDance, {required double height})
    value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<
            Future<List<Uint8List>> Function(
              TortoiseDance, {
              required double height,
            })
          >(value),
    );
  }
}

String _$danceFramesRendererHash() =>
    r'b797dd29b44ded83904b9e54a8e19bb799bcaeeb';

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
    r'262a07fd80e17aff19e97b788f06f0bc12efce74';

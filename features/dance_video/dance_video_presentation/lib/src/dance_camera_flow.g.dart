// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dance_camera_flow.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Film with Charles's flow: the permissions, then recording. The camera
/// itself lives in the screen (`DanceCameraModule`).
///
/// One public method per domain event (CLAUDE.md §4).

@ProviderFor(DanceCameraFlow)
final danceCameraFlowProvider = DanceCameraFlowProvider._();

/// Film with Charles's flow: the permissions, then recording. The camera
/// itself lives in the screen (`DanceCameraModule`).
///
/// One public method per domain event (CLAUDE.md §4).
final class DanceCameraFlowProvider
    extends $NotifierProvider<DanceCameraFlow, DanceCameraState> {
  /// Film with Charles's flow: the permissions, then recording. The camera
  /// itself lives in the screen (`DanceCameraModule`).
  ///
  /// One public method per domain event (CLAUDE.md §4).
  DanceCameraFlowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'danceCameraFlowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$danceCameraFlowHash();

  @$internal
  @override
  DanceCameraFlow create() => DanceCameraFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DanceCameraState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DanceCameraState>(value),
    );
  }
}

String _$danceCameraFlowHash() => r'e4876458ebce12b04b6e9cc6c77c84eeb30bc6fb';

/// Film with Charles's flow: the permissions, then recording. The camera
/// itself lives in the screen (`DanceCameraModule`).
///
/// One public method per domain event (CLAUDE.md §4).

abstract class _$DanceCameraFlow extends $Notifier<DanceCameraState> {
  DanceCameraState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DanceCameraState, DanceCameraState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DanceCameraState, DanceCameraState>,
              DanceCameraState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

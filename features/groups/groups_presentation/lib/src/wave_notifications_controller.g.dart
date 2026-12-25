// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wave_notifications_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Settings' "Wave notifications" switch (#414): `null` where there's
/// nothing to show (no Groups here, or the person isn't a member). Read again
/// after every [WaveNotificationsSync] run.

@ProviderFor(WaveNotificationsController)
final waveNotificationsControllerProvider =
    WaveNotificationsControllerProvider._();

/// Settings' "Wave notifications" switch (#414): `null` where there's
/// nothing to show (no Groups here, or the person isn't a member). Read again
/// after every [WaveNotificationsSync] run.
final class WaveNotificationsControllerProvider
    extends
        $AsyncNotifierProvider<
          WaveNotificationsController,
          WaveNotificationsView?
        > {
  /// Settings' "Wave notifications" switch (#414): `null` where there's
  /// nothing to show (no Groups here, or the person isn't a member). Read again
  /// after every [WaveNotificationsSync] run.
  WaveNotificationsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: _retryUnlessFailure,
        name: r'waveNotificationsControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waveNotificationsControllerHash();

  @$internal
  @override
  WaveNotificationsController create() => WaveNotificationsController();
}

String _$waveNotificationsControllerHash() =>
    r'ecc9abe8c54407eb2e977b1a4b823c5f24010583';

/// Settings' "Wave notifications" switch (#414): `null` where there's
/// nothing to show (no Groups here, or the person isn't a member). Read again
/// after every [WaveNotificationsSync] run.

abstract class _$WaveNotificationsController
    extends $AsyncNotifier<WaveNotificationsView?> {
  FutureOr<WaveNotificationsView?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<WaveNotificationsView?>, WaveNotificationsView?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<WaveNotificationsView?>,
                WaveNotificationsView?
              >,
              AsyncValue<WaveNotificationsView?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

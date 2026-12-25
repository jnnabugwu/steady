import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:groups_presentation/src/wave_notifications_sync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'wave_notifications_controller.g.dart';

/// What the Settings card shows.
typedef WaveNotificationsView = ({
  /// The switch.
  bool on,

  /// Why nothing arrives although it's on, or `null` when it does.
  WaveNotificationsBlock? block,

  /// It's off, but the server may still have the token.
  bool stillTurningOff,
});

/// Why iOS shows no waves.
enum WaveNotificationsBlock {
  /// iOS's question may not have been shown: ask.
  notAsked,

  /// Off in iOS Settings.
  offInSettings,
}

/// A [Failure] was already mapped at the `_data` boundary: surface it at
/// once instead of retrying (CLAUDE.md §4).
Duration? _retryUnlessFailure(int retryCount, Object error) =>
    error is Failure ? null : ProviderContainer.defaultRetry(retryCount, error);

/// Settings' "Wave notifications" switch (#414): `null` where there's
/// nothing to show (no Groups here, or the person isn't a member). Read again
/// after every [WaveNotificationsSync] run.
@Riverpod(retry: _retryUnlessFailure)
class WaveNotificationsController extends _$WaveNotificationsController {
  @override
  Future<WaveNotificationsView?> build() async {
    final waves = ref.watch(waveNotificationsProvider);
    if (waves == null) return null;
    final member = await ref.read(groupsMemberRepositoryProvider).memberId();
    if (_orThrow(member) == null) return null;
    final settings = _orThrow(
      await ref.read(waveNotificationSettingsRepositoryProvider).read(),
    );
    final ios = _orThrow(await waves.permission());
    return (
      on: settings.on,
      block: switch (ios.permission) {
        _ when !settings.on => null,
        WavePermission.allowed => null,
        WavePermission.denied when ios.requested =>
          WaveNotificationsBlock.offInSettings,
        _ => WaveNotificationsBlock.notAsked,
      },
      stillTurningOff: !settings.on && settings.sentToken != null,
    );
  }

  /// Domain event: WaveNotificationsTurnedOn. Also asks iOS, if it still
  /// needs to be.
  Future<void> turnOnWaveNotifications() async {
    final link = ref.keepAlive();
    try {
      if (!await _save(on: true)) return;
      await allowWaveNotifications();
    } finally {
      link.close();
    }
  }

  /// Domain event: WaveNotificationsTurnedOff. The switch moves once it's
  /// saved here; the server is told after, and again until it has heard.
  Future<void> turnOffWaveNotifications() async {
    final sync = ref.read(waveNotificationsSyncProvider.notifier);
    if (await _save(on: false)) await sync.syncWaveNotifications();
  }

  /// Domain event: WaveNotificationsAllowed. Shows iOS's question if it was
  /// never answered.
  Future<void> allowWaveNotifications() async {
    final waves = ref.read(waveNotificationsProvider);
    final sync = ref.read(waveNotificationsSyncProvider.notifier);
    if (waves == null) return;
    if (await waves.permission()
        case Ok(value: (:final permission, asked: _, requested: _))
        when permission != WavePermission.allowed) {
      await waves.requestPermission();
    }
    await sync.syncWaveNotifications();
  }

  /// Opens iOS Settings. `false` when it didn't open.
  Future<bool> openNotificationSettings() async =>
      await ref.read(waveNotificationsProvider)?.openSettings() is Ok;

  Future<bool> _save({required bool on}) async {
    if (!ref.mounted || state.isLoading) return false;
    final saved = await ref
        .read(waveNotificationSettingsRepositoryProvider)
        .setOn(on: on);
    if (!ref.mounted) return saved is Ok;
    switch (saved) {
      case Ok():
        state = AsyncData((on: on, block: null, stillTurningOff: false));
        return true;
      case Err(:final failure):
        // The switch stays where it was: Riverpod keeps the value.
        state = AsyncError(failure, StackTrace.current);
        return false;
    }
  }

  static T _orThrow<T>(Result<T> result) => switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

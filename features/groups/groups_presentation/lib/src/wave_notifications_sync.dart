import 'dart:async';

import 'package:failures/failures.dart';
import 'package:groups_domain/groups_domain.dart';
import 'package:groups_presentation/src/groups_consent_controller.dart';
import 'package:groups_presentation/src/my_groups_controller.dart';
import 'package:groups_presentation/src/providers.dart';
import 'package:groups_presentation/src/wave_notifications_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'wave_notifications_sync.g.dart';

/// Wave notifications on this iPhone: iOS's permission, the push token and
/// taps (`MethodChannelWaveNotifications`), or `null` where there are none.
/// Bound on iOS only.
///
/// `keepAlive`: it holds the channel's listener for taps (D6).
@Riverpod(keepAlive: true)
WaveNotifications? waveNotifications(Ref ref) => null;

/// Where the switch and what was sent are kept. Bound on iOS only.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).
@Riverpod(keepAlive: true)
WaveNotificationSettingsRepository waveNotificationSettingsRepository(
  Ref ref,
) => throw UnimplementedError(
  'Override waveNotificationSettingsRepositoryProvider in app/',
);

/// Tells the server where waves go. Bound on iOS only.
///
/// `keepAlive`: cheap and stateless (D6).
@Riverpod(keepAlive: true)
GroupsPushRepository groupsPushRepository(Ref ref) =>
    throw UnimplementedError('Override groupsPushRepositoryProvider in app/');

/// Keeps what Steady's server knows about this iPhone in step with what the
/// person wants (#414). The app runs it at launch, on every return to the
/// foreground, and after they start or join a group; it also runs by itself
/// when their groups or their consent change.
///
/// **The token is on the server only while all of these hold:** the switch
/// is on, iOS allows notifications, they agreed to the current Groups
/// consent, and they're in a group. When one stops, it's taken off.
///
/// **Silent.** Anything that fails (offline, a server without the endpoint
/// yet) is tried again on the next run. It never asks for permission.
///
/// Runs one at a time, each reading everything afresh, so a switch turned
/// off while the token is being sent takes it off right after.
///
/// `keepAlive`: app-scoped (D6).
@Riverpod(keepAlive: true)
class WaveNotificationsSync extends _$WaveNotificationsSync {
  /// What the server confirmed since Steady was opened, and for which
  /// member. In memory only, so each launch sends the token once more: the
  /// server may have dropped it since (their last group ended, Apple called
  /// it dead) without this iPhone hearing of it.
  (String, WaveDevice)? _confirmed;

  Future<void> _queue = Future<void>.value();

  @override
  void build() {
    _confirmed = null;
    if (ref.watch(waveNotificationsProvider) == null) return;
    // Weak: only hears about groups something else is reading.
    ref
      ..listen(myGroupsProvider, weak: true, (_, next) {
        if (next case AsyncData(:final value)) {
          unawaited(_run(inAGroup: value.groups.isNotEmpty));
        }
      })
      ..listen(groupsConsentGivenProvider, (previous, next) {
        // A change of answer, not the first read of it.
        if (previous?.value case final was?
            when next is AsyncData && was != next.value) {
          unawaited(syncWaveNotifications());
        }
      });
  }

  /// Domain event: WaveNotificationsSynced.
  Future<void> syncWaveNotifications() => _run();

  /// Domain event: GroupEntered. They just started or joined a group: the
  /// server has forgotten the token if they'd been in none, so it's sent
  /// again.
  Future<void> enteredAGroup() {
    _confirmed = null;
    return _run(inAGroup: true);
  }

  /// Whether to show Steady's own screen about waves now: once on this
  /// iPhone, after they started or joined a group. Never while iOS already
  /// allows notifications (that counts as asked, so turning them off later
  /// isn't answered with a question) or the switch is off.
  ///
  /// iOS can say "denied" before anyone was asked, so that isn't a reason to
  /// skip it.
  Future<bool> shouldAskAboutWaves() async {
    final waves = ref.read(waveNotificationsProvider);
    if (waves == null) return false;
    final settings = await ref
        .read(waveNotificationSettingsRepositoryProvider)
        .read();
    final permission = await waves.permission();
    if (settings case Ok(value: WaveNotificationSettings(on: true))) {
      if (permission
          case Ok(value: (:final permission, :final asked, requested: _))
          when !asked) {
        if (permission != WavePermission.allowed) return true;
        await waves.markAsked();
      }
    }
    return false;
  }

  Future<void> _run({bool? inAGroup}) {
    final next = _queue.then((_) async {
      final waves = ref.read(waveNotificationsProvider);
      if (waves == null) return;
      await _sync(waves, inAGroup: inAGroup);
      if (ref.mounted) ref.invalidate(waveNotificationsControllerProvider);
    });
    return _queue = next.then<void>((_) {}, onError: (Object _) {});
  }

  Future<void> _sync(WaveNotifications waves, {bool? inAGroup}) async {
    final store = ref.read(waveNotificationSettingsRepositoryProvider);
    final settings = _value(await store.read());
    if (settings == null) return;
    final agreed = await readGroupsConsent(
      ref.read(groupsConsentGivenProvider.future),
    );
    if (settings.sentToken == null && !(settings.on && agreed)) return;

    final String member;
    switch (await ref.read(groupsMemberRepositoryProvider).memberId()) {
      case Ok(:final value?):
        member = value;
      case Ok():
        // Deleted, and their tokens with them.
        return await _forget(store, settings);
      case Err():
        return;
    }
    if (inAGroup == false) return await _forget(store, settings);

    final permission = _value(await waves.permission())?.permission;
    if (permission == null) return;
    if (!settings.on || !agreed || permission != WavePermission.allowed) {
      return await _takeOff(store, settings);
    }

    final device = _value(await waves.device());
    if (device == null || _confirmed == (member, device)) return;
    if (inAGroup == null) {
      // The token isn't sent for someone in no group.
      switch (await ref.read(groupsRepositoryProvider).myGroups()) {
        case Ok(:final value) when value.groups.isNotEmpty:
          break;
        case Ok() || Err(failure: GroupsNotAMemberFailure()):
          return await _forget(store, settings);
        case Err():
          return;
      }
    }
    // Kept before it's sent: if the answer gets lost, it can still be taken
    // off. The switch may have been turned off meanwhile.
    final kept = _value(await store.setSentToken(device.token));
    if (kept == null || !kept.on) return;
    switch (await ref.read(groupsPushRepositoryProvider).turnOn(device)) {
      case Ok():
        _confirmed = (member, device);
      case Err(
        failure: GroupsNotInGroupFailure() ||
            GroupsNotAMemberFailure() ||
            GroupsBannedFailure(),
      ):
        await _forget(store, kept);
      case Err():
        // Tried again on the next run.
        break;
    }
  }

  Future<void> _takeOff(
    WaveNotificationSettingsRepository store,
    WaveNotificationSettings settings,
  ) async {
    _confirmed = null;
    final token = settings.sentToken;
    if (token == null) return;
    if (await ref.read(groupsPushRepositoryProvider).turnOff(token) is Ok) {
      await store.setSentToken(null);
    }
  }

  /// The server has nothing to take off.
  Future<void> _forget(
    WaveNotificationSettingsRepository store,
    WaveNotificationSettings settings,
  ) async {
    _confirmed = null;
    if (settings.sentToken != null) await store.setSentToken(null);
  }

  static T? _value<T extends Object>(Result<T> result) =>
      result.fold((_) => null, (value) => value);
}

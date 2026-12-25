// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wave_notifications_sync.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Wave notifications on this iPhone: iOS's permission, the push token and
/// taps (`MethodChannelWaveNotifications`), or `null` where there are none.
/// Bound on iOS only.
///
/// `keepAlive`: it holds the channel's listener for taps (D6).

@ProviderFor(waveNotifications)
final waveNotificationsProvider = WaveNotificationsProvider._();

/// Wave notifications on this iPhone: iOS's permission, the push token and
/// taps (`MethodChannelWaveNotifications`), or `null` where there are none.
/// Bound on iOS only.
///
/// `keepAlive`: it holds the channel's listener for taps (D6).

final class WaveNotificationsProvider
    extends
        $FunctionalProvider<
          WaveNotifications?,
          WaveNotifications?,
          WaveNotifications?
        >
    with $Provider<WaveNotifications?> {
  /// Wave notifications on this iPhone: iOS's permission, the push token and
  /// taps (`MethodChannelWaveNotifications`), or `null` where there are none.
  /// Bound on iOS only.
  ///
  /// `keepAlive`: it holds the channel's listener for taps (D6).
  WaveNotificationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waveNotificationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waveNotificationsHash();

  @$internal
  @override
  $ProviderElement<WaveNotifications?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WaveNotifications? create(Ref ref) {
    return waveNotifications(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WaveNotifications? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WaveNotifications?>(value),
    );
  }
}

String _$waveNotificationsHash() => r'b68c6d815865964a52cd03a2c2306ea4594cd5c1';

/// Where the switch and what was sent are kept. Bound on iOS only.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

@ProviderFor(waveNotificationSettingsRepository)
final waveNotificationSettingsRepositoryProvider =
    WaveNotificationSettingsRepositoryProvider._();

/// Where the switch and what was sent are kept. Bound on iOS only.
///
/// `keepAlive`: the file store owns the queue that serialises its writes
/// (D6).

final class WaveNotificationSettingsRepositoryProvider
    extends
        $FunctionalProvider<
          WaveNotificationSettingsRepository,
          WaveNotificationSettingsRepository,
          WaveNotificationSettingsRepository
        >
    with $Provider<WaveNotificationSettingsRepository> {
  /// Where the switch and what was sent are kept. Bound on iOS only.
  ///
  /// `keepAlive`: the file store owns the queue that serialises its writes
  /// (D6).
  WaveNotificationSettingsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waveNotificationSettingsRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() =>
      _$waveNotificationSettingsRepositoryHash();

  @$internal
  @override
  $ProviderElement<WaveNotificationSettingsRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WaveNotificationSettingsRepository create(Ref ref) {
    return waveNotificationSettingsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WaveNotificationSettingsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WaveNotificationSettingsRepository>(
        value,
      ),
    );
  }
}

String _$waveNotificationSettingsRepositoryHash() =>
    r'0371647ef01d46f855fcb73808162fcd46093aee';

/// Tells the server where waves go. Bound on iOS only.
///
/// `keepAlive`: cheap and stateless (D6).

@ProviderFor(groupsPushRepository)
final groupsPushRepositoryProvider = GroupsPushRepositoryProvider._();

/// Tells the server where waves go. Bound on iOS only.
///
/// `keepAlive`: cheap and stateless (D6).

final class GroupsPushRepositoryProvider
    extends
        $FunctionalProvider<
          GroupsPushRepository,
          GroupsPushRepository,
          GroupsPushRepository
        >
    with $Provider<GroupsPushRepository> {
  /// Tells the server where waves go. Bound on iOS only.
  ///
  /// `keepAlive`: cheap and stateless (D6).
  GroupsPushRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'groupsPushRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$groupsPushRepositoryHash();

  @$internal
  @override
  $ProviderElement<GroupsPushRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  GroupsPushRepository create(Ref ref) {
    return groupsPushRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GroupsPushRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GroupsPushRepository>(value),
    );
  }
}

String _$groupsPushRepositoryHash() =>
    r'73cc00672a660aef46e87f7f4fc76d00b26a0536';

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

@ProviderFor(WaveNotificationsSync)
final waveNotificationsSyncProvider = WaveNotificationsSyncProvider._();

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
final class WaveNotificationsSyncProvider
    extends $NotifierProvider<WaveNotificationsSync, void> {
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
  WaveNotificationsSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'waveNotificationsSyncProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$waveNotificationsSyncHash();

  @$internal
  @override
  WaveNotificationsSync create() => WaveNotificationsSync();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$waveNotificationsSyncHash() =>
    r'2e76303721d7405c9fae4cac300c59d5a4191a28';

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

abstract class _$WaveNotificationsSync extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

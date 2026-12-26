// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notifications.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether there's a notification center here: on the iPhone only.
///
/// `keepAlive`: a constant for the app's lifetime.

@ProviderFor(notificationsSupportAvailable)
final notificationsSupportAvailableProvider =
    NotificationsSupportAvailableProvider._();

/// Whether there's a notification center here: on the iPhone only.
///
/// `keepAlive`: a constant for the app's lifetime.

final class NotificationsSupportAvailableProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether there's a notification center here: on the iPhone only.
  ///
  /// `keepAlive`: a constant for the app's lifetime.
  NotificationsSupportAvailableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsSupportAvailableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsSupportAvailableHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return notificationsSupportAvailable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$notificationsSupportAvailableHash() =>
    r'21986953baa5fc74ed2fb1ced00e21bc56cf0380';

/// Which notifications this iPhone has shown, by id.
///
/// `keepAlive`: app-scoped, so what was seen stays seen for this run even
/// when it couldn't be written.

@ProviderFor(NotificationsSeen)
final notificationsSeenProvider = NotificationsSeenProvider._();

/// Which notifications this iPhone has shown, by id.
///
/// `keepAlive`: app-scoped, so what was seen stays seen for this run even
/// when it couldn't be written.
final class NotificationsSeenProvider
    extends $AsyncNotifierProvider<NotificationsSeen, Set<String>> {
  /// Which notifications this iPhone has shown, by id.
  ///
  /// `keepAlive`: app-scoped, so what was seen stays seen for this run even
  /// when it couldn't be written.
  NotificationsSeenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsSeenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsSeenHash();

  @$internal
  @override
  NotificationsSeen create() => NotificationsSeen();
}

String _$notificationsSeenHash() => r'2d7e4a59cdb1024005159feb3c54f6a3f963f149';

/// Which notifications this iPhone has shown, by id.
///
/// `keepAlive`: app-scoped, so what was seen stays seen for this run even
/// when it couldn't be written.

abstract class _$NotificationsSeen extends $AsyncNotifier<Set<String>> {
  FutureOr<Set<String>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Set<String>>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Set<String>>, Set<String>>,
              AsyncValue<Set<String>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Where the seen ids are kept. In memory by default; `main.dart` binds a
/// [FileNotificationsSeenStore] on [notificationsSeenFile].
///
/// `keepAlive`: cheap; the file store owns the queue its writes wait in.

@ProviderFor(notificationsSeenStore)
final notificationsSeenStoreProvider = NotificationsSeenStoreProvider._();

/// Where the seen ids are kept. In memory by default; `main.dart` binds a
/// [FileNotificationsSeenStore] on [notificationsSeenFile].
///
/// `keepAlive`: cheap; the file store owns the queue its writes wait in.

final class NotificationsSeenStoreProvider
    extends
        $FunctionalProvider<
          NotificationsSeenStore,
          NotificationsSeenStore,
          NotificationsSeenStore
        >
    with $Provider<NotificationsSeenStore> {
  /// Where the seen ids are kept. In memory by default; `main.dart` binds a
  /// [FileNotificationsSeenStore] on [notificationsSeenFile].
  ///
  /// `keepAlive`: cheap; the file store owns the queue its writes wait in.
  NotificationsSeenStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationsSeenStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationsSeenStoreHash();

  @$internal
  @override
  $ProviderElement<NotificationsSeenStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationsSeenStore create(Ref ref) {
    return notificationsSeenStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationsSeenStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationsSeenStore>(value),
    );
  }
}

String _$notificationsSeenStoreHash() =>
    r'cab2b072572ab499f733778a70b2019207b45b92';

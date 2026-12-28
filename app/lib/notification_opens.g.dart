// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_opens.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The notifications tapped: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it.
///
/// `keepAlive`: it holds the channel's listener.

@ProviderFor(notificationOpens)
final notificationOpensProvider = NotificationOpensProvider._();

/// The notifications tapped: `null` except on the iPhone, where
/// `appProviderOverridesFor(isIOS: true)` binds it.
///
/// `keepAlive`: it holds the channel's listener.

final class NotificationOpensProvider
    extends
        $FunctionalProvider<
          NotificationOpens?,
          NotificationOpens?,
          NotificationOpens?
        >
    with $Provider<NotificationOpens?> {
  /// The notifications tapped: `null` except on the iPhone, where
  /// `appProviderOverridesFor(isIOS: true)` binds it.
  ///
  /// `keepAlive`: it holds the channel's listener.
  NotificationOpensProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationOpensProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationOpensHash();

  @$internal
  @override
  $ProviderElement<NotificationOpens?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationOpens? create(Ref ref) {
    return notificationOpens(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationOpens? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationOpens?>(value),
    );
  }
}

String _$notificationOpensHash() => r'370a64f123722afb49da2d2075f643e8a52ef45e';

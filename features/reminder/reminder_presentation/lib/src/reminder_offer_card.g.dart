// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_offer_card.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether iOS said no after "Turn on" on Today's card, until "OK". In
/// memory only: the answer itself is stored, so a relaunch shows nothing.
///
/// `keepAlive`: it has to outlive Today's rebuilds.

@ProviderFor(ReminderOfferRefused)
final reminderOfferRefusedProvider = ReminderOfferRefusedProvider._();

/// Whether iOS said no after "Turn on" on Today's card, until "OK". In
/// memory only: the answer itself is stored, so a relaunch shows nothing.
///
/// `keepAlive`: it has to outlive Today's rebuilds.
final class ReminderOfferRefusedProvider
    extends $NotifierProvider<ReminderOfferRefused, bool> {
  /// Whether iOS said no after "Turn on" on Today's card, until "OK". In
  /// memory only: the answer itself is stored, so a relaunch shows nothing.
  ///
  /// `keepAlive`: it has to outlive Today's rebuilds.
  ReminderOfferRefusedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderOfferRefusedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderOfferRefusedHash();

  @$internal
  @override
  ReminderOfferRefused create() => ReminderOfferRefused();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$reminderOfferRefusedHash() =>
    r'acbd35e4e52cf6d7b28e94f35462c8eff810714c';

/// Whether iOS said no after "Turn on" on Today's card, until "OK". In
/// memory only: the answer itself is stored, so a relaunch shows nothing.
///
/// `keepAlive`: it has to outlive Today's rebuilds.

abstract class _$ReminderOfferRefused extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
